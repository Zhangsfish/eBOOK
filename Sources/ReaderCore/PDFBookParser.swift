import Foundation
import PDFKit

/// Imports a PDF's existing text layer into the same bounded, reflowable book
/// storage as TXT/EPUB. PDF layout, images and OCR are deliberately not inferred.
enum PDFBookParser {
    private static let maximumPages = 20_000
    private static let maximumPageUTF16 = 1024 * 1024
    private static let maximumBookUTF16 = 32 * 1024 * 1024
    private static let maximumOutlineItems = 4096
    private static let maximumOutlineDepth = 32

    private struct Navigation {
        let title: String
        let page: Int
        let depth: Int
    }

    static func parse(_ url: URL, builder: BookBuilder, fallbackTitle: String) throws -> BookDocument {
        guard let pdf = PDFDocument(url: url) else {
            throw ReaderError.invalid("无法读取 PDF，请检查文件是否完整。")
        }
        guard !pdf.isLocked else {
            throw ReaderError.unsupported("PDF 已锁定，请导入无需密码的版本。")
        }
        // PDFKit reports permissions separately from the document's lock state.
        // Do not extract restricted content or attempt to unlock a document.
        guard pdf.allowsCopying else {
            throw ReaderError.unsupported("这份 PDF 不允许提取文字。")
        }
        guard pdf.pageCount > 0 else {
            throw ReaderError.invalid("PDF 没有可阅读的页面。")
        }
        guard pdf.pageCount <= maximumPages else {
            throw ReaderError.tooLarge("PDF 页数过多，请分卷后导入。")
        }

        let navigation = try readOutline(pdf)
        let chapterTitles = navigation.reduce(into: [Int: String]()) { titles, item in
            if titles[item.page] == nil { titles[item.page] = item.title }
        }
        var pageBlocks = [Int](repeating: 0, count: pdf.pageCount)
        var pageTOC: [TOCEntry] = []
        var pendingChapter: String?
        var textCount = 0

        for pageIndex in 0..<pdf.pageCount {
            // Keep at most the current page's extracted string alive; never use
            // PDFDocument.string or collect all page strings before writing.
            try autoreleasepool {
                guard let page = pdf.page(at: pageIndex) else {
                    throw ReaderError.invalid("PDF 页面无法读取，请检查文件是否完整。")
                }
                pageBlocks[pageIndex] = builder.blocks.count
                if let title = chapterTitles[pageIndex] { pendingChapter = title }
                let raw = page.string ?? ""
                let count = raw.utf16.count
                guard count <= maximumPageUTF16, count <= maximumBookUTF16 - textCount else {
                    throw ReaderError.tooLarge("PDF 文字过多，请分卷后导入。")
                }
                textCount += count
                let text = raw.replacingOccurrences(of: "\r\n", with: "\n")
                    .replacingOccurrences(of: "\r", with: "\n")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }

                let pageTitle = ReaderLocalization.format("第 %d 页", pageIndex + 1)
                if navigation.isEmpty {
                    try builder.beginChapter(pageTitle)
                } else if let title = pendingChapter {
                    try builder.beginChapter(title)
                    pendingChapter = nil
                } else if builder.chapters.isEmpty {
                    try builder.beginChapter(pageTitle)
                }
                pageTOC.append(TOCEntry(id: pageTOC.count, title: pageTitle, block: builder.blocks.count))
                try builder.append(text)
                // A page boundary must remain a real destination even when two
                // short adjacent pages would fit into a single storage block.
                try builder.flush()
            }
        }

        guard !builder.blocks.isEmpty else {
            throw ReaderError.unsupported("PDF 没有可提取的文字，请使用含文字层的 PDF。")
        }
        // Outlines locate a page, not a trustworthy character offset in PDF's
        // text extraction order. A blank target advances to its next text page;
        // a trailing blank target has no readable destination and is omitted.
        let outlineTOC = navigation.compactMap { item -> TOCEntry? in
            let block = pageBlocks[item.page]
            guard block < builder.blocks.count else { return nil }
            return TOCEntry(id: 0, title: item.title, block: block, depth: min(8, item.depth))
        }.enumerated().map { index, entry in
            TOCEntry(id: index, title: entry.title, block: entry.block, depth: entry.depth)
        }
        return try builder.finish(title: fallbackTitle, author: nil, encoding: nil,
                                  toc: outlineTOC.isEmpty ? pageTOC : outlineTOC, heuristic: false)
    }

    private static func readOutline(_ pdf: PDFDocument) throws -> [Navigation] {
        guard let root = pdf.outlineRoot else { return [] }
        var result: [Navigation] = []
        var visited: Set<ObjectIdentifier> = [ObjectIdentifier(root)]
        var count = 0
        func visit(_ parent: PDFOutline, depth: Int) throws {
            guard parent.numberOfChildren > 0 else { return }
            guard depth < maximumOutlineDepth, parent.numberOfChildren <= maximumOutlineItems - count else {
                throw ReaderError.tooLarge("PDF 目录过于复杂。")
            }
            for index in 0..<parent.numberOfChildren {
                guard let child = parent.child(at: index) else { continue }
                count += 1
                guard count <= maximumOutlineItems, visited.insert(ObjectIdentifier(child)).inserted else {
                    throw ReaderError.tooLarge("PDF 目录过于复杂。")
                }
                let title = (child.label ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                // Only local destinations are used. URI/JavaScript/remote PDF
                // actions are never performed while importing an outline.
                if !title.isEmpty, let page = child.destination?.page, page.document === pdf {
                    let pageIndex = pdf.index(for: page)
                    if (0..<pdf.pageCount).contains(pageIndex) {
                        result.append(Navigation(title: title, page: pageIndex, depth: depth))
                    }
                }
                try visit(child, depth: depth + 1)
            }
        }
        try visit(root, depth: 0)
        return result
    }
}
