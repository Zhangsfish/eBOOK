import Foundation

public enum ReaderError: Error, LocalizedError {
    case invalid(String)
    case unsupported(String)
    case tooLarge(String)
    public var errorDescription: String? {
        switch self {
        case .invalid(let message), .unsupported(let message), .tooLarge(let message):
            return ReaderLocalization.text(message)
        }
    }
}

public enum TextEncoding: String, Codable, CaseIterable, Sendable {
    case utf8 = "UTF-8", utf16LE = "UTF-16 LE", utf16BE = "UTF-16 BE"
    case gbk = "GBK", gb18030 = "GB18030"
}

public struct TextPosition: Codable, Equatable, Hashable, Sendable {
    public var block: Int
    public var utf16Offset: Int
    public init(block: Int = 0, utf16Offset: Int = 0) {
        self.block = block; self.utf16Offset = utf16Offset
    }
}

public struct ReadingAnchor: Codable, Equatable, Sendable {
    public var block: Int
    public var fraction: Double
    public var utf16Offset: Int?
    /// End-of-book visibility is separate from the first visible character.
    /// Optional so older saved anchors decode without a migration.
    public var endVisible: Bool?
    public init(block: Int = 0, fraction: Double = 0, utf16Offset: Int? = nil) {
        self.block = block; self.fraction = fraction; self.utf16Offset = utf16Offset
    }
}

public struct BookBlock: Codable, Identifiable, Sendable {
    public var id: Int
    public var byteOffset: UInt64
    public var byteCount: Int
    public var utf16Count: Int
    public var textStart: Int
    public var chapter: Int
    public var imagePath: String?
    public var imageDescription: String?
}

public struct BookChapter: Codable, Identifiable, Sendable {
    public var id: Int
    public var title: String
    public var firstBlock: Int
}

public struct TOCEntry: Codable, Identifiable, Sendable {
    public var id: Int
    public var title: String
    public var block: Int
    public var depth: Int
    public init(id: Int, title: String, block: Int, depth: Int = 0) {
        self.id = id; self.title = title; self.block = block; self.depth = depth
    }
}

public struct BookDocument: Codable, Sendable {
    public var title: String
    public var author: String?
    public var encoding: TextEncoding?
    public var blocks: [BookBlock]
    public var chapters: [BookChapter]
    public var toc: [TOCEntry]
    public var totalUTF16: Int
    public var heuristicTOC: Bool

    /// Skip consecutive illustrations without opening a text file for each one.
    func nextTextBlock(from start: Int) -> Int? {
        guard blocks.indices.contains(start) else { return nil }
        return (start..<blocks.count).first { blocks[$0].imagePath == nil }
    }

    public func clamped(_ position: TextPosition) -> TextPosition {
        guard !blocks.isEmpty else { return TextPosition() }
        let block = min(max(0, position.block), blocks.count - 1)
        return TextPosition(block: block, utf16Offset: min(max(0, position.utf16Offset), blocks[block].utf16Count))
    }

    /// The nearest preceding TOC destination, including the body of a chapter.
    /// EPUB navigation order need not match spine order; prefer the deepest
    /// entry when a section and its parent share the same destination.
    public func tocEntry(atBlock block: Int) -> TOCEntry? {
        guard !blocks.isEmpty else { return nil }
        let position = min(max(0, block), blocks.count - 1)
        return toc.lazy.filter { $0.block >= 0 && $0.block <= position }.max {
            $0.block == $1.block ? $0.depth < $1.depth : $0.block < $1.block
        }
    }

    public func progress(block: Int, fraction: Double = 0) -> Double {
        guard totalUTF16 > 0, !blocks.isEmpty else { return 0 }
        let item = blocks[min(max(0, block), blocks.count - 1)]
        return min(1, max(0, (Double(item.textStart) + Double(item.utf16Count) * min(1, max(0, fraction))) / Double(totalUTF16)))
    }

    public func progress(at anchor: ReadingAnchor) -> Double {
        guard totalUTF16 > 0, blocks.indices.contains(anchor.block) else { return 0 }
        if anchor.endVisible == true { return 1 }
        guard let offset = anchor.utf16Offset else { return progress(block: anchor.block, fraction: anchor.fraction) }
        let block = blocks[anchor.block]
        return Double(block.textStart + min(block.utf16Count, max(0, offset))) / Double(totalUTF16)
    }

    public func restoredAnchor(_ saved: ReadingAnchor) -> ReadingAnchor {
        guard !blocks.isEmpty else { return ReadingAnchor() }
        let block = min(max(0, saved.block), blocks.count - 1)
        let fraction = saved.fraction.isFinite ? min(1, max(0, saved.fraction)) : 0
        // Legacy vertical fractions are physical row positions, not exact text offsets.
        let offset = saved.utf16Offset.map { min(blocks[block].utf16Count, max(0, $0)) }
        var restored = ReadingAnchor(block: block, fraction: fraction, utf16Offset: offset)
        restored.endVisible = saved.endVisible
        return restored
    }

