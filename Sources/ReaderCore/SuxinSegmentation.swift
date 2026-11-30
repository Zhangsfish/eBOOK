import Foundation

struct SuxinRoutingPart: Sendable {
    /// Relative to the selected outer request, not the complete source block.
    let chunk: SpeechChunk
    let useSystemVoice: Bool
}

/// Bounded clauses retain every scalar and its original UTF-16 address. Prefer
/// punctuation; never cut a contiguous ASCII number/date/time in the middle.
enum SuxinSegmentation {
    /// Split only at already resolved frontend-unit boundaries. This chooses a
    /// provider, not a new pronunciation or a model-input segmentation scheme.
    static func routing(_ text: String, units: [SuxinFrontend.Unit]) throws -> [SuxinRoutingPart] {
        let length = text.utf16.count
        guard length <= 4800, units.count <= 9600 else { throw SuxinFrontend.Failure.unsupportedText }
        if text.isEmpty { return [] }
        var characterEnds: Set<Int> = [0]
        var characterOffset = 0
        for character in text {
            characterOffset += String(character).utf16.count
            characterEnds.insert(characterOffset)
        }
        var spans: [(lower: Int, upper: Int, system: Bool)] = []
        var end = 0, groupStart = 0, groupUsesSystem = false
        for unit in units {
            guard unit.source.lowerBound == end, unit.source.upperBound > end,
                  unit.source.upperBound <= length else {
                throw SuxinFrontend.Failure.unsupportedText
            }
            groupUsesSystem = groupUsesSystem || unit.symbols == nil
            end = unit.source.upperBound
            // A frontend unit is scalar-based; a voice boundary must also be a
            // Character boundary. Keep emoji/ZWJ/accents intact, and use Apple
            // for the complete grapheme if any intersecting unit is unknown.
            guard characterEnds.contains(end) else { continue }
            if let last = spans.last, last.system == groupUsesSystem {
                spans[spans.count - 1].upper = end
            } else { spans.append((groupStart, end, groupUsesSystem)) }
            groupStart = end; groupUsesSystem = false
        }
        guard end == length, groupStart == length else { throw SuxinFrontend.Failure.unsupportedText }

        func substring(_ lower: Int, _ upper: Int) -> String {
            // Every span endpoint was checked against the original String.
            let range = Range(NSRange(location: lower, length: upper - lower), in: text)!
            return String(text[range])
        }
        var routed: [(lower: Int, upper: Int, system: Bool)] = []
        var leading: Int?
        for span in spans {
            let spoken = substring(span.lower, span.upper).unicodeScalars.contains {
                CharacterSet.alphanumerics.contains($0)
            }
            // Known punctuation/space does not need its own voice request.
            // Unsupported symbols are preserved for Apple, never discarded.
            if !span.system && !spoken {
                if routed.isEmpty { leading = leading ?? span.lower }
                else { routed[routed.count - 1].upper = span.upper }
                continue
            }
            let lower = leading ?? span.lower
            leading = nil
            if let last = routed.last, last.system == span.system {
                routed[routed.count - 1].upper = span.upper
            } else { routed.append((lower, span.upper, span.system)) }
        }
        if routed.isEmpty { routed = [(0, length, false)] }
        return routed.map { span in
            SuxinRoutingPart(chunk: SpeechChunk(text: substring(span.lower, span.upper),
                startUTF16: span.lower, endUTF16: span.upper), useSystemVoice: span.system)
        }
    }

    static func windows(_ text: String, startUTF16: Int = 0) -> [SpeechChunk] {
        let parts = TextChunker.chunks(text, maximumUTF16: 240, startUTF16: startUTF16, protectNumbers: true)
        var result: [SpeechChunk] = [], leading: SpeechChunk?
        for var part in parts {
            let spoken = part.text.unicodeScalars.contains { CharacterSet.alphanumerics.contains($0) }
            if !spoken, !result.isEmpty {
                result[result.count - 1].text += part.text
                result[result.count - 1].endUTF16 = part.endUTF16
                continue
            }
            if !spoken {
                if leading == nil { leading = part }
                else { leading!.text += part.text; leading!.endUTF16 = part.endUTF16 }
                continue
            }
            if let prefix = leading { part.text = prefix.text + part.text; part.startUTF16 = prefix.startUTF16; leading = nil }
            if let last = result.last, last.text.utf16.count + part.text.utf16.count <= 240 {
                result[result.count - 1].text += part.text
                result[result.count - 1].endUTF16 = part.endUTF16
            } else { result.append(part) }
        }
        return result
    }
    static func numberRanges(_ text: String) -> [Range<Int>] {
        let expression = try! NSRegularExpression(pattern: #"[0-9]+(?:[:.\-/][0-9]+)*(?:[年月日点分秒岁元度])?"#)
        return expression.matches(in: text, range: NSRange(location: 0, length: text.utf16.count))
            .map { $0.range.location..<($0.range.location + $0.range.length) }
    }
    static func chunks(_ text: String, protectedRanges: [Range<Int>] = []) -> [SpeechChunk] {
        let scalars = Array(text.unicodeScalars)
        var positions = [0]
        for scalar in scalars { positions.append(positions.last! + (scalar.value > 0xFFFF ? 2 : 1)) }
        let protected = numberRanges(text) + protectedRanges
        func inside(_ index: Int) -> Bool { protected.contains { $0.lowerBound < positions[index] && positions[index] < $0.upperBound } }
        var result: [SpeechChunk] = [], start = 0, offset = 0
        var leading = ""
        while start < scalars.count {
            let limit = result.isEmpty ? 18 : 36
            var end = min(scalars.count, start + limit)
            if let punctuation = (start..<end).last(where: { "，,。！？!?；;：:\n".unicodeScalars.contains(scalars[$0]) && !inside($0 + 1) }) {
                end = punctuation + 1
            }
            // Apply the same protection after punctuation and hard-limit choices.
            while end < scalars.count, inside(end) { end += 1 }
            var value = String(String.UnicodeScalarView(scalars[start..<end]))
            let spoken = value.unicodeScalars.contains { CharacterSet.alphanumerics.contains($0) }
            if !spoken && result.isEmpty {
                leading += value; start = end; continue
            }
            value = leading + value; leading = ""
            if !spoken, !result.isEmpty {
                result[result.count - 1].text += value
                result[result.count - 1].endUTF16 += value.utf16.count
            } else {
                result.append(SpeechChunk(text: value, startUTF16: offset, endUTF16: offset + value.utf16.count))
            }
            offset += value.utf16.count; start = end
        }
        if !leading.isEmpty { result.append(SpeechChunk(text: leading, startUTF16: offset, endUTF16: offset + leading.utf16.count)) }
        return result
    }
}
