import XCTest
import zlib
@testable import EBook

/// All input is original, in-memory text and a tiny stored-ZIP writer. No books,
/// network resources, Office runtime or externally generated binaries are used.
final class StructuredBookImportTests: XCTestCase {
    private var temporary: URL!
    override func setUpWithError() throws {
        temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: temporary) }

    private func parse(_ data: Data, format: String) throws -> (BookDocument, String) {
        let directory = temporary.appendingPathComponent(UUID().uuidString)
        let document = try StructuredBookParser.parse(data, format: format, builder: BookBuilder(directory: directory), fallbackTitle: "Original fallback")
        let text = try String(contentsOf: directory.appendingPathComponent("content.utf8"), encoding: .utf8)
        return (document, text)
    }
    private func fb2(_ body: String, metadata: String = "") -> Data {
        Data("<?xml version=\"1.0\" encoding=\"UTF-8\"?><FictionBook xmlns=\"http://www.gribuser.ru/xml/fictionbook/2.0\"><description><title-info>\(metadata)</title-info></description><body>\(body)</body><body name=\"notes\"><section><p>NOTES_NOT_IMPORTED</p></section></body><binary id=\"cover\">BINARY_NOT_IMPORTED</binary></FictionBook>".utf8)
    }
    private let word = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
    private let office = "urn:oasis:names:tc:opendocument:xmlns:office:1.0"
    private let odtText = "urn:oasis:names:tc:opendocument:xmlns:text:1.0"
    private func docx(_ body: String, styles: String? = nil, core: String? = nil, contentType: String = "application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml", extra: [(String, Data)] = []) -> Data {
        var entries: [(String, Data)] = [
            ("[Content_Types].xml", Data("<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\"><Override PartName=\"/word/document.xml\" ContentType=\"\(contentType)\"/></Types>".utf8)),
            ("word/document.xml", Data("<w:document xmlns:w=\"\(word)\"><w:body>\(body)</w:body></w:document>".utf8))
        ]
        if let styles { entries.append(("word/styles.xml", Data("<w:styles xmlns:w=\"\(word)\">\(styles)</w:styles>".utf8))) }
        if let core { entries.append(("docProps/core.xml", Data("<cp:coreProperties xmlns:cp=\"http://schemas.openxmlformats.org/package/2006/metadata/core-properties\" xmlns:dc=\"http://purl.org/dc/elements/1.1/\">\(core)</cp:coreProperties>".utf8))) }
        return Data.storedBookZIP(entries + extra)
    }
    private func odt(_ body: String, meta: String? = nil, extra: [(String, Data)] = []) -> Data {
        var entries = [("mimetype", Data("application/vnd.oasis.opendocument.text".utf8)),
                       ("content.xml", Data("<office:document-content xmlns:office=\"\(office)\" xmlns:text=\"\(odtText)\" xmlns:table=\"urn:oasis:names:tc:opendocument:xmlns:table:1.0\" xmlns:draw=\"urn:oasis:names:tc:opendocument:xmlns:drawing:1.0\"><office:body><office:text>\(body)</office:text></office:body></office:document-content>".utf8))]
        if let meta { entries.append(("meta.xml", Data("<office:document-meta xmlns:office=\"\(office)\" xmlns:dc=\"http://purl.org/dc/elements/1.1/\"><office:meta>\(meta)</office:meta></office:document-meta>".utf8))) }
        return Data.storedBookZIP(entries + extra)
    }

    func testFB2MetadataNestedSectionsAndTextOnlyFlow() throws {
        let source = fb2("<p>Opening beside the window.</p><section><title><p>Part <emphasis>One</emphasis></p></title><epigraph><p>The lamp was still warm.</p></epigraph><p>A river &amp; a road.</p><section><title><p>A small turn</p></title><p>The path led home.</p></section></section><section><title><p>Part Two</p></title><p>Evening arrived.</p></section>", metadata: "<book-title>Original River</book-title><author><first-name>Original</first-name><last-name>Writer</last-name></author>")
        let (document, text) = try parse(source, format: "fb2")
        XCTAssertEqual(document.title, "Original River"); XCTAssertEqual(document.author, "Original Writer")
        XCTAssertEqual(document.toc.map(\.title), ["Part One", "A small turn", "Part Two"])
        XCTAssertEqual(document.toc.map(\.depth), [0, 1, 0]); XCTAssertFalse(document.heuristicTOC)
        XCTAssertGreaterThan(document.toc[0].block, 0)
        XCTAssertTrue(text.contains("The lamp was still warm.")); XCTAssertTrue(text.contains("A river & a road."))
        XCTAssertFalse(text.contains("NOT_IMPORTED"))
        XCTAssertTrue(document.toc.allSatisfy { $0.block >= 0 && $0.block < document.blocks.count })
    }

    func testFBZSingleNestedFB2AndContainerRestrictions() throws {
        let source = fb2("<section><title><p>Morning</p></title><p>We opened the shutters.</p></section>")
        let (document, text) = try parse(Data.storedBookZIP([("story/", Data()), ("story/original.FB2", source)]), format: "fbz")
        XCTAssertEqual(document.toc.map(\.title), ["Morning"]); XCTAssertTrue(text.contains("shutters"))
        for entries in [[("one.fb2", source), ("two.fb2", source)], [("one.fb2", source), ("extra.txt", Data("extra".utf8))], [("not-a-book.docx", source)], [("../escape.fb2", source)], [("same.fb2", source), ("same.fb2", source)]] {
            XCTAssertThrowsError(try parse(Data.storedBookZIP(entries), format: "fbz"))
        }
        XCTAssertThrowsError(try parse(Data.storedBookZIP([("one.fb2", source)], badCRC: true), format: "fbz"))
    }

    func testDOCXRunTextMetadataStyleInheritanceAndReachableTOC() throws {
        let styles = "<w:style w:type=\"paragraph\" w:styleId=\"Heading2\"><w:name w:val=\"heading 2\"/></w:style><w:style w:type=\"paragraph\" w:styleId=\"MyHeading\"><w:basedOn w:val=\"Heading2\"/></w:style>"
        let source = docx("<w:p><w:pPr><w:outlineLvl w:val=\"0\"/></w:pPr><w:r><w:t>Morning</w:t></w:r></w:p><w:p><w:r><w:t xml:space=\"preserve\">Good </w:t></w:r><w:r><w:t>morning.</w:t><w:br/><w:t>A second line.</w:t><w:tab/><w:t>After tab.</w:t></w:r></w:p><w:p><w:pPr><w:pStyle w:val=\"MyHeading\"/></w:pPr><w:r><w:t>A small turn</w:t></w:r></w:p><w:p><w:r><w:t>The gate stood open.</w:t></w:r></w:p>", styles: styles, core: "<dc:title>Original Door</dc:title><dc:creator>Original Writer</dc:creator>")
        let (document, text) = try parse(source, format: "docx")
        XCTAssertEqual(document.title, "Original Door"); XCTAssertEqual(document.author, "Original Writer")
        XCTAssertEqual(document.toc.map(\.title), ["Morning", "A small turn"]); XCTAssertEqual(document.toc.map(\.depth), [0, 1])
        XCTAssertGreaterThan(document.toc[1].block, document.toc[0].block)
        XCTAssertTrue(text.contains("Good morning.\nA second line.\tAfter tab."))
        XCTAssertEqual(document.tocEntry(atBlock: document.blocks.count - 1)?.title, "A small turn")
        let bodyOutline = "<w:p><w:pPr><w:pStyle w:val=\"Heading1\"/><w:outlineLvl w:val=\"9\"/></w:pPr><w:r><w:t>Body despite heading style.</w:t></w:r></w:p>"
        XCTAssertTrue(try parse(docx(bodyOutline), format: "docx").0.toc.isEmpty)
    }

    func testDOCXTableOrderHyperlinkDisplayAndExcludedObjects() throws {
        let body = "<w:p><w:r><w:t>Before.</w:t></w:r><w:del><w:r><w:delText>DELETED_NOT_IMPORTED</w:delText></w:r></w:del><w:r><w:drawing><w:txbxContent><w:p><w:r><w:t>FLOATING_NOT_IMPORTED</w:t></w:r></w:p></w:txbxContent></w:drawing></w:r></w:p><w:tbl><w:tr><w:tc><w:p><w:r><w:t>Cell one.</w:t></w:r></w:p></w:tc><w:tc><w:p><w:hyperlink><w:r><w:t>Link display.</w:t></w:r></w:hyperlink></w:p></w:tc></w:tr></w:tbl><w:p><w:r><w:t>After.</w:t></w:r></w:p>"
        let (_, text) = try parse(docx(body, extra: [("word/_rels/document.xml.rels", Data("RELATIONSHIPS_NOT_IMPORTED".utf8)), ("word/header1.xml", Data("HEADER_NOT_IMPORTED".utf8))]), format: "docx")
        XCTAssertEqual(text, "Before.\n\nCell one.\n\nLink display.\n\nAfter.")
        XCTAssertFalse(text.contains("NOT_IMPORTED"))
    }

    func testDOCXRejectsWrongTypeMacrosMissingBodyAndCorruptPackage() throws {
        let paragraph = "<w:p><w:r><w:t>Original.</w:t></w:r></w:p>"
        XCTAssertThrowsError(try parse(docx(paragraph, contentType: "application/vnd.ms-word.document.macroEnabled.main+xml"), format: "docx"))
        XCTAssertThrowsError(try parse(docx(paragraph, extra: [("word/vbaProject.bin", Data([1, 2, 3]))]), format: "docx"))
        XCTAssertThrowsError(try parse(Data.storedBookZIP([("word/document.xml", Data("<document/>".utf8))]), format: "docx"))
        XCTAssertThrowsError(try parse(Data("not a zip".utf8), format: "docx"))
    }

    func testODTMetadataOutlineSpacesTablesAndExcludedNotes() throws {
        let body = "<text:h text:outline-level=\"1\">Morning</text:h><text:p>We<text:s text:c=\"3\"/>opened<text:tab/>the<text:line-break/>window.<text:note><text:note-body><text:p>NOTE_NOT_IMPORTED</text:p></text:note-body></text:note></text:p><text:h text:outline-level=\"2\">A small turn</text:h><table:table><table:table-row><table:table-cell><text:p>Cell text.</text:p></table:table-cell></table:table-row></table:table><draw:frame><text:p>DRAWING_NOT_IMPORTED</text:p></draw:frame>"
        let (document, text) = try parse(odt(body, meta: "<dc:title>Original Window</dc:title><dc:creator>Original Writer</dc:creator>"), format: "odt")
        XCTAssertEqual(document.title, "Original Window"); XCTAssertEqual(document.author, "Original Writer")
        XCTAssertEqual(document.toc.map(\.title), ["Morning", "A small turn"]); XCTAssertEqual(document.toc.map(\.depth), [0, 1])
        XCTAssertTrue(text.contains("We   opened\tthe\nwindow.")); XCTAssertTrue(text.contains("Cell text."))
        XCTAssertFalse(text.contains("NOT_IMPORTED"))
    }

    func testODTRejectsEncryptionWrongMimetypeAndSpaceExpansion() throws {
        let encrypted = Data("<manifest:manifest xmlns:manifest=\"urn:oasis:names:tc:opendocument:xmlns:manifest:1.0\"><manifest:encryption-data/></manifest:manifest>".utf8)
        XCTAssertThrowsError(try parse(odt("<text:p>Original.</text:p>", extra: [("META-INF/manifest.xml", encrypted)]), format: "odt"))
        XCTAssertThrowsError(try parse(Data.storedBookZIP([("mimetype", Data("application/zip".utf8)), ("content.xml", Data("<root/>".utf8))]), format: "odt"))
        XCTAssertThrowsError(try parse(odt("<text:p>A<text:s text:c=\"1025\"/>B</text:p>"), format: "odt"))
    }

    func testXMLRejectsEntitiesAndDoctypesAcrossUnicodeEncodings() throws {
        let source = "<?xml version=\"1.0\"?><!DOCTYPE FictionBook [<!ENTITY external SYSTEM \"https://example.invalid/no-fetch\">]><FictionBook><body><p>&external;</p></body></FictionBook>"
        for encoding in [String.Encoding.utf8, .utf16LittleEndian, .utf16BigEndian, .utf32LittleEndian, .utf32BigEndian] {
            let data = try XCTUnwrap(source.data(using: encoding))
            XCTAssertThrowsError(try parse(data, format: "fb2")) { error in
                guard let readerError = error as? ReaderError, case .unsupported(let message) = readerError else { return XCTFail("Expected forbidden declaration") }
                XCTAssertEqual(message, "文档 XML 不允许文档类型或实体声明。")
            }
        }
        let dtdOnly = Data("<!DOCTYPE FictionBook SYSTEM \"https://example.invalid/no-fetch\"><FictionBook><body><p>Original.</p></body></FictionBook>".utf8)
        XCTAssertThrowsError(try parse(dtdOnly, format: "fb2"))
        let badMetadata = "<!DOCTYPE core [<!ENTITY x 'bad'>]><core/>"
        XCTAssertThrowsError(try parse(docx("<w:p><w:r><w:t>Original.</w:t></w:r></w:p>", extra: [("docProps/core.xml", Data(badMetadata.utf8))]), format: "docx"))
    }

    func testXMLSizeDepthAndChapterLimitsAreEnforced() throws {
        XCTAssertThrowsError(try parse(Data(repeating: 32, count: 8 * 1024 * 1024 + 1), format: "fb2"))
        let nested = String(repeating: "<emphasis>", count: 100) + "Original." + String(repeating: "</emphasis>", count: 100)
        XCTAssertThrowsError(try parse(fb2("<p>\(nested)</p>"), format: "fb2"))
        let sections = (0..<2001).map { "<section><title><p>Section \($0)</p></title><p>Original.</p></section>" }.joined()
        XCTAssertThrowsError(try parse(fb2(sections), format: "fb2"))
    }

    func testLongUnicodeParagraphUsesBoundedBuilderBlocks() throws {
        let original = String(repeating: "The river carried a small light. 中文与😀。", count: 1000)
        let (document, text) = try parse(fb2("<p>\(original)</p>"), format: "fb2")
        XCTAssertEqual(text, original); XCTAssertGreaterThan(document.blocks.count, 10)
        XCTAssertTrue(document.blocks.allSatisfy { $0.utf16Count <= BookBuilder.maximumBlockUTF16 })
        XCTAssertFalse(text.contains("\u{FFFD}")); XCTAssertTrue(document.toc.isEmpty)
    }

    func testNoHeadingFallbackEmptyMalformedAndUnsupportedInputs() throws {
        let (document, text) = try parse(docx("<w:p><w:r><w:t>Only original body text.</w:t></w:r></w:p>"), format: "docx")
        XCTAssertEqual(document.title, "Original fallback"); XCTAssertNil(document.author)
        XCTAssertTrue(document.toc.isEmpty); XCTAssertFalse(document.heuristicTOC)
        XCTAssertEqual(text, "Only original body text.")
        for input in [Data(), Data("<FictionBook><body>".utf8), Data("<Other><body><p>Wrong root.</p></body></Other>".utf8), fb2("")] {
            XCTAssertThrowsError(try parse(input, format: "fb2"))
        }
        XCTAssertThrowsError(try parse(fb2("<p>Original.</p>"), format: "pdf"))
        XCTAssertEqual(StructuredBookParser.supportedFormats, Set(["fb2", "fbz", "docx", "odt"]))
    }
}

