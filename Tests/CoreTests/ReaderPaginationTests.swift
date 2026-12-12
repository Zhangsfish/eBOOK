import XCTest
import UIKit
@testable import EBook

@MainActor final class ReaderPaginationTests: XCTestCase {
    private var root: URL!
    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("Pagination-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }
    private func book() throws -> (BookStorage, BookRecord, BookDocument) {
        let path = root.appendingPathComponent("原创分页.txt")
        let text = String(repeating: "清晨的小路很安静，小宁拿着一本旧书，慢慢走到窗边。她读完这一段，又望向远处的石桥。\n\n", count: 120)
        try Data(text.utf8).write(to: path)
        let storage = try BookStorage(root: root.appendingPathComponent("Library"))
        let record = try BookImporter.importFile(path, storage: storage)
        return (storage, record, try storage.document(for: record.id))
    }
    func testSeekWithinSingleBlockAndResolveSurrogatePair() throws {
        let path = root.appendingPathComponent("Short.txt")
        try Data(String(repeating: "甲😀乙。", count: 200).utf8).write(to: path)
        let storage = try BookStorage(root: root.appendingPathComponent("Short"))
        let record = try BookImporter.importFile(path, storage: storage)
        let doc = try storage.document(for: record.id)
        XCTAssertEqual(doc.blocks.count, 1)
        let middle = doc.readingAnchor(atProgress: 0.42)
        XCTAssertEqual(middle.utf16Offset, 420)
        XCTAssertEqual(doc.progress(at: middle), 0.42, accuracy: 0.000001)
        XCTAssertEqual(doc.readingAnchor(at: TextPosition(utf16Offset: 420)), middle)
        let insideEmoji = doc.readingAnchor(atProgress: 0.002)
        let engine = ReaderPaginator(document: doc, storage: storage, bookID: record.id,
                                     preferences: ReaderPreferences(), size: CGSize(width: 320, height: 500))
        let point = TextPosition(utf16Offset: try XCTUnwrap(insideEmoji.utf16Offset))
        let page = try XCTUnwrap(engine.landingPage(at: point))
        XCTAssertEqual(page.start.utf16Offset, 1)
        XCTAssertTrue(page.text.string.hasPrefix("😀乙。"))
        XCTAssertFalse(page.text.string.contains("\u{FFFD}"))
    }
    func testLastPageProgressAndExactStartSurviveReopening() throws {
        let (storage, book, doc) = try book()
        for block in doc.blocks {
            let atBoundary = doc.readingAnchor(atProgress: doc.progress(block: block.id))
            XCTAssertEqual(atBoundary.block, block.id)
            XCTAssertEqual(atBoundary.utf16Offset, 0)
        }
        let engine = ReaderPaginator(document: doc, storage: storage, bookID: book.id,
                                     preferences: ReaderPreferences(), size: CGSize(width: 320, height: 500))
        let target = doc.readingAnchor(atProgress: 1)
        let point = TextPosition(block: target.block, utf16Offset: try XCTUnwrap(target.utf16Offset))
        let last = try XCTUnwrap(engine.landingPage(at: point))
        XCTAssertFalse(last.text.string.isEmpty)
        XCTAssertEqual(last.end.block, doc.blocks.count)
        XCTAssertNil(try engine.page(at: last.end))
        let anchor = last.anchor(in: doc)
        XCTAssertEqual(anchor.block, last.start.block)
        XCTAssertEqual(anchor.utf16Offset, last.start.utf16Offset)
        XCTAssertEqual(doc.progress(at: anchor), 1)
        var state = LibraryState()
        state.books = [book]
        try storage.saveLibrary(state)
        let library = LibraryModel(root: storage.root)
        library.updateReading(book.id, anchor: anchor, progress: doc.progress(at: anchor))
        let saved = try XCTUnwrap(storage.loadLibrary().books.first)
        XCTAssertEqual(doc.restoredAnchor(saved.reading), anchor)
        XCTAssertEqual(saved.readingProgress, 1)
        XCTAssertEqual(saved.listening, TextPosition())
    }
    func testCorruptIndexAndOutOfBoundsSavedStateStayRecoverable() throws {
        let (storage, book, doc) = try book()
        var state = LibraryState()
        state.books = [book]
        state.books[0].readingProgress = 1e100
        state.books[0].reading = ReadingAnchor(block: .max, fraction: -2, utf16Offset: -500)
        try storage.saveLibrary(state)
        let saved = try XCTUnwrap(storage.loadLibrary().books.first)
        XCTAssertEqual(saved.readingProgress, 1)
        XCTAssertEqual(doc.restoredAnchor(saved.reading), ReadingAnchor(block: doc.blocks.count - 1, utf16Offset: 0))
        var badBlock = doc.blocks[0]
        badBlock.utf16Count -= 1
        XCTAssertThrowsError(try storage.text(for: badBlock, book: book.id))
        var corrupt = doc
        let index = storage.directory(for: book.id).appendingPathComponent("index.json")
        corrupt.blocks[0].chapter = -1
        try JSONEncoder().encode(corrupt).write(to: index)
        XCTAssertThrowsError(try storage.document(for: book.id))
        try JSONEncoder().encode(doc).write(to: index)
        XCTAssertEqual(try storage.document(for: book.id).blocks.count, doc.blocks.count)
    }
    func testShortRowsCanAdvanceThroughEveryWindowAndSettleAtEnd() {
        for total in [1, 12, 13, 55, 1875] {
            var window = ReadingWindow(total: total)
            for _ in 0..<total {
                XCTAssertLessThan(window.minimumScrollableRow, window.count)
                let anchor = window.lowerBound + window.minimumScrollableRow
                guard window.shouldMove(at: anchor) else { break }
                let next = ReadingWindow(total: total, anchor: anchor)
                XCTAssertGreaterThan(next.lowerBound, window.lowerBound)
                window = next
            }
            XCTAssertEqual(window.upperBound, total)
            XCTAssertFalse(window.shouldMove(at: window.lowerBound + window.minimumScrollableRow))
        }
    }
    func testWideColumnsUseSamePageBoundariesAndVoiceChangesKeepLayout() throws {
        let (storage, book, doc) = try book()
        var prefs = ReaderPreferences()
        let original = prefs
        prefs.voiceIdentifier = "local-example"
        prefs.speechRate = 0.55
        XCTAssertFalse(prefs.differsInAppearance(from: original))
        prefs.fontSize = 36
        XCTAssertTrue(prefs.differsInAppearance(from: original))
        XCTAssertEqual(ReaderTextLayout.width(in: 390), 342)
        XCTAssertEqual(ReaderTextLayout.width(in: 1024), 700)
        let pages = try [748, 1024, 1366].map { width -> ReaderPageSlice in
            let engine = ReaderPaginator(document: doc, storage: storage, bookID: book.id,
                                         preferences: prefs, size: CGSize(width: CGFloat(width), height: 540))
            return try XCTUnwrap(engine.page(at: TextPosition()))
        }
        XCTAssertTrue(pages.allSatisfy { $0.end == pages[0].end && $0.text.string == pages[0].text.string })
    }
    func testViewportPagesPreserveAllSourceAndBoundedCaches() throws {
        let (storage, book, document) = try book()
        let expected = try document.blocks.map { try storage.text(for: $0, book: book.id) }.joined()
        var prefs = ReaderPreferences(); prefs.fontSize = 24
        let paginator = ReaderPaginator(document: document, storage: storage, bookID: book.id, preferences: prefs, size: CGSize(width: 240, height: 220))
        var cursor = TextPosition(), output = "", pages = 0
        while let page = try paginator.page(at: cursor) {
            XCTAssertEqual(page.start, cursor)
            XCTAssertNotEqual(page.end, cursor)
            output += page.text.string; cursor = page.end; pages += 1
            if pages > 500 { XCTFail("Pagination must advance and terminate"); break }
        }
        XCTAssertEqual(output, expected)
        XCTAssertGreaterThan(pages, 64)
        XCTAssertLessThanOrEqual(paginator.maximumSourceBlocksObserved, 4)
        XCTAssertLessThanOrEqual(paginator.cachedTextBlocks, 8)
        XCTAssertLessThanOrEqual(paginator.cachedPredecessors, 64)
    }
    func testForwardBackwardAndUncachedJumpRemainContiguous() throws {
        let (storage, book, document) = try book()
        let paginator = ReaderPaginator(document: document, storage: storage, bookID: book.id, preferences: ReaderPreferences(), size: CGSize(width: 320, height: 500))
        let first = try XCTUnwrap(paginator.page(at: TextPosition()))
        let second = try XCTUnwrap(paginator.page(at: first.end))
        let previous = try XCTUnwrap(paginator.previous(before: second.start))
        XCTAssertEqual(previous.start, first.start); XCTAssertEqual(previous.end, second.start)
        XCTAssertEqual(previous.text.string, first.text.string)
        let target = TextPosition(block: 2, utf16Offset: 300)
        let before = try XCTUnwrap(paginator.previous(before: target))
        XCTAssertEqual(before.end, target)
        XCTAssertEqual(try paginator.page(at: before.end)?.start, target)
        XCTAssertNil(try paginator.previous(before: TextPosition()))
        XCTAssertNil(try paginator.page(at: TextPosition(block: document.blocks.count)))
    }
    func testTypographyAndViewportReflowKeepExactSourceStart() throws {
        let (storage, book, document) = try book()
        let small = ReaderPaginator(document: document, storage: storage, bookID: book.id, preferences: ReaderPreferences(), size: CGSize(width: 320, height: 500))
        let first = try XCTUnwrap(small.page(at: TextPosition()))
        let old = try XCTUnwrap(small.page(at: first.end))
        var prefs = ReaderPreferences(); prefs.fontSize = 32; prefs.lineSpacing = 15
        let large = ReaderPaginator(document: document, storage: storage, bookID: book.id, preferences: prefs, size: CGSize(width: 320, height: 500))
        let reflow = try XCTUnwrap(large.page(at: old.start))
        XCTAssertEqual(reflow.start, old.start)
        XCTAssertLessThan(reflow.text.length, old.text.length)
        let rotated = ReaderPaginator(document: document, storage: storage, bookID: book.id, preferences: prefs, size: CGSize(width: 600, height: 300))
        XCTAssertEqual(try rotated.page(at: old.start)?.start, old.start)
    }
    func testEPUBImageOwnPagePreservesFollowingPosition() throws {
        let storage = try BookStorage(root: root.appendingPathComponent("EPUB"))
        let fixture = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "synthetic", withExtension: "epub", subdirectory: "Fixtures"))
        let book = try BookImporter.importFile(fixture, storage: storage)
        let document = try storage.document(for: book.id)
        let index = try XCTUnwrap(document.blocks.firstIndex { $0.imagePath != nil })
        let engine = ReaderPaginator(document: document, storage: storage, bookID: book.id, preferences: ReaderPreferences(), size: CGSize(width: 320, height: 500))
        let page = try XCTUnwrap(engine.page(at: TextPosition(block: index)))
        XCTAssertNotNil(page.image); XCTAssertEqual(page.text.length, 0)
        XCTAssertEqual(page.end, TextPosition(block: index + 1))
    }
    func testLegacyPreferencesAndAnchorsMigrateWithIndependentShelfAppearance() throws {
        let prefs = try JSONDecoder().decode(ReaderPreferences.self, from: Data(#"{"theme":"dark","fontSize":27,"speechRate":0.6}"#.utf8))
        XCTAssertEqual(prefs.theme, .dark); XCTAssertEqual(prefs.shelfAppearance, .system)
        XCTAssertEqual(prefs.readingMode, .vertical)
        let anchor = try JSONDecoder().decode(ReadingAnchor.self, from: Data(#"{"block":3,"fraction":0.4}"#.utf8))
        XCTAssertNil(anchor.utf16Offset)
        let library = LibraryModel(root: root.appendingPathComponent("Preferences"))
        var updated = prefs; updated.shelfAppearance = .light; updated.readingMode = .horizontal
        library.setPreferences(updated)
        let reopened = LibraryModel(root: root.appendingPathComponent("Preferences"))
        XCTAssertEqual(reopened.state.preferences.theme, .dark)
        XCTAssertEqual(reopened.state.preferences.shelfAppearance, .light)
        XCTAssertEqual(reopened.state.preferences.readingMode, .horizontal)
        let precise = ReadingAnchor(block: 3, fraction: 0.4, utf16Offset: 100)
        XCTAssertEqual(try JSONDecoder().decode(ReadingAnchor.self, from: JSONEncoder().encode(precise)), precise)
    }
}
