import Foundation
import XCTest
@testable import EBook

final class KindleBookImportTests: XCTestCase {
    private var temporary: URL!
    private let chapterTitles = ["第一章 清晨的纸船", "Chapter 2 The Quiet Bridge", "第三章 灯下归来"]
    private let phrases = [
        "清晨的河边，一只纸船沿着浅浅的水纹慢慢前行。",
        "Each step on the quiet bridge sounded softer than the last.",
        "灯下归来的人，把地图放回书架，也把明天留在心里。"
    ]
    override func setUpWithError() throws {
        temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: temporary) }

    private func fixture(_ name: String) throws -> Data {
        let folder = try XCTUnwrap(Bundle(for: Self.self).resourceURL)
        return try Data(contentsOf: folder.appendingPathComponent("Fixtures/\(name)"))
    }
    private func storage() throws -> BookStorage {
        try BookStorage(root: temporary.appendingPathComponent(UUID().uuidString))
    }
    private func source(_ data: Data, name: String) throws -> URL {
        let path = temporary.appendingPathComponent(name)
        try data.write(to: path)
        return path
    }
    private func recordOffset(_ data: Data, index: Int = 0) throws -> Int {
        let offset = 78 + index * 8
        guard offset >= 0, offset + 4 <= data.count else {
            throw NSError(domain: "OriginalKindleFixture", code: 1)
        }
        return (0..<4).reduce(0) { ($0 << 8) | Int(data[offset + $1]) }
    }
    private func be16(_ data: Data, _ offset: Int) -> Int { Int(data[offset]) << 8 | Int(data[offset + 1]) }
    private func be32(_ data: Data, _ offset: Int) -> Int {
        (0..<4).reduce(0) { ($0 << 8) | Int(data[offset + $1]) }
    }
    private func checkOriginalBook(_ document: BookDocument, storage: BookStorage, id: UUID) throws {
        XCTAssertEqual(document.title, "Original Kindle Walks")
        XCTAssertEqual(document.author, "eBOOK Synthetic Fixtures")
        let text = try document.blocks.map { try storage.text(for: $0, book: id) }.joined(separator: "\n")
        XCTAssertTrue(document.blocks.allSatisfy { $0.utf16Count <= 1600 })
        XCTAssertFalse(text.contains("\u{FFFD}"))
        for phrase in phrases { XCTAssertTrue(text.contains(phrase), phrase) }
        XCTAssertTrue(text.contains("她把 Reader 42 写在便笺上，然后笑着说：“旅程刚刚开始。”"))
        for chapter in 1...3 {
            for paragraph in 1...18 {
                let marker = "原创段落 \(chapter)-\(paragraph)。"
                XCTAssertEqual(text.components(separatedBy: marker).count - 1, 1,
                               "Every original paragraph must appear once, including in a hybrid MOBI")
            }
        }
        var destinations: [Int] = []
        for (index, title) in chapterTitles.enumerated() {
            let item = try XCTUnwrap(document.toc.first { $0.title.contains(title) }, title)
            let destination = try XCTUnwrap(document.blocks.indices.contains(item.block) ? item.block : nil)
            destinations.append(destination)
            let nearby = try document.blocks[destination..<min(destination + 2, document.blocks.count)]
                .map { try storage.text(for: $0, book: id) }.joined(separator: "\n")
            XCTAssertTrue(nearby.contains(phrases[index]), "A chapter must navigate to its body")
        }
        XCTAssertLessThan(destinations[0], destinations[1]); XCTAssertLessThan(destinations[1], destinations[2])
        var state = LibraryState()
        var record = BookRecord(id: id, title: document.title, author: document.author, format: "MOBI", fingerprint: "original-fixture")
        record.reading = ReadingAnchor(block: destinations[1], fraction: 0.25)
        state.books = [record]
        try storage.saveLibrary(state)
        XCTAssertEqual(try storage.loadLibrary().books[0].reading, record.reading)
    }
    private func checkImport(_ data: Data, name: String, expectedFormat: String) throws {
        let store = try storage()
        let record = try BookImporter.importFile(source(data, name: name), storage: store)
        XCTAssertEqual(record.format, expectedFormat)
        try checkOriginalBook(store.document(for: record.id), storage: store, id: record.id)
    }
    private func assertNoPartialBooks(_ storage: BookStorage) throws {
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: storage.root.path), ["Books"])
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: storage.root.appendingPathComponent("Books").path).isEmpty)
    }

    func testMOBI6PreservesOriginalChineseEnglishAndChapterNavigation() throws {
        let data = try fixture("kindle_original_mobi6.mobi")
        let header = try recordOffset(data)
        XCTAssertEqual(data.subdata(in: 60..<68), Data("BOOKMOBI".utf8))
        XCTAssertEqual(be16(data, header), 2, "Calibre really generated PalmDOC-compressed text")
        XCTAssertEqual(be32(data, header + 36), 6)
        try checkImport(data, name: "Original.mobi", expectedFormat: "MOBI")
    }

    func testLegacyAZWUsesSameMOBIBytesAndNormalImporter() throws {
        let original = try fixture("kindle_original_mobi6.mobi")
        let path = try source(original, name: "Original.azw")
        XCTAssertEqual(try Data(contentsOf: path), original,
                       "Legacy AZW here is the same unprotected MOBI container, not another conversion")
        let store = try storage()
        let record = try BookImporter.importFile(path, storage: store)
        XCTAssertEqual(record.format, "AZW")
        try checkOriginalBook(store.document(for: record.id), storage: store, id: record.id)
    }

    func testAZW3KF8PreservesOriginalChapters() throws {
        let data = try fixture("kindle_original_kf8.azw3")
        let header = try recordOffset(data)
        XCTAssertEqual(be16(data, header), 2)
        XCTAssertEqual(be32(data, header + 36), 8, "A real KF8 output, never renamed MOBI6")
        try checkImport(data, name: "Original.azw3", expectedFormat: "AZW3")
    }

    func testComboMOBIPreservesAllOriginalText() throws {
        let data = try fixture("kindle_original_combo.mobi")
        XCTAssertEqual(be32(data, try recordOffset(data) + 36), 6)
        XCTAssertEqual(be32(data, try recordOffset(data, index: 10) + 36), 8,
                       "This Calibre both fixture actually contains its second KF8 header")
        try checkImport(data, name: "Original-combo.mobi", expectedFormat: "MOBI")
    }

    func testProtectedHeaderIsRejectedWithoutPartialBooks() throws {
        // These are synthetic header mutations of our original free text.
        // They test refusal, not actual encryption, decryption or DRM removal.
        for name in ["kindle_original_mobi6.mobi", "kindle_original_kf8.azw3", "kindle_original_combo.mobi"] {
            var data = try fixture(name)
            let header = try recordOffset(data)
            data[header + 12] = 0; data[header + 13] = 2
            let store = try storage()
            XCTAssertThrowsError(try BookImporter.importFile(source(data, name: name), storage: store)) { error in
                guard let readerError = error as? ReaderError, case .unsupported = readerError else {
                    return XCTFail("A protected header must be refused as unsupported")
                }
            }
            try assertNoPartialBooks(store)
        }
    }

    func testMalformedAndTruncatedContainersLeaveNoPartialBooks() throws {
        let original = try fixture("kindle_original_mobi6.mobi")
        var badSignature = original; badSignature[60] = 0
        var badOffset = original
        badOffset.replaceSubrange(78..<82, with: [0xFF, 0xFF, 0xFF, 0xFF])
        var badCount = original; badCount[76] = 0xFF; badCount[77] = 0xFF
        let header = try recordOffset(original)
        var badTextCount = original
        badTextCount[header + 8] = 0xFF; badTextCount[header + 9] = 0xFF
        let variants = [badSignature, badOffset, badCount, badTextCount]
            + [1, 77, header + 8, original.count / 2].map { Data(original.prefix($0)) }
        for (index, data) in variants.enumerated() {
            let store = try storage()
            XCTAssertThrowsError(try BookImporter.importFile(source(data, name: "Malformed-\(index).mobi"), storage: store))
            try assertNoPartialBooks(store)
        }
    }
}