    public func readingAnchor(at position: TextPosition) -> ReadingAnchor {
        guard !blocks.isEmpty else { return ReadingAnchor() }
        let point = clamped(position)
        let length = blocks[point.block].utf16Count
        if point.utf16Offset == length, point.block + 1 < blocks.count {
            return ReadingAnchor(block: point.block + 1, utf16Offset: 0)
        }
        return ReadingAnchor(block: point.block, fraction: Double(point.utf16Offset) / Double(max(1, length)),
                             utf16Offset: point.utf16Offset)
    }

    /// Seek to the requested source character, even in a one-block book.
    /// Layout resolves the exact composed character or line at this offset.
    public func readingAnchor(atProgress progress: Double) -> ReadingAnchor {
        guard !blocks.isEmpty, totalUTF16 > 0 else { return ReadingAnchor() }
        let value = progress.isFinite ? min(1, max(0, progress)) : 0
        // A round trip through Double must not send a chapter boundary back one character.
        let scaled = (Double(totalUTF16) * value).nextUp
        let target = scaled >= Double(totalUTF16) ? totalUTF16 : Int(scaled)
        var low = 0, high = blocks.count
        while low < high {
            let mid = (low + high) / 2
            if blocks[mid].textStart <= target { low = mid + 1 } else { high = mid }
        }
        let block = max(0, low - 1)
        return readingAnchor(at: TextPosition(block: block, utf16Offset: target - blocks[block].textStart))
    }

    public func block(atProgress progress: Double) -> Int { readingAnchor(atProgress: progress).block }
}

public struct BookRecord: Codable, Identifiable, Sendable {
    public var id: UUID
    public var title: String
    public var author: String?
    public var format: String
    public var fingerprint: String
    public var importedAt: Date
    public var reading: ReadingAnchor
    public var listening: TextPosition
    public var readingProgress: Double

    public init(id: UUID, title: String, author: String?, format: String, fingerprint: String) {
        self.id = id; self.title = title; self.author = author; self.format = format
        self.fingerprint = fingerprint; importedAt = Date()
        reading = ReadingAnchor(); listening = TextPosition(); readingProgress = 0
    }
}

public enum ReaderTheme: String, Codable, CaseIterable, Sendable {
    case light, warm, dark
    public var title: String {
        switch self {
        case .light: return ReaderLocalization.text("明亮")
        case .warm: return ReaderLocalization.text("护眼")
        case .dark: return ReaderLocalization.text("夜间")
        }
    }
}

public enum ReadingMode: String, Codable, CaseIterable, Sendable {
    case vertical, horizontal
    public var title: String { ReaderLocalization.text(self == .vertical ? "上下滚动" : "左右翻页") }
}

public enum ShelfAppearance: String, Codable, CaseIterable, Sendable {
    case system, light, warm, dark
    public var title: String {
        switch self {
        case .system: return ReaderLocalization.text("跟随系统")
        case .light: return ReaderLocalization.text("正常")
        case .warm: return ReaderLocalization.text("护眼")
        case .dark: return ReaderLocalization.text("夜间")
        }
    }
}

public struct ReaderPreferences: Codable, Equatable, Sendable {
    public var fontSize: Double = 21
    public var lineSpacing: Double = 9
    public var theme: ReaderTheme = .warm
    public var shelfAppearance: ShelfAppearance = .system
    public var readingMode: ReadingMode = .vertical
    public var speechRate: Float = 0.5
    public var suxinRate: Float = 1
    public var voiceIdentifier: String?
    public init() {}
    private enum CodingKeys: String, CodingKey { case fontSize, lineSpacing, theme, shelfAppearance, readingMode, speechRate, suxinRate, voiceIdentifier }
    public init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        fontSize = try fields.decodeIfPresent(Double.self, forKey: .fontSize) ?? 21
        lineSpacing = try fields.decodeIfPresent(Double.self, forKey: .lineSpacing) ?? 9
        theme = try fields.decodeIfPresent(ReaderTheme.self, forKey: .theme) ?? .warm
        shelfAppearance = try fields.decodeIfPresent(ShelfAppearance.self, forKey: .shelfAppearance) ?? .system
        readingMode = try fields.decodeIfPresent(ReadingMode.self, forKey: .readingMode) ?? .vertical
        speechRate = try fields.decodeIfPresent(Float.self, forKey: .speechRate) ?? 0.5
        suxinRate = try fields.decodeIfPresent(Float.self, forKey: .suxinRate) ?? 1
        voiceIdentifier = try fields.decodeIfPresent(String.self, forKey: .voiceIdentifier)
        validate()
    }
    public mutating func validate() {
        fontSize = fontSize.isFinite ? min(36, max(14, fontSize)) : 21
        lineSpacing = lineSpacing.isFinite ? min(24, max(0, lineSpacing)) : 9
        speechRate = speechRate.isFinite ? min(0.65, max(0.35, speechRate)) : 0.5
        suxinRate = suxinRate.isFinite ? min(2, max(0.5, suxinRate)) : 1
    }
}

public struct LibraryState: Codable, Sendable {
    public var books: [BookRecord] = []
    public var preferences = ReaderPreferences()
    public init() {}
}