// Minimal ZIP writer shared by the original EPUB and document regressions.
extension Data {
    static func storedBookZIP(_ entries: [(String, Data)], badCRC: Bool = false) -> Data {
        var data = Data(), directory = Data()
        for (index, pair) in entries.enumerated() {
            let (name, bytes) = pair, filename = Data(name.utf8), offset = UInt32(data.count)
            let checksum = bytes.withUnsafeBytes { crc32(0, $0.bindMemory(to: Bytef.self).baseAddress, uInt(bytes.count)) }
            let crc = UInt32(checksum) ^ (badCRC && index == 0 ? 1 : 0)
            data.appendStructuredLE(UInt32(0x04034B50)); data.appendStructuredLE(UInt16(20))
            for value in [UInt16(0), 0, 0, 0] { data.appendStructuredLE(value) }
            data.appendStructuredLE(crc); data.appendStructuredLE(UInt32(bytes.count)); data.appendStructuredLE(UInt32(bytes.count))
            data.appendStructuredLE(UInt16(filename.count)); data.appendStructuredLE(UInt16(0)); data.append(filename); data.append(bytes)
            directory.appendStructuredLE(UInt32(0x02014B50)); directory.appendStructuredLE(UInt16(20)); directory.appendStructuredLE(UInt16(20))
            for value in [UInt16(0), 0, 0, 0] { directory.appendStructuredLE(value) }
            directory.appendStructuredLE(crc); directory.appendStructuredLE(UInt32(bytes.count)); directory.appendStructuredLE(UInt32(bytes.count))
            directory.appendStructuredLE(UInt16(filename.count))
            for value in [UInt16(0), 0, 0, 0] { directory.appendStructuredLE(value) }
            directory.appendStructuredLE(UInt32(0)); directory.appendStructuredLE(offset); directory.append(filename)
        }
        let start = UInt32(data.count), count = UInt16(entries.count)
        data.append(directory); data.appendStructuredLE(UInt32(0x06054B50))
        data.appendStructuredLE(UInt16(0)); data.appendStructuredLE(UInt16(0)); data.appendStructuredLE(count); data.appendStructuredLE(count)
        data.appendStructuredLE(UInt32(directory.count)); data.appendStructuredLE(start); data.appendStructuredLE(UInt16(0))
        return data
    }
}

private extension Data {
    mutating func appendStructuredLE<T: FixedWidthInteger>(_ value: T) {
        var little = value.littleEndian
        Swift.withUnsafeBytes(of: &little) { append(contentsOf: $0) }
    }
}
