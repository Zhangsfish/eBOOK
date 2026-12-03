import Foundation
import UniformTypeIdentifiers
import XCTest
@testable import EBook

final class AdditionalFormatImportTests: XCTestCase {
    private func withBook(_ name: String, source: String,
                          check: (BookRecord, BookDocument, String) throws -> Void) throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let storage = try BookStorage(root: dir)
        let url = dir.appendingPathComponent(name)
        try Data(source.utf8).write(to: url)
        let record = try BookImporter.importFile(url, storage: storage)
        let book = try storage.document(for: record.id)
        let text = try book.blocks.map { try storage.text(for: $0, book: record.id) }.joined(separator: "\n")
        try check(record, book, text)
    }

    func testRTFDecodesUnicodeAndBuildsReadableParagraphs() throws {
        try withBook("Morning.RTF", source: #"{\rtf1\ansi\uc1 \u26216?\par Early light.}"#) { record, _, text in
            XCTAssertEqual(record.format, "RTF")
            XCTAssertTrue(text.contains("晨"))
            XCTAssertTrue(text.contains("Early light."))
        }
    }

    func testStandaloneHTMLReflowsTextWithoutExecutingMarkup() throws {
        let html = """
            <html><head><title>Morning</title></head><body>
            <h1>Window</h1><p>晨光<br>Early light.</p>
            <script>Ignore this.</script><style>Ignore this too.</style>
            <h2>Garden</h2><p>青草。</p><img src="https://example.invalid/cloud.png" />
            </body></html>
            """
        try withBook("Morning.html", source: html) { record, document, text in
            XCTAssertEqual(record.title, "Morning")
            XCTAssertEqual(document.toc.map(\.title), ["Window", "Garden"])
            XCTAssertEqual(document.toc.map(\.depth), [0, 1])
            XCTAssertTrue(text.contains("晨光")); XCTAssertTrue(text.contains("Early light.")); XCTAssertTrue(text.contains("青草。"))
            XCTAssertFalse(text.contains("Ignore")); XCTAssertFalse(text.contains("cloud.png"))
            XCTAssertTrue(document.blocks.allSatisfy { $0.imagePath == nil })
        }
    }

    func testMarkdownHeadingsBecomeNavigationDestinations() throws {
        try withBook("Notes.md", source: "# 晨光\n书房。\n## 傍晚\n林间。") { record, document, text in
            XCTAssertEqual(record.format, "MD")
            XCTAssertEqual(document.toc.map(\.title), ["晨光", "傍晚"])
            XCTAssertGreaterThan(document.toc[1].block, document.toc[0].block)
            XCTAssertTrue(text.contains("书房。")); XCTAssertTrue(text.contains("林间。"))
        }
    }

    @MainActor func testFilesPickerIncludesNewTypesWithNoCatchAll() throws {
        let pickerTypes = BookDocumentPicker.supportedContentTypes
        XCTAssertFalse(pickerTypes.contains(.data))
        XCTAssertTrue(pickerTypes.contains(.pdf))
        for ext in ["epub", "rtf", "docx", "odt", "fb2", "fbz", "cbz", "xhtml", "md", "mobi", "azw", "azw3"] {
            let type = try XCTUnwrap(UTType(filenameExtension: ext), ext)
            XCTAssertTrue(pickerTypes.contains(type), ext)
        }
    }
}
