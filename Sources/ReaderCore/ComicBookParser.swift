import Foundation
import ImageIO

/// A CBZ is a bounded ZIP of local image pages, never a general ZIP importer.
/// Resources stay compressed until their turn; ImageIO reads headers only here.
enum ComicBookParser {
    static let maximumPages = 512
    static let maximumPageBytes = 8 * 1024 * 1024
    static let maximumSide: Int64 = 8192
    static let maximumPagePixels: Int64 = 16_000_000
    static let maximumTotalPixels: Int64 = 256_000_000
    private static let imageTypes = ["png": "public.png", "jpg": "public.jpeg",
                                     "jpeg": "public.jpeg", "gif": "com.compuserve.gif"]

    static func parse(_ data: Data, builder: BookBuilder, fallbackTitle: String) throws -> BookDocument {
        // ZIPArchive validates all paths, encryption/compression and container
        // budgets, including ignored metadata. Each page's read checks its CRC.
        let archive: ZIPArchive
        do { archive = try ZIPArchive(data: data) }
        catch { throw ReaderError.invalid("CBZ 文件无效或不受支持。") }
        let names = archive.entries.keys.filter { !ignored($0) }.sorted(by: pageOrder)
        guard !names.isEmpty else { throw ReaderError.invalid("CBZ 中没有可阅读的图片。") }
        guard names.count <= maximumPages else { throw ReaderError.tooLarge("CBZ 页数超过 512 页。") }
        guard names.allSatisfy({ imageTypes[URL(fileURLWithPath: $0).pathExtension.lowercased()] != nil }) else {
            throw ReaderError.unsupported("CBZ 包含不支持的页面格式，仅支持 PNG、JPEG 和 GIF。")
        }
        var totalPixels: Int64 = 0
        for (index, name) in names.enumerated() {
            guard let entry = archive.entries[name], entry.uncompressed <= maximumPageBytes else {
                throw ReaderError.tooLarge("CBZ 单页图片超过 8 MiB。")
            }
            let suffix = URL(fileURLWithPath: name).pathExtension.lowercased()
            let bytes: Data
            do { bytes = try archive.read(name, maximum: maximumPageBytes) }
            catch { throw ReaderError.invalid("CBZ 图片损坏或格式与文件名不符。") }
            totalPixels += try pixels(in: bytes, suffix: suffix)
            guard totalPixels <= maximumTotalPixels else { throw ReaderError.tooLarge("CBZ 图片总量超过限制。") }
            let label = ReaderLocalization.format("第 %d 页", index + 1)
            try builder.beginChapter(label)
            try builder.appendImage(extension: suffix, description: label) { bytes }
        }
        let toc = builder.chapters.enumerated().map {
            TOCEntry(id: $0.offset, title: $0.element.title, block: $0.element.firstBlock)
        }
        return try builder.finish(title: fallbackTitle, author: nil, encoding: nil, toc: toc, heuristic: false)
    }

    private static func ignored(_ name: String) -> Bool {
        let parts = name.split(separator: "/")
        // Common sidecars are not pages and are never interpreted or rendered.
        return name.hasSuffix("/") || parts.contains(where: { $0 == "__MACOSX" || $0.hasPrefix(".") })
            || parts.last?.lowercased() == "comicinfo.xml"
    }

    private static func pageOrder(_ lhs: String, _ rhs: String) -> Bool {
        let order = lhs.compare(rhs, options: [.numeric, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        // Numeric and case-insensitive comparison may tie (01/1, A/a). Never
        // let dictionary iteration or the user's locale decide their order.
        return order == .orderedSame ? lhs.utf8.lexicographicallyPrecedes(rhs.utf8) : order == .orderedAscending
    }

    private static func pixels(in data: Data, suffix: String) throws -> Int64 {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let type = CGImageSourceGetType(source) as String?, type == imageTypes[suffix],
              CGImageSourceGetCount(source) > 0, CGImageSourceGetStatus(source) == .statusComplete,
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.int64Value,
              let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.int64Value,
              width > 0, height > 0 else {
            throw ReaderError.invalid("CBZ 图片损坏或格式与文件名不符。")
        }
        guard width <= maximumSide, height <= maximumSide, width <= maximumPagePixels / height else {
            throw ReaderError.tooLarge("CBZ 图片尺寸超过限制。")
        }
        // Animated GIF pages use their first frame, matching the existing reader.
        return width * height
    }
}
