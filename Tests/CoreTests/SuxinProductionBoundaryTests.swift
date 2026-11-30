import XCTest
@testable import EBook

@MainActor final class SuxinProductionBoundaryTests: XCTestCase {
    private struct Oracle: Decodable {
        struct Item: Decodable { let id: String; let text: String; let ids: [Int64] }
        let cases: [Item]
    }
    private func model() throws -> SuxinModel { SuxinModel(root: try SuxinResources.bundledURL()) }
    private func production(_ text: String, model: SuxinModel) async throws -> [SuxinPreparedPart] {
        let windows = SuxinSegmentation.windows(text)
        XCTAssertEqual(windows.map(\.text).joined(), text)
        var all: [SuxinPreparedPart] = []
        for window in windows {
            let parts = try await model.plan(window.text, context: text, startUTF16: window.startUTF16)
            XCTAssertEqual(parts.map { $0.chunk.text }.joined(), window.text)
            var offset = 0
            for part in parts {
                XCTAssertEqual(part.chunk.startUTF16, offset)
                offset = part.chunk.endUTF16
                XCTAssertLessThanOrEqual(part.ids.count, 512)
            }
            XCTAssertEqual(offset, window.text.utf16.count)
            all += parts
        }
        return all
    }
    private func body(_ parts: [SuxinPreparedPart]) -> [Int64] {
        parts.flatMap { Array($0.ids.dropFirst().dropLast()) }
    }
    private func assertRoutingCover(_ parts: [SuxinRoutingPart], text: String,
                                    file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(parts.map { $0.chunk.text }.joined(), text, file: file, line: line)
        var offset = 0
        for part in parts {
            XCTAssertEqual(part.chunk.startUTF16, offset, file: file, line: line)
            XCTAssertEqual(part.chunk.endUTF16 - part.chunk.startUTF16, part.chunk.text.utf16.count, file: file, line: line)
            XCTAssertNotNil(Range(NSRange(location: part.chunk.startUTF16, length: part.chunk.text.utf16.count), in: text), file: file, line: line)
            offset = part.chunk.endUTF16
        }
        XCTAssertEqual(offset, text.utf16.count, file: file, line: line)
    }
    func testActualAuthorOracleMatchesInputsAcrossInnerAndOuterBoundaries() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "suxin-production-oracle", withExtension: "json", subdirectory: "Fixtures"))
        let oracle = try JSONDecoder().decode(Oracle.self, from: Data(contentsOf: url))
        XCTAssertEqual(oracle.cases.count, 12)
        let engine = try model()
        for row in oracle.cases {
            print("S02B_AUTHOR_BOUNDARY_CASE " + row.id)
            let parts = try await production(row.text, model: engine)
            XCTAssertEqual(body(parts), Array(row.ids.dropFirst().dropLast()), row.id)
        }
    }
    func testSupportedNumbersAndTimesMoveAcrossAllProductionLimits() async throws {
        let engine = try model()
        for prefix in Array(14...21) + Array(49...56) + Array(235...242) {
            for token in ["12:05", "2026年", "1234", "12.05"] {
                print("S02B_NUMERIC_BOUNDARY prefix=\(prefix) token=\(token)")
                let text = String(repeating: "甲", count: prefix) + token + "。小宁走到门口，读完了这段故事。"
                let parts = try await production(text, model: engine)
                let reference = try await engine.prepare(text)
                XCTAssertEqual(body(parts), Array(reference.dropFirst().dropLast()), "\(prefix)/\(token)")
                XCTAssertTrue(parts.contains { $0.chunk.text.contains(token) })
            }
        }
    }
    func testContextOutsideCurrentWindowDoesNotForceUnrelatedEnglishFallback() async throws {
        let engine = try model()
        let text = String(repeating: "甲", count: 239) + "不是这样。Hello"
        let windows = SuxinSegmentation.windows(text)
        let first = try await engine.plan(windows[0].text, context: text, startUTF16: 0)
        XCTAssertFalse(first.isEmpty)
        do {
            _ = try await engine.plan(windows[1].text, context: text, startUTF16: windows[1].startUTF16)
            XCTFail("The actual English window must retain explicit fallback")
        } catch SuxinFrontend.Failure.unsupportedText { }
    }
    func testNormalizedUnitsKeepOriginalTextAndUTF16Positions() async throws {
        let engine = try model()
        let text = "（清晨）\n" + String(repeating: "甲", count: 15) + "12.05℃。不是这样，一个人走过重庆银行。"
        let parts = try await production(text, model: engine)
        let reference = try await engine.prepare(text)
        XCTAssertEqual(body(parts), Array(reference.dropFirst().dropLast()))
    }
    func testCacheIdentityIncludesActualContextualPhonemes() {
        let first = SuxinAudioCache.key(text: "不", speed: 1, resources: "fixed", phonemeIDs: [1, 7, 8, 2, 2])
        let other = SuxinAudioCache.key(text: "不", speed: 1, resources: "fixed", phonemeIDs: [1, 7, 8, 4, 2])
        XCTAssertNotEqual(first, other)
        XCTAssertNotEqual(first, SuxinAudioCache.key(text: "不", speed: 1, resources: "fixed"))
    }
    func testActualGraphConsumesContextualPartAndCachesThatInput() async throws {
        let cache = FileManager.default.temporaryDirectory.appendingPathComponent("SuxinBoundary-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: cache) }
        let engine = SuxinModel(root: try SuxinResources.bundledURL(), cacheRoot: cache)
        let text = String(repeating: "甲", count: 17) + "不是这样。"
        let plan = try await engine.plan(text)
        let first = try XCTUnwrap(plan.first)
        XCTAssertTrue(first.chunk.text.hasSuffix("不"))
        let isolated = try await engine.prepare(first.chunk.text)
        XCTAssertNotEqual(first.ids, isolated, "Production must use 不2 from the complete context")
        let wave = try await engine.wave(part: first, speed: 1)
        XCTAssertFalse(wave.cacheHit); XCTAssertGreaterThan(wave.duration, 0.1)
        XCTAssertTrue(wave.samples.allSatisfy(\.isFinite))
        let cached = try await engine.wave(part: first, speed: 1)
        XCTAssertTrue(cached.cacheHit); XCTAssertEqual(cached.samples, wave.samples)
    }

    func testMixedRoutingPreservesTextAndLimitsSystemVoiceToUnsupportedSpans() async throws {
        let engine = try model()
        let text = "小宁翻开书，Reader 42放在桌上。她微笑🙂，又合上书。远处有Ω和𠀀两个符号。"
        let routed = try await engine.routing(text)
        assertRoutingCover(routed, text: text)
        let system = routed.filter(\.useSystemVoice).map { $0.chunk.text }.joined()
        for value in ["Reader 42", "🙂", "Ω", "𠀀"] { XCTAssertTrue(system.contains(value)) }
        for value in ["小宁翻开书", "放在桌上", "又合上书", "两个符号"] {
            XCTAssertFalse(system.contains(value), "Supported Mandarin must retain Suxin")
        }
        XCTAssertTrue(routed.contains { !$0.useSystemVoice && $0.chunk.text.contains("小宁翻开书") })
        XCTAssertTrue(routed.contains { !$0.useSystemVoice && $0.chunk.text.contains("又合上书") })
        for part in routed where !part.useSystemVoice {
            let plan = try await engine.plan(part.chunk.text, context: text, startUTF16: part.chunk.startUTF16)
            XCTAssertEqual(plan.map { $0.chunk.text }.joined(), part.chunk.text)
        }
    }

    func testSupportedRoutingPreservesProductionPhonemeIDs() async throws {
        let engine = try model()
        let text = "（清晨）\n" + String(repeating: "甲", count: 15) + "12.05℃。不是这样，一个人走过重庆银行。"
        let before = try await engine.plan(text)
        let routed = try await engine.routing(text)
        assertRoutingCover(routed, text: text)
        XCTAssertEqual(routed.count, 1)
        let selected = try XCTUnwrap(routed.first)
        XCTAssertFalse(selected.useSystemVoice)
        let after = try await engine.plan(selected.chunk.text, context: text, startUTF16: selected.chunk.startUTF16)
        XCTAssertEqual(before.map(\.ids), after.map(\.ids))
        XCTAssertEqual(before.map(\.chunk), after.map(\.chunk))
        let reference = try await engine.prepare(text)
        XCTAssertEqual(body(after), Array(reference.dropFirst().dropLast()))
    }

    func testForeignMarkupOutsideSelectionDoesNotChangeMandarinRouting() async throws {
        let engine = try model()
        let chinese = "清晨的河面很安静，不是这样。"
        let context = chinese + "<en>Reader</en>" + "窗边还有一本书。"
        let routes = try await engine.routing(chinese, context: context, startUTF16: 0)
        assertRoutingCover(routes, text: chinese)
        XCTAssertEqual(routes.count, 1)
        XCTAssertFalse(try XCTUnwrap(routes.first).useSystemVoice)
        let plan = try await engine.plan(chinese, context: context, startUTF16: 0)
        XCTAssertFalse(plan.isEmpty)
        let whole = try await engine.routing(context)
        assertRoutingCover(whole, text: context)
        XCTAssertTrue(whole.contains { $0.useSystemVoice && $0.chunk.text.contains("Reader") })
        do {
            _ = try await engine.prepare(context)
            XCTFail("Markup is still unsupported by the strict Mandarin frontend")
        } catch SuxinFrontend.Failure.unsupportedText { }
    }

    func testRoutingPreservesNormalizedUnitsAndUTF16Boundaries() async throws {
        let engine = try model()
        let text = "早上12:05，小宁看见🙂。2026年又有12.05℃的微风，天气很好。"
        let routes = try await engine.routing(text)
        assertRoutingCover(routes, text: text)
        XCTAssertEqual(routes.filter(\.useSystemVoice).map { $0.chunk.text }.joined(), "🙂")
        for token in ["12:05", "2026", "12.05℃"] {
            XCTAssertTrue(routes.contains { !$0.useSystemVoice && $0.chunk.text.contains(token) })
        }
        let emoji = try XCTUnwrap(routes.first { $0.useSystemVoice })
        XCTAssertEqual(emoji.chunk.endUTF16 - emoji.chunk.startUTF16, 2)
        for part in routes where !part.useSystemVoice {
            let plan = try await engine.plan(part.chunk.text, context: text, startUTF16: part.chunk.startUTF16)
            XCTAssertEqual(plan.map { $0.chunk.text }.joined(), part.chunk.text)
            XCTAssertTrue(plan.allSatisfy { $0.ids.count <= 512 })
        }
        let context = "清晨12:05，小宁走过桥。"
        let start = (context as NSString).range(of: "12:05").location + 1
        let remainder = (context as NSString).substring(from: start)
        let resumed = try await engine.routing(remainder, context: context, startUTF16: start)
        assertRoutingCover(resumed, text: remainder)
        XCTAssertTrue(resumed.allSatisfy { !$0.useSystemVoice })
        let resumedPlan = try await engine.plan(remainder, context: context, startUTF16: start)
        let resumedReference = try await engine.prepare(remainder)
        XCTAssertEqual(body(resumedPlan), Array(resumedReference.dropFirst().dropLast()),
                       "A valid live offset inside a numeric unit must normalize its own remainder")
        let composed = "小宁看到👩🏽‍🚀，又写下e\u{301}。远处一家人👨‍👩‍👧‍👦正在散步。"
        let composedRoutes = try await engine.routing(composed)
        assertRoutingCover(composedRoutes, text: composed)
        let foreign = composedRoutes.filter(\.useSystemVoice).map { $0.chunk.text }.joined()
        for grapheme in ["👩🏽‍🚀", "e\u{301}", "👨‍👩‍👧‍👦"] { XCTAssertTrue(foreign.contains(grapheme)) }
        XCTAssertFalse(foreign.contains("小宁看到"))
        XCTAssertFalse(foreign.contains("正在散步"))
        for part in composedRoutes where !part.useSystemVoice {
            let plan = try await engine.plan(part.chunk.text, context: composed, startUTF16: part.chunk.startUTF16)
            XCTAssertEqual(plan.map { $0.chunk.text }.joined(), part.chunk.text)
        }
    }

    func testRoutingSeparatorsAndInvalidContextsDoNotGenerateAudioOrHideMissingResources() async throws {
        let engine = try model()
        let separator = "……\n——\n"
        let routes = try await engine.routing(separator)
        assertRoutingCover(routes, text: separator)
        XCTAssertEqual(routes.count, 1)
        XCTAssertFalse(try XCTUnwrap(routes.first).useSystemVoice)
        let silent = try await engine.plan(separator)
        XCTAssertTrue(silent.isEmpty)
        let initialized = await engine.initializationSeconds
        XCTAssertEqual(initialized, 0, "Planning and separators must not initialize neural inference")
        for start in [-1, 1, 99] {
            do {
                _ = try await engine.routing("清晨", context: "清晨", startUTF16: start)
                XCTFail("Invalid context coordinates must be refused")
            } catch SuxinFrontend.Failure.unsupportedText { }
        }
        let absent = SuxinModel(root: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        do {
            _ = try await absent.routing("清晨Reader")
            XCTFail("Missing resources must fail, not pretend that a model is available")
        } catch SuxinFrontend.Failure.unsupportedText {
            XCTFail("Resource errors must not be turned into a text fallback")
        } catch { /* actual absent resources are reported */ }
    }
}
