import Foundation
import CryptoKit
import UIKit

enum BookFileFormat: String, CaseIterable {
    case txt, epub, pdf, kindle, fb2, fbz, docx, odt, rtf, html, markdown, cbz

    var fileExtensions: [String] {
        switch self {
        case .kindle: return ["mobi", "azw", "azw3"]
        case .html: return ["html", "htm", "xhtml"]
        case .markdown: return ["md", "markdown"]
        default: return [rawValue]
        }
    }

    var maximumBytes: Int {
        switch self {
        case .txt, .markdown: return TextDecoder.maximumBytes
        case .pdf: return 128 * 1024 * 1024
        case .rtf, .html: return 8 * 1024 * 1024
        default: return 64 * 1024 * 1024
        }
    }
}

public struct BookStorage: Sendable {
    public let root: URL
    public init(root: URL) throws {
        self.root = root
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Books"), withIntermediateDirectories: true)
    }
    public func directory(for id: UUID) -> URL { root.appendingPathComponent("Books/\(id.uuidString)", isDirectory: true) }
    public func loadLibrary() throws -> LibraryState {
        let url = root.appendingPathComponent("library.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return LibraryState() }
        var state = try JSONDecoder().decode(LibraryState.self, from: Data(contentsOf: url))
        state.preferences.validate()
        for index in state.books.indices {
            state.books[index].readingProgress = min(1, max(0, state.books[index].readingProgress))
        }
        return state
    }
    public func saveLibrary(_ state: LibraryState) throws {
        try JSONEncoder().encode(state).write(to: root.appendingPathComponent("library.json"), options: .atomic)
    }
    public func document(for id: UUID) throws -> BookDocument {
        let url = directory(for: id).appendingPathComponent("index.json")
        let document = try JSONDecoder().decode(BookDocument.self, from: Data(contentsOf: url))
        // Both TextKit and the speech player index directly into this structure.
        // Reject inconsistent local metadata before either can use an invalid range.
        let invalid = ReaderError.invalid("正文索引损坏。")
        var bytes: UInt64 = 0, units = 0
        for (index, block) in document.blocks.enumerated() {
            guard block.id == index, block.textStart == units, block.byteOffset == bytes,
                  (1...BookBuilder.maximumBlockUTF16).contains(block.utf16Count),
                  (0...BookBuilder.maximumBlockUTF16 * 4).contains(block.byteCount),
                  block.chapter >= 0, block.chapter < max(1, document.chapters.count) else { throw invalid }
            if let path = block.imagePath {
                let parts = path.split(separator: "/", omittingEmptySubsequences: false)
                guard block.byteCount == 0, block.utf16Count == 1,
                      parts.count == 2, parts[0] == "Images", !parts[1].isEmpty,
                      parts[1] != ".", parts[1] != ".." else { throw invalid }
            } else if block.byteCount == 0 { throw invalid }
            bytes += UInt64(block.byteCount)
            units += block.utf16Count
        }
        guard units > 0, document.totalUTF16 == units,
              document.chapters.allSatisfy({ document.blocks.indices.contains($0.firstBlock) }),
              document.toc.allSatisfy({ document.blocks.indices.contains($0.block) }) else { throw invalid }
        return document
    }
    public func text(for block: BookBlock, book id: UUID) throws -> String {
        guard block.byteCount >= 0, block.byteCount <= BookBuilder.maximumBlockUTF16 * 4 else {
            throw ReaderError.invalid("正文索引损坏。")
        }
        let handle = try FileHandle(forReadingFrom: directory(for: id).appendingPathComponent("content.utf8"))
        defer { try? handle.close() }
        try handle.seek(toOffset: block.byteOffset)
        let data = try handle.read(upToCount: block.byteCount) ?? Data()
        guard data.count == block.byteCount, let text = String(data: data, encoding: .utf8),
              block.imagePath != nil || text.utf16.count == block.utf16Count else {
            throw ReaderError.invalid("正文文件损坏，请重新导入。")
        }
        return text
    }
    public func remove(_ id: UUID, from state: LibraryState) throws -> LibraryState {
        var next = state
        next.books.removeAll { $0.id == id }
        // Persist first. A failed write leaves the original book recoverable.
        try saveLibrary(next)
        do {
            if FileManager.default.fileExists(atPath: directory(for: id).path) {
                try FileManager.default.removeItem(at: directory(for: id))
            }
        }
        catch {
            try saveLibrary(state)
            throw error
        }
        return next
    }
}

final class BookBuilder {
    static let maximumBlockUTF16 = 1600
    private let handle: FileHandle
    let directory: URL
    var blocks: [BookBlock] = []
    var chapters: [BookChapter] = []
    private var pending = ""
    private var byteOffset: UInt64 = 0
    private var textStart = 0
    private var chapterIndex = 0
    private var storedImages: [String: String] = [:]

