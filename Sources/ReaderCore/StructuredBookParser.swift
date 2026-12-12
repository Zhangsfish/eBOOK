import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// Bounded, local text-flow import. Images, page layout, embedded objects,
/// footnotes, headers/footers and remote resources are deliberately not rendered.
enum StructuredBookParser {
    static let supportedFormats: Set<String> = ["fb2", "fbz", "docx", "odt"]
    private static let wordNamespaces: Set<String> = [
        "http://schemas.openxmlformats.org/wordprocessingml/2006/main",
        "http://purl.oclc.org/ooxml/wordprocessingml/main"
    ]
    private static let office = "urn:oasis:names:tc:opendocument:xmlns:office:1.0"
    private static let odtText = "urn:oasis:names:tc:opendocument:xmlns:text:1.0"
    private static let dc = "http://purl.org/dc/elements/1.1/"

    static func parse(_ data: Data, format: String, builder: BookBuilder, fallbackTitle: String) throws -> BookDocument {
        let flow = StructuredFlow(builder: builder)
        switch format.lowercased() {
        case "fb2": return try fb2(data, flow: flow, fallbackTitle: fallbackTitle)
        case "fbz":
            let archive = try container(data)
            let files = archive.entries.keys.filter { !$0.hasSuffix("/") }
            guard files.count == 1, let name = files.first, name.lowercased().hasSuffix(".fb2") else {
                throw ReaderError.unsupported("FBZ 必须只包含一个 FB2 文档。")
            }
            return try fb2(read(archive, name), flow: flow, fallbackTitle: fallbackTitle)
        case "docx": return try docx(data, flow: flow, fallbackTitle: fallbackTitle)
        case "odt": return try odt(data, flow: flow, fallbackTitle: fallbackTitle)
        default: throw ReaderError.unsupported("不支持此文档格式。")
        }
    }

