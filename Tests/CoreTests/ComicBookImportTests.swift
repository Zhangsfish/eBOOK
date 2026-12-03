import XCTest
import CoreGraphics
import ImageIO
import zlib
@testable import EBook

final class ComicBookImportTests: XCTestCase {
    private var temporary: URL!
    override func setUpWithError() throws {
        temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: temporary) }

    private func parse(_ entries: [(String, Data)], name: String = "comic", flags: UInt16 = 0x0800,
                       badCRC: Bool = false) throws -> (BookDocument, URL) {
        let directory = temporary.appendingPathComponent(UUID().uuidString)
        let builder = try BookBuilder(directory: directory)
        let document = try ComicBookParser.parse(zip(entries, flags: flags, badCRC: badCRC),
                                                builder: builder, fallbackTitle: name)
        return (document, directory)
    }

    func testNaturalPageOrderSupportedFormatsAndMetadataNeverBecomeText() throws {
        let png = try image(type: "public.png"), jpeg = try image(type: "public.jpeg")
        let gif = try image(type: "com.compuserve.gif")
        let (document, directory) = try parse([
            ("pages/page10.gif", gif), ("pages/page2.JPEG", jpeg), ("pages/page1.png", png),
            ("pages/", Data()), ("ComicInfo.xml", Data("<ComicInfo><Title>Ignored</Title></ComicInfo>".utf8)),
            ("__MACOSX/._page1.png", Data("sidecar".utf8)), (".DS_Store", Data("metadata".utf8))
        ], name: "Original Drawings")
        XCTAssertEqual(document.title, "Original Drawings")
        XCTAssertNil(document.author); XCTAssertNil(document.encoding)
        XCTAssertFalse(document.heuristicTOC)
        XCTAssertEqual(document.blocks.count, 3)
        XCTAssertEqual(document.chapters.map(\.firstBlock), [0, 1, 2])
        XCTAssertEqual(document.toc.map(\.block), [0, 1, 2])
        XCTAssertEqual(document.totalUTF16, 3)
        XCTAssertTrue(document.blocks.allSatisfy { $0.byteCount == 0 && $0.utf16Count == 1 && $0.imagePath != nil })
        for (block, original) in Swift.zip(document.blocks, [png, jpeg, gif]) {
            let path = try XCTUnwrap(block.imagePath)
            XCTAssertEqual(try Data(contentsOf: directory.appendingPathComponent(path)), original)
            XCTAssertEqual(block.imageDescription, document.toc[block.id].title)
        }
        XCTAssertTrue(try Data(contentsOf: directory.appendingPathComponent("content.utf8")).isEmpty)
        XCTAssertEqual(document.block(atProgress: 0.6), 1)
        XCTAssertEqual(document.tocEntry(atBlock: 2)?.block, 2)
    }

    func testNumericAndCaseTiesHaveDeterministicByteOrder() throws {
        let png = try image(type: "public.png"), jpeg = try image(type: "public.jpeg")
        let gif = try image(type: "com.compuserve.gif")
        let inputs = [("page2.png", png), ("page01.gif", gif), ("page1.jpg", jpeg)]
        // Different suffixes avoid a comparison tie, and numeric parts still
        // precede 2. Reversing central-directory order must not change pages.
        let (first, firstDirectory) = try parse(inputs)
        let (second, secondDirectory) = try parse(Array(inputs.reversed()))
        let firstBytes = try first.blocks.map { try Data(contentsOf: firstDirectory.appendingPathComponent($0.imagePath!)) }
        let secondBytes = try second.blocks.map { try Data(contentsOf: secondDirectory.appendingPathComponent($0.imagePath!)) }
        XCTAssertEqual(firstBytes, secondBytes)
        XCTAssertEqual(try XCTUnwrap(firstBytes.last), png)
        let other = try image(type: "public.png", color: 144)
        let (tied, tiedDirectory) = try parse([("a/page1.png", png), ("A/page01.png", other)])
        let firstTiedPath = try XCTUnwrap(tied.blocks.first?.imagePath)
        XCTAssertEqual(try Data(contentsOf: tiedDirectory.appendingPathComponent(firstTiedPath)), other)
    }

    func testUnsupportedMissingMismatchedAndTruncatedImagesFail() throws {
        let png = try image(type: "public.png")
        for entries in [[("ComicInfo.xml", Data("metadata".utf8))],
                        [("page1.webp", png)], [("page1.jpg", png)],
                        [("page1.png", Data("not an image".utf8))], [("page1.png", Data(png.prefix(20)))]] {
            XCTAssertThrowsError(try parse(entries))
        }
    }

    func testPageByteDimensionsAndTotalPixelBudgets() throws {
        let png = try image(type: "public.png")
        XCTAssertThrowsError(try parse((0...ComicBookParser.maximumPages).map { ("page\($0).png", png) }))
        XCTAssertThrowsError(try parse([("page1.png", Data(repeating: 0, count: ComicBookParser.maximumPageBytes + 1))]))
        // These are real encoded images. Parsing obtains properties, never a
        // full-size raster, even for dimensions which will be rejected.
        let wide = try image(type: "public.png", width: Int(ComicBookParser.maximumSide) + 1, height: 1)
        XCTAssertThrowsError(try parse([("page1.png", wide)])) { error in
            guard let readerError = error as? ReaderError, case .tooLarge = readerError else {
                return XCTFail("Expected a dimension limit")
            }
        }
        let square = try image(type: "public.png", width: 1000, height: 1000)
        let overTotal = (0...Int(ComicBookParser.maximumTotalPixels / 1_000_000)).map { ("page\($0).png", square) }
        XCTAssertThrowsError(try parse(overTotal)) { error in
            guard let readerError = error as? ReaderError, case .tooLarge = readerError else {
                return XCTFail("Expected a total-pixel limit")
            }
        }
    }

    func testArchiveTraversalEncryptionAndCRCRemainRejected() throws {
        let png = try image(type: "public.png")
        for name in ["../page.png", "/page.png", "images/../../page.png"] {
            XCTAssertThrowsError(try parse([(name, png)]))
        }
        XCTAssertThrowsError(try parse([("page.png", png)], flags: 0x0801))
        XCTAssertThrowsError(try parse([("page.png", png)], badCRC: true))
        // Unsafe metadata is checked by ZIPArchive before metadata filtering.
        XCTAssertThrowsError(try parse([("../ComicInfo.xml", Data()), ("page.png", png)]))
    }

    func testImporterPersistsImagePagesAndFailedImportsLeaveNoPartialBooks() throws {
        let storage = try BookStorage(root: temporary.appendingPathComponent("Library"))
        let png = try image(type: "public.png")
        let source = temporary.appendingPathComponent("Original Comic.cbz")
        try zip([("page2.png", png), ("page1.png", png)]).write(to: source)
        let record = try BookImporter.importFile(source, storage: storage)
        XCTAssertEqual(record.format, "CBZ")
        let document = try storage.document(for: record.id)
        XCTAssertEqual(document.title, "Original Comic"); XCTAssertEqual(document.blocks.count, 2)
        XCTAssertTrue(try storage.text(for: document.blocks[0], book: record.id).isEmpty)
        let bad = temporary.appendingPathComponent("Bad.cbz")
        try zip([("page1.png", png), ("page2.jpg", png)]).write(to: bad)
        XCTAssertThrowsError(try BookImporter.importFile(bad, storage: storage))
        let children = try FileManager.default.contentsOfDirectory(atPath: storage.root.path)
        XCTAssertEqual(children.sorted(), ["Books"])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: storage.root.appendingPathComponent("Books").path), [record.id.uuidString])
    }

    /// Original solid-color pixels encoded by Apple's ImageIO; no external books.
    private func image(type: String, width: Int = 2, height: Int = 2, color: UInt8 = 96) throws -> Data {
        let pixels = Data(repeating: color, count: width * height * 4)
        let provider = try XCTUnwrap(CGDataProvider(data: pixels as CFData))
        let picture = try XCTUnwrap(CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent))
        let output = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(output as CFMutableData, type as CFString, 1, nil))
        CGImageDestinationAddImage(destination, picture, nil)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        return output as Data
    }

    /// Minimal stored ZIP writer so malformed cases are reproducible in Swift.
    private func zip(_ entries: [(String, Data)], flags: UInt16 = 0x0800, badCRC: Bool = false) -> Data {
        var local = Data(), central = Data()
        for (name, bytes) in entries {
            let nameData = Data(name.utf8), offset = UInt32(local.count)
            let checksum = bytes.withUnsafeBytes { crc32(0, $0.bindMemory(to: Bytef.self).baseAddress, uInt(bytes.count)) }
            let crc = UInt32(checksum) ^ (badCRC ? 1 : 0)
            local.comicLE(UInt32(0x04034B50)); local.comicLE(UInt16(20)); local.comicLE(flags)
            for _ in 0..<3 { local.comicLE(UInt16(0)) }
            local.comicLE(crc); local.comicLE(UInt32(bytes.count)); local.comicLE(UInt32(bytes.count))
            local.comicLE(UInt16(nameData.count)); local.comicLE(UInt16(0)); local.append(nameData); local.append(bytes)
            central.comicLE(UInt32(0x02014B50)); central.comicLE(UInt16(20)); central.comicLE(UInt16(20)); central.comicLE(flags)
            for _ in 0..<3 { central.comicLE(UInt16(0)) }
            central.comicLE(crc); central.comicLE(UInt32(bytes.count)); central.comicLE(UInt32(bytes.count))
            central.comicLE(UInt16(nameData.count))
            for _ in 0..<4 { central.comicLE(UInt16(0)) }
            central.comicLE(UInt32(0)); central.comicLE(offset); central.append(nameData)
        }
        let centralOffset = UInt32(local.count), centralSize = UInt32(central.count)
        local.append(central); local.comicLE(UInt32(0x06054B50)); local.comicLE(UInt16(0)); local.comicLE(UInt16(0))
        local.comicLE(UInt16(entries.count)); local.comicLE(UInt16(entries.count))
        local.comicLE(centralSize); local.comicLE(centralOffset); local.comicLE(UInt16(0))
        return local
    }
}

private extension Data {
    mutating func comicLE<T: FixedWidthInteger>(_ number: T) {
        var value = number.littleEndian
        Swift.withUnsafeBytes(of: &value) { append(contentsOf: $0) }
    }
}