    init(directory: URL) throws {
        self.directory = directory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("content.utf8")
        guard FileManager.default.createFile(atPath: url.path, contents: nil) else { throw ReaderError.invalid("无法创建正文文件。") }
        handle = try FileHandle(forWritingTo: url)
    }
    deinit { try? handle.close() }

    func beginChapter(_ title: String) throws {
        try flush()
        chapterIndex = chapters.count
        chapters.append(BookChapter(id: chapterIndex, title: title, firstBlock: blocks.count))
    }
    func append(_ text: String) throws {
        guard !text.isEmpty else { return }
        if !pending.isEmpty {
            if pending.utf16.count + 2 > Self.maximumBlockUTF16 { try flush() }
            else { pending += "\n\n" }
        }
        for part in TextChunker.chunks(text, maximumUTF16: Self.maximumBlockUTF16) {
            if pending.utf16.count + part.text.utf16.count > Self.maximumBlockUTF16 { try flush() }
            pending += part.text
        }
    }
    func flush() throws {
        guard !pending.isEmpty else { return }
        let data = Data(pending.utf8)
        try handle.write(contentsOf: data)
        blocks.append(BookBlock(id: blocks.count, byteOffset: byteOffset, byteCount: data.count,
                                utf16Count: pending.utf16.count, textStart: textStart, chapter: chapterIndex))
        byteOffset += UInt64(data.count); textStart += pending.utf16.count
        pending = ""
    }
    func appendImage(extension suffix: String, description: String, resource: String? = nil,
                     load: () throws -> Data) throws {
        try flush()
        // Repeated EPUB decorations keep their individual reading positions and
        // alt text. Store only one CRC-checked file per resolved archive path.
        let path: String
        if let resource, let existing = storedImages[resource] {
            path = existing
        } else {
            path = "Images/\(blocks.count).\(suffix)"
            try FileManager.default.createDirectory(at: directory.appendingPathComponent("Images"), withIntermediateDirectories: true)
            try load().write(to: directory.appendingPathComponent(path))
            if let resource { storedImages[resource] = path }
        }
        blocks.append(BookBlock(id: blocks.count, byteOffset: byteOffset, byteCount: 0,
                                utf16Count: 1, textStart: textStart, chapter: chapterIndex,
                                imagePath: path, imageDescription: description))
        textStart += 1
    }
    func finish(title: String, author: String?, encoding: TextEncoding?, toc: [TOCEntry], heuristic: Bool) throws -> BookDocument {
        try flush()
        try handle.synchronize()
        guard !blocks.isEmpty else { throw ReaderError.invalid("书籍没有可阅读的正文。") }
        let usableChapters = chapters.filter { $0.firstBlock < blocks.count }
        let usableTOC = toc.filter { $0.block >= 0 && $0.block < blocks.count }
        let document = BookDocument(title: title, author: author, encoding: encoding, blocks: blocks,
                                    chapters: usableChapters, toc: usableTOC, totalUTF16: textStart, heuristicTOC: heuristic)
        try JSONEncoder().encode(document).write(to: directory.appendingPathComponent("index.json"), options: .atomic)
        return document
    }
}

public enum BookImporter {
    public static func importFile(_ source: URL, storage: BookStorage, encoding: TextEncoding? = nil) throws -> BookRecord {
        let suffix = source.pathExtension.lowercased()
        guard let format = BookFileFormat.allCases.first(where: { $0.fileExtensions.contains(suffix) }) else {
            throw ReaderError.unsupported("不支持这个文件格式。")
        }
        let values = try source.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        let limit = format.maximumBytes
        guard values.isRegularFile == true, let size = values.fileSize, size > 0 else { throw ReaderError.invalid("请选择非空的普通文件。") }
        guard size <= limit else {
            throw ReaderError.tooLarge(ReaderLocalization.format("文件过大。%@ 上限为 %d MiB。", suffix.uppercased(), limit / (1024 * 1024)))
        }
        let id = UUID(), fm = FileManager.default
        let staging = storage.root.appendingPathComponent(".import-\(id.uuidString)", isDirectory: true)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        do {
            let copy = staging.appendingPathComponent("source.\(suffix)")
            let fingerprint = try boundedCopy(from: source, to: copy, limit: limit)
            let copiedSize = try copy.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard copiedSize > 0, copiedSize <= limit else { throw ReaderError.tooLarge("复制后的文件大小超出限制。") }
            let builder = try BookBuilder(directory: staging)
            let title = source.deletingPathExtension().lastPathComponent
            let document: BookDocument
            if format == .pdf {
                document = try PDFBookParser.parse(copy, builder: builder, fallbackTitle: title)
            } else {
                let data = try Data(contentsOf: copy, options: .mappedIfSafe)
                switch format {
                case .txt, .markdown:
                    let decoded = try TextDecoder.decode(data, hint: encoding)
                    document = try indexText(decoded.text, builder: builder, title: title,
                                             encoding: decoded.encoding, markdown: format == .markdown)
                case .rtf:
                    guard data.starts(with: Data("{\\rtf".utf8)),
                          let text = try? NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil).string else {
                        throw ReaderError.invalid("文件不是有效的 RTF 文档。")
                    }
                    guard text.utf16.count <= 8 * 1024 * 1024 else {
                        throw ReaderError.tooLarge("文档正文或章节超过解析上限。")
                    }
                    document = try indexText(text.replacingOccurrences(of: "\u{FFFC}", with: ""), builder: builder, title: title)
                case .epub:
                    document = try EPUBParser.parse(data, builder: builder, fallbackTitle: title)
                case .kindle:
                    document = try KindleBookParser.parse(data, builder: builder, fallbackTitle: title)
                case .html:
                    document = try EPUBParser.parseStandaloneHTML(data, builder: builder, fallbackTitle: title)
                case .fb2, .fbz, .docx, .odt:
                    document = try StructuredBookParser.parse(data, format: format.rawValue, builder: builder, fallbackTitle: title)
                case .cbz:
                    document = try ComicBookParser.parse(data, builder: builder, fallbackTitle: title)
                case .pdf:
                    preconditionFailure("PDF is parsed directly from the local file URL")
                }
            }
            try fm.moveItem(at: staging, to: storage.directory(for: id))
            return BookRecord(id: id, title: document.title, author: document.author, format: suffix.uppercased(), fingerprint: fingerprint)
        } catch {
            try? fm.removeItem(at: staging)
            throw error
        }
    }

