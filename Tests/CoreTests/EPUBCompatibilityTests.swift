import XCTest
@testable import EBook

final class EPUBCompatibilityTests: XCTestCase {
    private var temporary: URL!
    override func setUpWithError() throws {
        temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: temporary) }
    private func fixture(_ name: String) throws -> URL {
        try XCTUnwrap(Bundle(for: Self.self).resourceURL).appendingPathComponent("Fixtures/\(name)")
    }
    private func imported(_ name: String) throws -> (BookDocument, String) {
        let storage = try BookStorage(root: temporary.appendingPathComponent(name))
        let record = try BookImporter.importFile(fixture(name), storage: storage)
        let document = try storage.document(for: record.id)
        return (document, try document.blocks.map { try storage.text(for: $0, book: record.id) }.joined())
    }

    // Repackage the repository's tiny original EPUB3 with one changed XHTML
    // resource. Its existing TOC points at #start, #dialogue and chapter two.
    private func makeBook(body: String, firstChapterCopies: Int = 1) throws -> URL {
        let archive = try ZIPArchive(data: Data(contentsOf: fixture("synthetic.epub")))
        var entries: [(String, Data)] = []
        for entry in archive.entries.values.sorted(by: { $0.localOffset < $1.localOffset }) {
            var bytes = try archive.read(entry.name)
            if entry.name == "OPS/Text/one.xhtml" {
                bytes = Data("<html><body>\(body)</body></html>".utf8)
            } else if entry.name == "OPS/book.opf" {
                let item = #"<itemref idref="c1"/>"#
                let opf = String(decoding: bytes, as: UTF8.self)
                XCTAssertTrue(opf.contains(item))
                bytes = Data(opf.replacingOccurrences(of: item, with: String(repeating: item, count: firstChapterCopies)).utf8)
            }
            entries.append((entry.name, bytes))
        }
        let url = temporary.appendingPathComponent("Original.epub")
        try Data.storedBookZIP(entries).write(to: url)
        return url
    }

    func testInlineIDsKeepWholeSentencesAndOnlyRealTOCTargetsStartBlocks() throws {
        let body = """
        <p id="start">窗外<span id="token1">有</span><span id="token2">风</span>。</p>
        <p><a name="dialogue"/><span id="token3">灯火</span>映在水面上。</p>
        """
        let storage = try BookStorage(root: temporary.appendingPathComponent("Library"))
        let record = try BookImporter.importFile(makeBook(body: body, firstChapterCopies: 2), storage: storage)
        let document = try storage.document(for: record.id)
        XCTAssertEqual(document.chapters.count, 3)
        XCTAssertEqual(document.toc.map(\.block), [0, 1, 3])
        let text = try document.blocks.map { try storage.text(for: $0, book: record.id) }
        XCTAssertEqual(Array(text.prefix(3)), ["窗外有风。", "灯火映在水面上。", "窗外有风。\n\n灯火映在水面上。"])
    }

    func testRepeatedImagesShareStorageWithoutLosingOrderOrAccessibilityLabels() throws {
        let body = """
        <p id="start">晨光。</p><img src="../Images/dot.png" alt="清晨的灯"/>
        <p id="dialogue">入夜。</p><img src="../Images/./%64ot.png" alt="傍晚的灯"/>
        """
        let storage = try BookStorage(root: temporary.appendingPathComponent("Library"))
        let record = try BookImporter.importFile(makeBook(body: body), storage: storage)
        let document = try storage.document(for: record.id)
        let images = document.blocks.filter { $0.imagePath != nil }
        XCTAssertEqual(images.map(\.id), [1, 3])
        XCTAssertEqual(images.compactMap(\.imageDescription), ["清晨的灯", "傍晚的灯"])
        XCTAssertEqual(Set(images.compactMap(\.imagePath)).count, 1)
        let directory = storage.directory(for: record.id).appendingPathComponent("Images")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path).count, 1)
    }

    func testRepeatedSpineCannotMultiplyTheArchiveBudgetOrLeaveAPartialImport() throws {
        // 1,999 references fit the item count limit but exceed 96 MiB of
        // logical XHTML. No large file or full expansion is needed.
        let url = try makeBook(body: "<p>晨光。</p>" + String(repeating: " ", count: 52 * 1024),
                               firstChapterCopies: 1_999)
        let storage = try BookStorage(root: temporary.appendingPathComponent("Library"))
        XCTAssertThrowsError(try BookImporter.importFile(url, storage: storage)) { error in
            guard let reader = error as? ReaderError, case .tooLarge = reader else {
                return XCTFail("Expected the uncompressed resource limit")
            }
        }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: storage.root.path), ["Books"])
        let books = storage.root.appendingPathComponent("Books")
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: books.path).isEmpty)
    }

    func testBareHTMLVoidElementsPreserveEveryChapterTextImageAndTOC() throws {
        let (document, text) = try imported("compat_void.epub")
        XCTAssertEqual(document.title, "合成的清晨"); XCTAssertEqual(document.author, "测试作者")
        XCTAssertEqual(document.chapters.count, 2)
        XCTAssertEqual(document.toc.map(\.title), ["晨光", "回声"])
        XCTAssertGreaterThan(document.toc[1].block, document.toc[0].block)
        for phrase in ["换行前", "换行后。", "原有闭合换行。", "她说：这段内容是我们自己写的。😀", "最后一段仍然保留。", "风从窗边经过。测试结束。"] {
            XCTAssertTrue(text.contains(phrase), "Missing original fixture phrase: \(phrase)")
        }
        XCTAssertEqual(document.blocks.filter { $0.imagePath != nil }.count, 1)
        XCTAssertTrue(document.blocks.allSatisfy { $0.utf16Count <= 1600 })
    }
    func testUTF16BothByteOrdersWithAndWithoutBOMRetainChineseAndEmoji() throws {
        for variant in ["le", "be", "le_nobom", "be_nobom"] {
            let (_, text) = try imported("compat_void_\(variant).epub")
            XCTAssertTrue(text.contains("换行前")); XCTAssertTrue(text.contains("换行后。"))
            XCTAssertTrue(text.contains("她说：这段内容是我们自己写的。😀"))
            XCTAssertFalse(text.contains("\u{FFFD}"))
        }
    }
    func testCommentsCDATAQuotedAttributesAndPairedTagsAreNotRewritten() throws {
        let (_, text) = try imported("compat_literals.epub")
        for phrase in ["字面 <br> 不应被改写。", "引号属性后的正文。", "成对内容保留。", "未闭合换行之后的原创句子。"] {
            XCTAssertTrue(text.contains(phrase))
        }
        XCTAssertFalse(text.contains("字面 <br/>")); XCTAssertFalse(text.contains("is a comment"))
    }
    func testMalformedNestingAndTruncationStillFailWithoutPartialBooks() throws {
        let storage = try BookStorage(root: temporary.appendingPathComponent("Library"))
        for name in ["compat_bad_nesting.epub", "compat_bad_attribute.epub", "compat_truncated.epub"] {
            XCTAssertThrowsError(try BookImporter.importFile(fixture(name), storage: storage))
        }
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: storage.root.appendingPathComponent("Books").path).isEmpty)
    }
    func testEntityDeclarationsAndLimitsRemainForbiddenAfterCompatibilityRepair() throws {
        let storage = try BookStorage(root: temporary.appendingPathComponent("Library"))
        for variant in ["file", "remote", "internal", "le", "be"] {
            XCTAssertThrowsError(try BookImporter.importFile(fixture("compat_entity_\(variant).epub"), storage: storage)) { error in
                guard let readerError = error as? ReaderError, case .unsupported = readerError else {
                    return XCTFail("Entity refusal must not be a recoverable XML error")
                }
            }
        }
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: storage.root.appendingPathComponent("Books").path).isEmpty)
        XCTAssertNil(XHTMLVoidRepair.repair(Data(repeating: 32, count: 8 * 1024 * 1024 + 1)))
        let tooDeep = "<html>" + String(repeating: "<div>", count: 129) + "<br>" + String(repeating: "</div>", count: 129) + "</html>"
        XCTAssertNil(XHTMLVoidRepair.repair(Data(tooDeep.utf8)))
        let tooMany = "<html>" + String(repeating: "<br>", count: 100_001) + "</html>"
        XCTAssertNil(XHTMLVoidRepair.repair(Data(tooMany.utf8)))
    }
}