    private static func container(_ data: Data) throws -> ZIPArchive {
        do { return try ZIPArchive(data: data) }
        catch { throw ReaderError.invalid("文档容器无效或不受支持。") }
    }
    private static func read(_ archive: ZIPArchive, _ name: String, maximum: Int = StructuredXML.maximumBytes) throws -> Data {
        do { return try archive.read(name, maximum: maximum) }
        catch { throw ReaderError.invalid("文档容器无效或不受支持。") }
    }
    private static func clean(_ text: String) -> String {
        text.replacingOccurrences(of: #"[\t\r\n ]+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private static func metadata(_ text: String?) throws -> String? {
        guard let text else { return nil }
        let value = clean(text)
        guard value.utf16.count <= 512 else { throw ReaderError.tooLarge("文档正文或章节超过解析上限。") }
        return value.isEmpty ? nil : value
    }

    private static func fb2(_ data: Data, flow: StructuredFlow, fallbackTitle: String) throws -> BookDocument {
        let root = try StructuredXML.parse(data)
        let ns = root.namespace
        guard root.name == "FictionBook", ["", "http://www.gribuser.ru/xml/fictionbook/2.0"].contains(ns),
              let body = root.children.first(where: {
                  $0.name == "body" && $0.namespace == ns && !["notes", "comments"].contains(($0.attribute("name") ?? "").lowercased())
              }) else { throw ReaderError.invalid("文件不是有效的 FB2 文档。") }
        let info = root.child("description", namespace: ns)?.child("title-info", namespace: ns)
        let title = try metadata(info?.child("book-title", namespace: ns)?.plainText)
        let authors = info?.children.filter { $0.name == "author" && $0.namespace == ns }.map { node -> String in
            let full = ["first-name", "middle-name", "last-name"].compactMap { node.child($0, namespace: ns) }
                .map { clean($0.plainText) }.filter { !$0.isEmpty }.joined(separator: " ")
            return full.isEmpty ? clean(node.child("nickname", namespace: ns)?.plainText ?? "") : full
        }.filter { !$0.isEmpty }.joined(separator: ", ")
        func visit(_ node: StructuredNode, depth: Int) throws {
            guard node.namespace == ns else { return }
            if ["binary", "image", "annotation"].contains(node.name) { return }
            if node.name == "title" {
                try flow.heading(clean(node.plainText), depth: max(0, depth - 1)); return
            }
            if ["p", "v", "subtitle", "text-author", "date"].contains(node.name) {
                try flow.paragraph(clean(node.plainText)); return
            }
            if node.name == "empty-line" { return }
            for child in node.children { try visit(child, depth: depth + (node.name == "section" ? 1 : 0)) }
        }
        try visit(body, depth: 0)
        return try flow.finish(title: title ?? fallbackTitle, author: metadata(authors))
    }

    private struct WordStyle { let level: Int?; let parent: String? }
    private static func docx(_ data: Data, flow: StructuredFlow, fallbackTitle: String) throws -> BookDocument {
        let archive = try container(data)
        let types = try StructuredXML.parse(read(archive, "[Content_Types].xml"))
        guard types.name == "Types", types.children.contains(where: {
            $0.name == "Override" && $0.attribute("PartName") == "/word/document.xml"
                && $0.attribute("ContentType") == "application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"
        }), archive.entries["word/vbaProject.bin"] == nil else { throw ReaderError.invalid("文件不是有效的 DOCX 文档。") }
        let root = try StructuredXML.parse(read(archive, "word/document.xml"))
        guard root.name == "document", wordNamespaces.contains(root.namespace),
              let body = root.child("body", namespace: root.namespace) else { throw ReaderError.invalid("文件不是有效的 DOCX 文档。") }
        let ns = root.namespace
        func outline(_ properties: StructuredNode?) -> Int? {
            guard let raw = properties?.child("outlineLvl", namespace: ns)?.attribute("val"), let level = Int(raw), (0...8).contains(level) else { return nil }
            return level
        }
        func namedLevel(_ value: String) -> Int? {
            let compact = value.lowercased().replacingOccurrences(of: " ", with: "")
            guard compact.hasPrefix("heading"), let number = Int(compact.dropFirst(7)), (1...9).contains(number) else { return nil }
            return number - 1
        }
        var styles: [String: WordStyle] = [:]
        if archive.entries["word/styles.xml"] != nil {
            let document = try StructuredXML.parse(read(archive, "word/styles.xml"))
            guard document.name == "styles", document.namespace == ns else { throw ReaderError.invalid("文件不是有效的 DOCX 文档。") }
            for style in document.children where style.name == "style" && style.namespace == ns && style.attribute("type") == "paragraph" {
                guard styles.count < 2000, let id = style.attribute("styleId"), styles[id] == nil else {
                    throw ReaderError.tooLarge("文档结构过于复杂。")
                }
                let properties = style.child("pPr", namespace: ns)
                let explicitOutline = properties?.child("outlineLvl", namespace: ns)?.attribute("val")
                styles[id] = WordStyle(level: explicitOutline == nil
                    ? namedLevel(style.child("name", namespace: ns)?.attribute("val") ?? id) : outline(properties),
                    parent: explicitOutline == nil ? style.child("basedOn", namespace: ns)?.attribute("val") : nil)
            }
        }
        func headingLevel(_ paragraph: StructuredNode) -> Int? {
            let properties = paragraph.child("pPr", namespace: ns)
            if properties?.child("outlineLvl", namespace: ns) != nil { return outline(properties) }
            guard let id = properties?.child("pStyle", namespace: ns)?.attribute("val") else { return nil }
            var current: String? = id, seen: Set<String> = []
            for _ in 0..<16 {
                guard let key = current, seen.insert(key).inserted else { break }
                if let style = styles[key] {
                    if let level = style.level { return level }
                    current = style.parent
                } else { return namedLevel(key) }
            }
            return nil
        }
        func paragraphText(_ node: StructuredNode) -> String {
            guard node.namespace == ns else { return "" }
            if ["pPr", "rPr", "del", "instrText", "drawing", "pict", "object", "txbxContent"].contains(node.name) { return "" }
            if node.name == "t" { return node.plainText }
            if node.name == "tab" { return "\t" }
            if ["br", "cr"].contains(node.name) { return "\n" }
            return node.children.map { paragraphText($0) }.joined()
        }
        func visit(_ node: StructuredNode) throws {
            guard node.namespace == ns else { return }
            if ["del", "drawing", "pict", "object", "txbxContent", "sectPr"].contains(node.name) { return }
            if node.name == "p" {
                let value = paragraphText(node).trimmingCharacters(in: .whitespacesAndNewlines)
                if let level = headingLevel(node) { try flow.heading(value, depth: level) }
                else { try flow.paragraph(value) }
                return
            }
            for child in node.children { try visit(child) }
        }
        try visit(body)
        var title: String?, author: String?
        if archive.entries["docProps/core.xml"] != nil {
            let core = try StructuredXML.parse(read(archive, "docProps/core.xml"))
            title = try metadata(core.child("title", namespace: dc)?.plainText)
            author = try metadata(core.child("creator", namespace: dc)?.plainText)
        }
        return try flow.finish(title: title ?? fallbackTitle, author: author)
    }

    private static func odt(_ data: Data, flow: StructuredFlow, fallbackTitle: String) throws -> BookDocument {
        let archive = try container(data)
        guard try read(archive, "mimetype", maximum: 100) == Data("application/vnd.oasis.opendocument.text".utf8) else {
            throw ReaderError.invalid("文件不是有效的 ODT 文档。")
        }
        if archive.entries["META-INF/manifest.xml"] != nil {
            let manifest = try StructuredXML.parse(read(archive, "META-INF/manifest.xml"))
            if manifest.containsElement("encryption-data") { throw ReaderError.unsupported("文档容器无效或不受支持。") }
        }
        let root = try StructuredXML.parse(read(archive, "content.xml"))
        guard root.name == "document-content", root.namespace == office,
              let body = root.child("body", namespace: office)?.child("text", namespace: office) else {
            throw ReaderError.invalid("文件不是有效的 ODT 文档。")
        }
        func inline(_ node: StructuredNode) throws -> String {
            if (node.namespace == odtText && ["note", "tracked-changes"].contains(node.name))
                || node.namespace == "urn:oasis:names:tc:opendocument:xmlns:drawing:1.0"
                || (node.namespace == office && node.name == "annotation") { return "" }
            if node.namespace == odtText {
                if node.name == "s" {
                    let raw = node.attribute("c") ?? "1"
                    guard let count = Int(raw), (0...1024).contains(count) else { throw ReaderError.tooLarge("文档正文或章节超过解析上限。") }
                    return String(repeating: " ", count: count)
                }
                if node.name == "tab" { return "\t" }
                if node.name == "line-break" { return "\n" }
            }
            var result = "", size = 0
            for item in node.content {
                let part: String
                switch item { case .text(let value): part = value; case .node(let child): part = try inline(child) }
                size += part.utf16.count
                guard size <= StructuredXML.maximumBytes else { throw ReaderError.tooLarge("文档正文或章节超过解析上限。") }
                result += part
            }
            return result
        }
        func visit(_ node: StructuredNode) throws {
            if (node.namespace == odtText && ["note", "tracked-changes"].contains(node.name))
                || (node.namespace == office && node.name == "annotation")
                || node.namespace == "urn:oasis:names:tc:opendocument:xmlns:drawing:1.0" { return }
            if node.namespace == odtText && ["p", "h"].contains(node.name) {
                let value = try inline(node).trimmingCharacters(in: .whitespacesAndNewlines)
                if node.name == "h" {
                    guard let level = Int(node.attribute("outline-level") ?? "1"), level > 0 else { throw ReaderError.invalid("文件不是有效的 ODT 文档。") }
                    try flow.heading(value, depth: min(8, level - 1))
                } else { try flow.paragraph(value) }
                return
            }
            for child in node.children { try visit(child) }
        }
        try visit(body)
        var title: String?, author: String?
        if archive.entries["meta.xml"] != nil {
            let meta = try StructuredXML.parse(read(archive, "meta.xml"))
            guard meta.name == "document-meta", meta.namespace == office else { throw ReaderError.invalid("文件不是有效的 ODT 文档。") }
            title = try metadata(meta.child("meta", namespace: office)?.child("title", namespace: dc)?.plainText)
            author = try metadata(meta.child("meta", namespace: office)?.child("creator", namespace: dc)?.plainText)
        }
        return try flow.finish(title: title ?? fallbackTitle, author: author)
    }
}

private final class StructuredFlow {
    let builder: BookBuilder
    private var emitted = 0, paragraphs = 0
    private var toc: [TOCEntry] = []
    init(builder: BookBuilder) { self.builder = builder }
    func paragraph(_ value: String) throws {
        guard !value.isEmpty else { return }
        emitted += value.utf16.count + 2; paragraphs += 1
        guard emitted <= 8 * 1024 * 1024, paragraphs <= 100_000 else { throw ReaderError.tooLarge("文档正文或章节超过解析上限。") }
        if builder.chapters.isEmpty { try builder.beginChapter(ReaderLocalization.text("正文")) }
        try builder.append(value)
    }
    func heading(_ value: String, depth: Int) throws {
        guard !value.isEmpty else { return }
        guard value.utf16.count <= 512, builder.chapters.count < 2000 else { throw ReaderError.tooLarge("文档正文或章节超过解析上限。") }
        try builder.beginChapter(value)
        toc.append(TOCEntry(id: toc.count, title: value, block: builder.blocks.count, depth: min(8, max(0, depth))))
        try paragraph(value)
    }
    func finish(title: String, author: String?) throws -> BookDocument {
        try builder.finish(title: title, author: author, encoding: nil, toc: toc, heuristic: false)
    }
}

private enum StructuredContent { case text(String), node(StructuredNode) }
private final class StructuredNode {
    let name: String, namespace: String
    let attributes: [String: String]
    var content: [StructuredContent] = []
    init(name: String, namespace: String, attributes: [String: String]) {
        self.name = name; self.namespace = namespace; self.attributes = attributes
    }
    var children: [StructuredNode] { content.compactMap { if case .node(let node) = $0 { return node }; return nil } }
    var plainText: String { content.map { switch $0 { case .text(let value): return value; case .node(let node): return node.plainText } }.joined() }
    func child(_ name: String, namespace: String) -> StructuredNode? { children.first { $0.name == name && $0.namespace == namespace } }
    func attribute(_ name: String) -> String? { attributes[name] ?? attributes.first { $0.key.split(separator: ":").last.map(String.init) == name }?.value }
    func containsElement(_ name: String) -> Bool { self.name == name || children.contains { $0.containsElement(name) } }
}

private final class StructuredXML: NSObject, XMLParserDelegate {
    static let maximumBytes = 8 * 1024 * 1024
    private var root: StructuredNode?, stack: [StructuredNode] = []
    private var nodes = 0, segments = 0, textSize = 0
    private var failure: Error?
    static func parse(_ data: Data) throws -> StructuredNode {
        guard data.count <= maximumBytes else { throw ReaderError.tooLarge("文档 XML 超过解析上限。") }
        // Removing zero padding catches ASCII declarations in UTF-16/32 too.
        let keywords = [Array("<!DOCTYPE".utf8), Array("<!ENTITY".utf8)]
        var progress = [0, 0]
        for byte in data where byte != 0 {
            let upper = (97...122).contains(byte) ? byte - 32 : byte
            for index in keywords.indices {
                progress[index] = upper == keywords[index][progress[index]] ? progress[index] + 1 : (upper == 60 ? 1 : 0)
                if progress[index] == keywords[index].count { throw ReaderError.unsupported("文档 XML 不允许文档类型或实体声明。") }
            }
        }
        let delegate = StructuredXML(), parser = XMLParser(data: data)
        parser.shouldProcessNamespaces = true
        parser.shouldResolveExternalEntities = false
        parser.externalEntityResolvingPolicy = .never
        parser.delegate = delegate
        guard parser.parse(), delegate.failure == nil, let root = delegate.root else {
            throw delegate.failure ?? ReaderError.invalid("文档 XML 格式损坏。")
        }
        return root
    }
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes: [String: String]) {
        nodes += 1
        guard nodes <= 100_000, stack.count < 96 else { failure = ReaderError.tooLarge("文档结构过于复杂。"); parser.abortParsing(); return }
        let node = StructuredNode(name: elementName, namespace: namespaceURI ?? "", attributes: attributes)
        if let parent = stack.last { parent.content.append(.node(node)) } else { root = node }
        stack.append(node)
    }
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) { _ = stack.popLast() }
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        textSize += string.utf16.count; segments += 1
        guard textSize <= Self.maximumBytes else { failure = ReaderError.tooLarge("文档 XML 超过解析上限。"); parser.abortParsing(); return }
        guard segments <= 100_000 else { failure = ReaderError.tooLarge("文档结构过于复杂。"); parser.abortParsing(); return }
        stack.last?.content.append(.text(string))
    }
    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        guard let text = String(data: CDATABlock, encoding: .utf8) else { failure = ReaderError.invalid("文档 XML 格式损坏。"); parser.abortParsing(); return }
        self.parser(parser, foundCharacters: text)
    }
    func parser(_ parser: XMLParser, foundInternalEntityDeclarationWithName name: String, value: String?) {
        failure = ReaderError.unsupported("文档 XML 不允许文档类型或实体声明。"); parser.abortParsing()
    }
    func parser(_ parser: XMLParser, foundExternalEntityDeclarationWithName name: String, publicID: String?, systemID: String?) {
        failure = ReaderError.unsupported("文档 XML 不允许文档类型或实体声明。"); parser.abortParsing()
    }
    func parser(_ parser: XMLParser, resolveExternalEntityName name: String, systemID: String?) -> Data? { nil }
}