    private static func indexText(_ text: String, builder: BookBuilder, title: String,
                                  encoding: TextEncoding? = nil, markdown: Bool = false) throws -> BookDocument {
        let headings = TXTHeadings.detect(in: text)
        var line = 0
        var failure: Error?
        var hasHeadings = !headings.isEmpty
        if !markdown, headings[0] == nil {
            try builder.beginChapter(ReaderLocalization.text(headings.isEmpty ? "正文" : "开篇"))
        }
        text.enumerateLines { value, stop in
            do {
                var paragraph = value.trimmingCharacters(in: .whitespaces)
                let markdownHeading: String?
                if markdown, paragraph.hasPrefix("#"),
                   let prefix = paragraph.range(of: #"^#{1,6}[ \t]+"#, options: .regularExpression) {
                    paragraph.removeSubrange(prefix)
                    markdownHeading = paragraph.isEmpty ? nil : paragraph
                } else { markdownHeading = nil }
                if let heading = markdownHeading ?? headings[line], !heading.isEmpty {
                    hasHeadings = true
                    try builder.beginChapter(heading)
                }
                if !paragraph.isEmpty {
                    if builder.chapters.isEmpty { try builder.beginChapter(ReaderLocalization.text("正文")) }
                    try builder.append(paragraph)
                }
                line += 1
            } catch { failure = error; stop = true }
        }
        if let failure { throw failure }
        try builder.flush()
        let toc = hasHeadings ? builder.chapters.enumerated().map {
            TOCEntry(id: $0.offset, title: $0.element.title, block: $0.element.firstBlock)
        } : []
        return try builder.finish(title: title, author: nil, encoding: encoding, toc: toc, heuristic: hasHeadings)
    }

    private static func boundedCopy(from source: URL, to destination: URL, limit: Int) throws -> String {
        guard FileManager.default.createFile(atPath: destination.path, contents: nil) else { throw ReaderError.invalid("无法保存书籍文件。") }
        let input = try FileHandle(forReadingFrom: source)
        defer { try? input.close() }
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }
        var total = 0, fingerprint = SHA256()
        while let data = try input.read(upToCount: 256 * 1024), !data.isEmpty {
            total += data.count
            guard total <= limit else { throw ReaderError.tooLarge("导入中文件大小超出限制。") }
            try output.write(contentsOf: data)
            fingerprint.update(data: data)
        }
        try output.synchronize()
        return fingerprint.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
