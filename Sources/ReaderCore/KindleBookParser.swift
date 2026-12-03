import Foundation
import JavaScriptCore

/// Decodes local Kindle records with a pinned script. Book markup is data for
/// the inert native HTML parser, never JavaScript or a web view document.
enum KindleBookParser {
    private static let maximumInput = 64 * 1024 * 1024
    private static let maximumSection = 8 * 1024 * 1024
    private static let maximumSections = 2_000

    static func parse(_ data: Data, builder: BookBuilder, fallbackTitle: String) throws -> BookDocument {
        guard !data.isEmpty, data.count <= maximumInput else { throw failure("KINDLE_LIMIT") }
        guard let context = JSContext(),
              let url = Bundle.main.url(forResource: "KindleDecoder", withExtension: "js", subdirectory: "Kindle"),
              let script = try? String(contentsOf: url, encoding: .utf8) else {
            throw ReaderError.invalid("无法加载 Kindle 解析器。")
        }
        var errorCode: String?
        context.exceptionHandler = { _, exception in
            errorCode = exception?.forProperty("code")?.toString()
        }
        let decode: @convention(block) (JSValue, String) -> String? = { bytes, encoding in
            decodeText(bytes, encoding: encoding)
        }
        context.setObject(decode, forKeyedSubscript: "ebookDecode" as NSString)
        context.evaluateScript(script, withSourceURL: url)
        guard errorCode == nil, let open = context.objectForKeyedSubscript("kindleOpen"), open.isObject,
              let array = JSObjectMakeTypedArray(context.jsGlobalContextRef, kJSTypedArrayTypeUint8Array, data.count, nil),
              let input = JSValue(jsValueRef: array, in: context),
              let storage = JSObjectGetTypedArrayBytesPtr(context.jsGlobalContextRef, array, nil) else {
            throw ReaderError.invalid("无法加载 Kindle 解析器。")
        }
        // JavaScriptCore owns this typed array's storage. Its byte pointer is
        // only valid until the next JSC call, so copy immediately below.
        data.withUnsafeBytes { bytes in
            if let start = bytes.baseAddress { storage.copyMemory(from: start, byteCount: bytes.count) }
        }
        guard let book = open.call(withArguments: [input]), book.isObject else { throw failure(errorCode) }
        let count = Int(book.forProperty("sectionCount")?.toInt32() ?? 0)
        guard (1...maximumSections).contains(count) else { throw failure("KINDLE_LIMIT") }
        let flow = KindleTextFlow(builder: builder)
        let flowPointer = Unmanaged.passUnretained(flow).toOpaque()
        for index in 0..<count {
            try autoreleasepool {
                guard let section = book.invokeMethod("section", withArguments: [index]), section.isObject,
                      let htmlValue = section.forProperty("html"), htmlValue.isString, let html = htmlValue.toString() else {
                    throw failure(errorCode)
                }
                guard html.utf8.count <= maximumSection else { throw failure("KINDLE_LIMIT") }
                if html.isEmpty { return }
                let title = metadata(section.forProperty("title"))
                let depth = Int(section.forProperty("depth")?.toInt32() ?? 0)
                flow.startSection(title: title, depth: depth)
                let result = html.withCString { pointer in
                    ebook_kindle_html(pointer, html.utf8.count, flowPointer) { context, bytes, length, level in
                        guard let context, let bytes else { return 1 }
                        let flow = Unmanaged<KindleTextFlow>.fromOpaque(context).takeUnretainedValue()
                        let characters = UnsafeRawBufferPointer(start: bytes, count: length)
                        return flow.consume(String(decoding: characters, as: UTF8.self), headingLevel: Int(level))
                    }
                }
                if let error = flow.error { throw error }
                guard result == 0 else { throw failure(result == 2 ? "KINDLE_LIMIT" : "KINDLE_INVALID") }
            }
        }
        return try builder.finish(title: metadata(book.forProperty("title")) ?? fallbackTitle,
                                  author: metadata(book.forProperty("author")), encoding: nil,
                                  toc: flow.toc, heuristic: false)
    }

    private static func decodeText(_ value: JSValue, encoding: String) -> String? {
        let context = value.context.jsGlobalContextRef
        let ref = value.jsValueRef
        guard JSValueGetTypedArrayType(context, ref, nil) == kJSTypedArrayTypeUint8Array else { return nil }
        let count = JSObjectGetTypedArrayByteLength(context, ref, nil)
        let offset = JSObjectGetTypedArrayByteOffset(context, ref, nil)
        guard count >= 0, count <= maximumSection else { return nil }
        if count == 0 { return "" }
        guard let pointer = JSObjectGetTypedArrayBytesPtr(context, ref, nil) else { return nil }
        let data = Data(bytes: pointer.advanced(by: offset), count: count)
        switch encoding {
        case "utf-8": return String(data: data, encoding: .utf8)
        case "windows-1252": return String(data: data, encoding: .windowsCP1252)
        default: return nil
        }
    }

    private static func metadata(_ value: JSValue?) -> String? {
        guard let value, value.isString, let string = value.toString() else { return nil }
        let text = String(string.prefix(256)).trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private static func failure(_ code: String?) -> ReaderError {
        switch code {
        case "KINDLE_DRM": return .unsupported("这本 Kindle 电子书受保护，请选择无 DRM 的文件。")
        case "KINDLE_UNSUPPORTED": return .unsupported("这个 Kindle 文件的版本或排版暂不支持。")
        case "KINDLE_LIMIT": return .tooLarge("Kindle 电子书超过导入上限，请分卷后重试。")
        case "KINDLE_ENCODING": return .invalid("无法读取 Kindle 电子书的文字编码。")
        default: return .invalid("Kindle 电子书格式损坏，无法导入。")
        }
    }
}

private final class KindleTextFlow {
    let builder: BookBuilder
    private(set) var toc: [TOCEntry] = []
    private(set) var error: Error?
    private var pending: (title: String, depth: Int)?
    private var textUnits = 0

    init(builder: BookBuilder) { self.builder = builder }

    func startSection(title: String?, depth: Int) {
        pending = title.map { ($0, min(8, max(0, depth))) }
    }

    func consume(_ text: String, headingLevel: Int) -> Int32 {
        do {
            textUnits += text.utf16.count
            guard textUnits <= 32 * 1024 * 1024 else {
                throw ReaderError.tooLarge("Kindle 电子书超过导入上限，请分卷后重试。")
            }
            if let section = pending {
                try heading(section.title, depth: section.depth)
                pending = nil
            } else if headingLevel > 0 {
                try heading(String(text.prefix(256)), depth: headingLevel - 1)
            }
            if builder.chapters.isEmpty { try builder.beginChapter(ReaderLocalization.text("正文")) }
            try builder.append(text)
            return 0
        } catch {
            self.error = error
            return 1
        }
    }

    private func heading(_ title: String, depth: Int) throws {
        guard toc.count < 2_000 else {
            throw ReaderError.tooLarge("Kindle 电子书超过导入上限，请分卷后重试。")
        }
        try builder.beginChapter(title)
        toc.append(TOCEntry(id: toc.count, title: title, block: builder.blocks.count, depth: depth))
    }
}
