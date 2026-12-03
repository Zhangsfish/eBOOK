import XCTest
import PDFKit
import CoreGraphics
import CoreText
@testable import EBook

final class PDFBookImportTests: XCTestCase {
    private var temporary: URL!

    override func setUpWithError() throws {
        temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: temporary)
    }

    /// Every fixture is drawn here from original text/graphics. No private PDF
    /// or pre-extracted text from a third-party book enters the test bundle.
    private func makePDF(_ pages: [String?], height: CGFloat = 792) throws -> URL {
        let url = temporary.appendingPathComponent(UUID().uuidString + ".pdf")
        var box = CGRect(x: 0, y: 0, width: 612, height: height)
        let context = try XCTUnwrap(CGContext(url as CFURL, mediaBox: &box, nil))
        let font = CTFontCreateWithName("PingFangSC-Regular" as CFString, 14, nil)
        let pixel = Data([40, 90, 160, 255])
        let provider = try XCTUnwrap(CGDataProvider(data: pixel as CFData))
        let image = try XCTUnwrap(CGImage(width: 1, height: 1, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent))
        for text in pages {
            context.beginPDFPage(nil)
            context.draw(image, in: CGRect(x: 36, y: 20, width: 30, height: 30))
            if let text {
                let attributed = NSAttributedString(string: text, attributes: [
                    NSAttributedString.Key(kCTFontAttributeName as String): font,
                    NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 0, alpha: 1)
                ])
                let framesetter = CTFramesetterCreateWithAttributedString(attributed)
                let path = CGPath(rect: CGRect(x: 36, y: 70, width: 540, height: height - 106), transform: nil)
                let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: 0, length: 0), path, nil)
                // A test may not silently draw only the beginning of its text.
                XCTAssertEqual(CTFrameGetVisibleStringRange(frame).length, attributed.length)
                CTFrameDraw(frame, context)
            }
            context.endPDFPage()
        }
        context.closePDF()
        return url
    }

    private func parsed(_ url: URL, title: String = "Original test PDF") throws -> (BookDocument, String) {
        let directory = temporary.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let builder = try BookBuilder(directory: directory)
        let document = try PDFBookParser.parse(url, builder: builder, fallbackTitle: title)
        return (document, try String(contentsOf: directory.appendingPathComponent("content.utf8"), encoding: .utf8))
    }

    func testTextLayerReflowsIntoBoundedBlocksAndPageNavigation() throws {
        let paragraph = "Original river story. The lantern is beside the quiet window.\n"
        let url = try makePDF([
            "中文合成测试。清晨，河边亮起一盏灯。\n" + String(repeating: paragraph, count: 100),
            "FinalMarker. The reader returns to the small bridge."
        ], height: 5000)
        let source = try Data(contentsOf: url)
        let (document, text) = try parsed(url, title: "保留原书名")
        XCTAssertEqual(document.title, "保留原书名")
        XCTAssertNil(document.encoding)
        XCTAssertFalse(document.heuristicTOC)
        XCTAssertTrue(text.contains("中文合成测试"))
        XCTAssertTrue(text.contains("Original river story."))
        XCTAssertTrue(text.contains("FinalMarker."))
        XCTAssertGreaterThan(document.blocks.count, 3)
        XCTAssertTrue(document.blocks.allSatisfy { $0.utf16Count <= BookBuilder.maximumBlockUTF16 })
        XCTAssertEqual(document.toc.map(\.title), [ReaderLocalization.format("第 %d 页", 1), ReaderLocalization.format("第 %d 页", 2)])
        XCTAssertGreaterThan(document.toc[1].block, document.toc[0].block)
        XCTAssertEqual(document.tocEntry(atBlock: document.toc[1].block)?.id, document.toc[1].id)
        XCTAssertEqual(document.totalUTF16, text.utf16.count)
        XCTAssertEqual(try Data(contentsOf: url), source, "Import must not rewrite the selected source")
    }

    func testNativeOutlineLabelsDepthAndPageDestinationsArePreserved() throws {
        let url = try makePDF(["OpeningMarker. Our original opening.", "RiverMarker. Our original river.", "HomeMarker. Our original ending."])
        let pdf = try XCTUnwrap(PDFDocument(url: url))
        let root = PDFOutline()
        let opening = PDFOutline(); opening.label = "第一章：晨光"
        opening.destination = PDFDestination(page: try XCTUnwrap(pdf.page(at: 0)), at: CGPoint(x: 0, y: 700))
        let river = PDFOutline(); river.label = "The River"
        river.destination = PDFDestination(page: try XCTUnwrap(pdf.page(at: 1)), at: CGPoint(x: 0, y: 700))
        opening.insertChild(river, at: 0)
        let home = PDFOutline(); home.label = "归来"
        home.destination = PDFDestination(page: try XCTUnwrap(pdf.page(at: 2)), at: CGPoint(x: 0, y: 700))
        root.insertChild(opening, at: 0); root.insertChild(home, at: 1)
        pdf.outlineRoot = root
        let outlined = temporary.appendingPathComponent("outlined.pdf")
        XCTAssertTrue(pdf.write(to: outlined))

        let (document, _) = try parsed(outlined)
        XCTAssertEqual(document.toc.map(\.title), ["第一章：晨光", "The River", "归来"])
        XCTAssertEqual(document.toc.map(\.depth), [0, 1, 0])
        XCTAssertEqual(document.toc.map(\.block), [0, 1, 2])
        XCTAssertEqual(document.chapters.map(\.title), ["第一章：晨光", "The River", "归来"])
        XCTAssertEqual(document.tocEntry(atBlock: 1)?.title, "The River")
    }

    func testMixedImageAndTextPagesKeepTextAndSkipEmptyPages() throws {
        let url = try makePDF([nil, "MixedTextMarker. This page also contains a raster image.", nil,
                               "LastTextMarker. This text remains readable.", nil])
        let (document, text) = try parsed(url)
        XCTAssertTrue(text.contains("MixedTextMarker."))
        XCTAssertTrue(text.contains("LastTextMarker."))
        XCTAssertEqual(document.blocks.count, 2)
        XCTAssertEqual(document.toc.map(\.title), [ReaderLocalization.format("第 %d 页", 2), ReaderLocalization.format("第 %d 页", 4)])
        XCTAssertTrue(document.blocks.allSatisfy { $0.imagePath == nil })
    }

    func testBlankOutlineTargetAdvancesToTextAndTrailingTargetIsOmitted() throws {
        let url = try makePDF([nil, "NextReadableMarker. A chapter begins after its graphic title page.", nil])
        let pdf = try XCTUnwrap(PDFDocument(url: url))
        let root = PDFOutline()
        for (page, title) in [(0, "Chapter after title image"), (2, "Trailing image")] {
            let item = PDFOutline(); item.label = title
            item.destination = PDFDestination(page: try XCTUnwrap(pdf.page(at: page)), at: .zero)
            root.insertChild(item, at: root.numberOfChildren)
        }
        pdf.outlineRoot = root
        let outlined = temporary.appendingPathComponent("blank-targets.pdf")
        XCTAssertTrue(pdf.write(to: outlined))
        let (document, _) = try parsed(outlined)
        XCTAssertEqual(document.toc.map(\.title), ["Chapter after title image"])
        XCTAssertEqual(document.toc.first?.block, 0)
        XCTAssertEqual(document.chapters.first?.title, "Chapter after title image")
    }

    func testImageOnlyPDFHasActionableErrorAndNoFinishedIndex() throws {
        let url = try makePDF([nil, nil])
        let directory = temporary.appendingPathComponent("image-only")
        let builder = try BookBuilder(directory: directory)
        XCTAssertThrowsError(try PDFBookParser.parse(url, builder: builder, fallbackTitle: "Images")) { error in
            guard let readerError = error as? ReaderError, case .unsupported(let message) = readerError else {
                return XCTFail("Image-only PDF must explain the missing text layer")
            }
            XCTAssertEqual(message, "PDF 没有可提取的文字，请使用含文字层的 PDF。")
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.appendingPathComponent("index.json").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
    }

    func testMalformedPDFAndLockedPDFAreRejectedWithoutUnlocking() throws {
        let malformed = temporary.appendingPathComponent("broken.pdf")
        try Data("%PDF-1.7\nnot a complete PDF".utf8).write(to: malformed)
        XCTAssertThrowsError(try parsed(malformed))
        let url = try makePDF(["PrivateFixtureMarker. Entirely original test text."])
        let pdf = try XCTUnwrap(PDFDocument(url: url))
        let encrypted = temporary.appendingPathComponent("locked.pdf")
        XCTAssertTrue(pdf.write(to: encrypted, withOptions: [.ownerPasswordOption: "synthetic-owner", .userPasswordOption: "synthetic-reader"]))
        XCTAssertTrue(try XCTUnwrap(PDFDocument(url: encrypted)).isLocked)
        XCTAssertThrowsError(try parsed(encrypted)) { error in
            guard let readerError = error as? ReaderError, case .unsupported(let message) = readerError else {
                return XCTFail("Locked PDF must not be read or unlocked")
            }
            XCTAssertEqual(message, "PDF 已锁定，请导入无需密码的版本。")
        }
    }

    func testPDFCopyRestrictionsAreRespectedEvenWhenItOpensWithoutPassword() throws {
        let url = try makePDF(["RestrictedFixtureMarker. Entirely original test text."])
        let pdf = try XCTUnwrap(PDFDocument(url: url))
        let restricted = temporary.appendingPathComponent("restricted.pdf")
        XCTAssertTrue(pdf.write(to: restricted, withOptions: [
            .ownerPasswordOption: "synthetic-owner", .userPasswordOption: "",
            .accessPermissionsOption: NSNumber(value: PDFAccessPermissions.allowsLowQualityPrinting.rawValue)
        ]))
        let reopened = try XCTUnwrap(PDFDocument(url: restricted))
        XCTAssertFalse(reopened.isLocked)
        XCTAssertFalse(reopened.allowsCopying)
        XCTAssertThrowsError(try parsed(restricted)) { error in
            guard let readerError = error as? ReaderError, case .unsupported(let message) = readerError else {
                return XCTFail("A readable PDF's extraction restrictions still apply")
            }
            XCTAssertEqual(message, "这份 PDF 不允许提取文字。")
        }
    }
}
