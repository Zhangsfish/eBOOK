import XCTest
@testable import EBook

final class EnglishTXTHeadingTests: XCTestCase {
    func testEnglishTXTImportCreatesReachableTOCAndPreservesContent() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let titles = ["Prologue", "Chapter 1", "CHAPTER IV", "Chapter 12: The Letter", "Chapter 13 — The Harbour", "Epilogue"]
        let paragraphs = [
            "Clara found a blue envelope beside the bookshop door.",
            "The kettle was still warm when she unfolded the letter.",
            "A little boat waited below the lighthouse.",
            "The letter asked her to bring an old map to the harbour.",
            "They walked home together as the rain began to clear.",
            "She placed the map back between the pages of her favourite book."
        ]
        let sourceText = zip(titles, paragraphs).map { "\($0.0)\n\($0.1)" }.joined(separator: "\n\n")
        let source = root.appendingPathComponent("The Blue Envelope.txt")
        try Data(sourceText.utf8).write(to: source)
        let storage = try BookStorage(root: root.appendingPathComponent("Library"))
        let book = try BookImporter.importFile(source, storage: storage)
        let document = try storage.document(for: book.id)

        XCTAssertEqual(book.title, "The Blue Envelope")
        XCTAssertTrue(document.heuristicTOC)
        XCTAssertEqual(document.chapters.map(\.title), titles)
        XCTAssertEqual(document.toc.map(\.title), titles)
        XCTAssertEqual(document.toc.map(\.block), document.chapters.map(\.firstBlock))
        for (entry, paragraph) in zip(document.toc, paragraphs) {
            let body = try storage.text(for: document.blocks[entry.block], book: book.id)
            XCTAssertTrue(body.hasPrefix(entry.title))
            XCTAssertTrue(body.contains(paragraph))
            XCTAssertEqual(document.tocEntry(atBlock: entry.block)?.id, entry.id)
        }
        let restored = try document.blocks.map { try storage.text(for: $0, book: book.id) }.joined()
        for paragraph in paragraphs { XCTAssertTrue(restored.contains(paragraph)) }
        XCTAssertEqual(try String(contentsOf: source, encoding: .utf8), sourceText)
    }

    func testRejectsOrdinaryNumberedLinesProseAndInvalidChapterLabels() {
        let rejected = [
            "1. Buy paper\n2. Write a note\n3. Read a book",
            "001 item\n002 another item\n003 final item",
            "Chapter 1 was difficult.", "I started reading Chapter 12: The Letter.",
            "Chapter 12: The letter arrived. She opened it.", "Chapter IIV", "Chapter CIVIL",
            "Chapter 100000", "Chapter 0", "Prologue to an unfinished conversation",
            "Chapter 12: " + String(repeating: "a", count: 41)
        ]
        for text in rejected { XCTAssertTrue(TXTHeadings.detect(in: text).isEmpty, text) }
    }

    func testMixedChineseAndEnglishHeadingsRetainSourceTitles() {
        let text = """
        序章
        海边的书店刚刚开门。
        Chapter 1: A Quiet Morning
        A reader paused by the window.
        第二章 来信
        柜台上有一封蓝色的信。
        CHAPTER III.
        She opened the envelope.
        Epilogue
        The rain had stopped.
        """
        XCTAssertEqual(TXTHeadings.detect(in: text), [
            0: "序章", 2: "Chapter 1: A Quiet Morning", 4: "第二章 来信", 6: "CHAPTER III.", 8: "Epilogue"
        ])
    }
}
