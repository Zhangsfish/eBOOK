import XCTest
import AVFoundation
import CryptoKit
@testable import EBook

private final class OutputProbe: @unchecked Sendable {
    private let lock = NSLock()
    private var first: Double?
    func receive(_ buffer: AVAudioPCMBuffer) {
        guard let audio = buffer.floatChannelData?[0] else { return }
        for index in 0..<Int(buffer.frameLength) where abs(audio[index]) > 0.001 {
            lock.lock(); if first == nil { first = ProcessInfo.processInfo.systemUptime }; lock.unlock(); break
        }
    }
    var firstTime: Double? { lock.lock(); defer { lock.unlock() }; return first }
}

@MainActor final class SuxinIntegrationTests: XCTestCase {
    private var temporary: URL!
    override func setUpWithError() throws {
        temporary = FileManager.default.temporaryDirectory.appendingPathComponent("SuxinTest-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: temporary) }
    private func request(_ text: String, rate: Float = 1) -> SpeechRequest {
        SpeechRequest(stableID: UUID().uuidString, chunk: SpeechChunk(text: text, startUTF16: 0, endUTF16: text.utf16.count),
                      voiceID: SuxinSpeechProvider.voiceID, rate: rate)
    }
    private func activateAudio() throws {
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try AVAudioSession.sharedInstance().setActive(true)
    }
    func testRealNativeTextToWaveAtTwoRatesAndVerifiedCache() async throws {
        let model = SuxinModel(root: try SuxinResources.bundledURL(), cacheRoot: temporary.appendingPathComponent("cache"))
        let text = "二零二六年的清晨，小船缓缓驶过石桥。"
        let start = ProcessInfo.processInfo.systemUptime
        let normal = try await model.wave(text: text, speed: 1)
        let wall = ProcessInfo.processInfo.systemUptime - start
        let faster = try await model.wave(text: text, speed: 1.5)
        XCTAssertFalse(normal.cacheHit); XCTAssertFalse(faster.cacheHit)
        XCTAssertGreaterThan(normal.duration, 1); XCTAssertLessThan(faster.duration, normal.duration * 0.85)
        let cached = try await model.wave(text: text, speed: 1)
        XCTAssertTrue(cached.cacheHit); XCTAssertEqual(cached.samples, normal.samples)
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 22050, channels: 1))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(normal.samples.count)))
        buffer.frameLength = buffer.frameCapacity
        normal.samples.withUnsafeBufferPointer { source in buffer.floatChannelData![0].update(from: source.baseAddress!, count: source.count) }
        let wave = temporary.appendingPathComponent("actual-native-original.wav")
        var file: AVAudioFile? = try AVAudioFile(forWriting: wave, settings: format.settings)
        try file!.write(from: buffer)
        file = nil // Close/finalize the WAV header before independently reopening.
        let reopened = try AVAudioFile(forReading: wave)
        XCTAssertEqual(reopened.length, AVAudioFramePosition(normal.samples.count))
        let digest = SHA256.hash(data: try Data(contentsOf: wave)).map { String(format: "%02x", $0) }.joined()
        let initialization = await model.initializationSeconds
        let runtime = SuxinModel.runtimeVersion
        print("S02B_METRIC " + String(data: try JSONSerialization.data(withJSONObject: [
            "case": "native_text_real_graph", "end_to_end_native_text": true, "runtime": runtime,
            "initialization_seconds": initialization, "cold_wave_wall_seconds": wall,
            "normal_generation_seconds": normal.generationSeconds, "normal_audio_seconds": normal.duration,
            "normal_rtf": normal.generationSeconds / normal.duration,
            "faster_generation_seconds": faster.generationSeconds, "faster_audio_seconds": faster.duration,
            "faster_rtf": faster.generationSeconds / faster.duration,
            "process_lifetime_peak_rss_bytes": SuxinModel.processLifetimePeakRSS, "wav_sha256": digest,
            "physical_device": false
        ], options: [.sortedKeys]), encoding: .utf8)!)
    }
    func testActualPCMQueuePauseResumeAndMixerOutput() async throws {
        try activateAudio()
        let provider = SuxinSpeechProvider(cacheRoot: temporary.appendingPathComponent("playback-cache"))
        let finished = expectation(description: "real multi-buffer playback finished")
        let probe = OutputProbe()
        provider.installTestOutputProbe { buffer, _ in probe.receive(buffer) }
        defer { provider.cancel(); provider.removeTestOutputProbe(); try? AVAudioSession.sharedInstance().setActive(false) }
        let text = "\n\n清晨的风很轻，小船经过石桥。她收起书，向岸边挥了挥手。远处的钟声响了，今天的故事才刚刚开始。她回头看了一眼熟悉的街道，又想起昨晚没有读完的那一页。"
        var playedOffsets: [Int] = []
        provider.onEvent = { event in
            if case .range(let start, _) = event { playedOffsets.append(start) }
            if case .failed(let message) = event { XCTFail(message); finished.fulfill() }
            if event == .finished { finished.fulfill() }
        }
        let start = ProcessInfo.processInfo.systemUptime
        try provider.speak(request(text, rate: 1.5)); provider.pause()
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNil(probe.firstTime, "Pause during loading must prevent late speech")
        XCTAssertTrue(playedOffsets.isEmpty || playedOffsets == [0])
        try provider.resume()
        await fulfillment(of: [finished], timeout: 100)
        XCTAssertNotNil(probe.firstTime)
        XCTAssertEqual(playedOffsets.last, text.utf16.count)
        XCTAssertEqual(playedOffsets, playedOffsets.sorted())
        XCTAssertGreaterThan(provider.measurement.chunks, 2)
        XCTAssertLessThanOrEqual(provider.measurement.peakQueuedBuffers, 3)
        let data: [String: Any] = ["case": "actual_pcm_queue", "rate": 1.5,
            "simulator_first_nonzero_mixer_seconds_including_requested_pause": (probe.firstTime ?? start) - start,
            "first_scheduled_seconds": provider.measurement.firstScheduledSeconds ?? -1,
            "chunks": provider.measurement.chunks, "chunk_rtf": provider.measurement.rtf,
            "underflows_within_request": provider.measurement.underflows,
            "peak_queued_buffers": provider.measurement.peakQueuedBuffers,
            "process_lifetime_peak_rss_bytes": SuxinModel.processLifetimePeakRSS, "physical_device": false]
        print("S02B_METRIC " + String(data: try JSONSerialization.data(withJSONObject: data, options: [.sortedKeys]), encoding: .utf8)!)
    }
    func testCancelDuringPreparationDropsAllStaleCallbacksAndCanRestart() async throws {
        let provider = SuxinSpeechProvider(cacheRoot: temporary.appendingPathComponent("cancel-cache"))
        var stale: [SpeechEvent] = []
        provider.onEvent = { stale.append($0) }
        try provider.speak(request(String(repeating: "窗外的树影轻轻晃动。", count: 8)))
        try await Task.sleep(for: .milliseconds(30))
        provider.cancel(); let count = stale.count
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(stale.count, count)
        let unsupported = expectation(description: "new unsupported request delivered once")
        provider.onUnsupported = { unsupported.fulfill() }
        try provider.speak(request("请按Play开始。"))
        await fulfillment(of: [unsupported], timeout: 30)
        provider.cancel()
    }
    func testPausingWhileRoutingDefersSystemSpeechUntilResumeAndHonorsCancel() async throws {
        let apple = RecordingSystemSpeech()
        let model = SuxinSpeechProvider(cacheRoot: temporary.appendingPathComponent("deferred"))
        let router = LocalSpeechProvider(apple: apple, suxin: model)
        defer { router.cancel() }

        for cancel in [true, false] {
            let routed = expectation(description: "Actual frontend has resolved the English span")
            router.onEvent = { event in
                if event == .preparing(false) { routed.fulfill() }
                if case .failed(let message) = event { XCTFail(message) }
            }
            try router.speak(request(cancel ? "Listen" : "Play"))
            router.pause()
            await fulfillment(of: [routed], timeout: 30)
            router.onEvent = nil
            XCTAssertTrue(apple.requests.isEmpty, "A pause during routing must precede any system utterance")
            if cancel { router.cancel() }
            try router.resume()
            XCTAssertEqual(apple.requests.map(\.chunk.text), cancel ? [] : ["Play"])
        }
    }
    func testMixedEnglishUsesAppleOnlyForEnglishBetweenRealSuxinAudio() async throws {
        try activateAudio()
        let apple = RecordingSystemSpeech()
        let model = SuxinSpeechProvider(cacheRoot: temporary.appendingPathComponent("fallback"))
        let probe = OutputProbe()
        model.installTestOutputProbe { buffer, _ in probe.receive(buffer) }
        let router = LocalSpeechProvider(apple: apple, suxin: model)
        defer { router.cancel(); model.removeTestOutputProbe(); try? AVAudioSession.sharedInstance().setActive(false) }
        let shown = expectation(description: "explicit fallback notice")
        let finished = expectation(description: "all mixed-text parts completed")
        var modelStarts = 0, notices = 0
        var offsets: [Int] = []
        router.onEvent = { event in
            if case .notice(.some) = event { notices += 1; shown.fulfill() }
            if case .voice(let name) = event, name == ReaderLocalization.text("苏心") { modelStarts += 1 }
            if case .range(let offset, _) = event { offsets.append(offset) }
            if case .failed(let message) = event { XCTFail(message) }
            if event == .finished { finished.fulfill() }
        }
        let text = "请按Play开始，明天再听。"
        let prefix = "上一句。"
        let start = prefix.utf16.count
        let chunk = SpeechChunk(text: text, startUTF16: start, endUTF16: start + text.utf16.count)
        let mixed = SpeechRequest(stableID: "mixed-context", chunk: chunk, voiceID: SuxinSpeechProvider.voiceID,
                                  rate: 1.5, contextText: prefix + text)
        try router.speak(mixed)
        await fulfillment(of: [shown], timeout: 40)
        let english = try XCTUnwrap(apple.requests.first)
        XCTAssertEqual(english.chunk.text, "Play")
        XCTAssertEqual(english.chunk.startUTF16, start + 2)
        XCTAssertNotNil(probe.firstTime)
        XCTAssertEqual(modelStarts, 1)

        router.pause()
        XCTAssertEqual(apple.pauses, 1)
        let fallbackEvent = apple.onEvent
        fallbackEvent?(.range(startUTF16: 0, length: 4))
        try router.resume()
        fallbackEvent?(.finished)
        fallbackEvent?(.range(startUTF16: 100, length: 0))
        await fulfillment(of: [finished], timeout: 40)

        XCTAssertEqual(apple.requests.count, 1)
        XCTAssertEqual(notices, 1)
        XCTAssertEqual(modelStarts, 2)
        XCTAssertEqual(offsets, offsets.sorted())
        XCTAssertEqual(offsets.last, text.utf16.count)
    }
    func testMissingModelResourcesFailWithoutPretendingToSynthesize() async throws {
        let model = SuxinModel(root: temporary.appendingPathComponent("missing"))
        do { _ = try await model.wave(text: "今天有微风。", speed: 1); XCTFail("Missing resources must fail") }
        catch { /* real absence, not a mock waveform */ }
    }
    func testRealReaderControllerPlaysSeeksAndPersistsOnlyNewChapter() async throws {
        let storage = try BookStorage(root: temporary.appendingPathComponent("reader"))
        let input = temporary.appendingPathComponent("original-two-chapters.txt")
        let body = "第一章 清晨\n" + String(repeating: "小船经过石桥，岸边的柳树轻轻摆动。", count: 22)
            + "\n第二章 归来\n她推开窗，听见雨落在屋檐上的声音。明天的故事还没有开始。"
        try Data(body.utf8).write(to: input)
        let book = try BookImporter.importFile(input, storage: storage)
        var state = LibraryState(); state.books = [book]
        state.preferences.voiceIdentifier = SuxinSpeechProvider.voiceID; state.preferences.suxinRate = 1.5
        try storage.saveLibrary(state)
        let library = LibraryModel(root: storage.root), document = try storage.document(for: book.id)
        XCTAssertEqual(document.chapters.count, 2)
        let suxin = SuxinSpeechProvider(cacheRoot: temporary.appendingPathComponent("reader-audio"))
        let probe = OutputProbe(); suxin.installTestOutputProbe { audio, _ in probe.receive(audio) }
        let controller = SpeechController(provider: LocalSpeechProvider(suxin: suxin))
        controller.attach(library); controller.load(book, document: document, storage: storage)
        defer { controller.stop(); suxin.removeTestOutputProbe() }
        controller.play()
        for _ in 0..<150 {
            if probe.firstTime != nil || controller.error != nil { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertNotNil(probe.firstTime); XCTAssertNil(controller.error)
        controller.pause(); XCTAssertEqual(controller.status, .paused)
        let target = document.chapters[1].firstBlock
        controller.seek(TextPosition(block: target)); controller.play()
        for _ in 0..<150 {
            if controller.position.utf16Offset > 0 || controller.error != nil { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        controller.pause()
        XCTAssertNil(controller.error); XCTAssertEqual(controller.position.block, target)
        XCTAssertGreaterThan(controller.position.utf16Offset, 0)
        XCTAssertEqual(library.record(book.id)?.reading, ReadingAnchor())
        XCTAssertEqual(try storage.loadLibrary().books[0].listening, controller.position)
    }
}

@MainActor private final class RecordingSystemSpeech: SpeechProvider {
    var voices: [VoiceDescriptor] = []
    var onEvent: ((SpeechEvent) -> Void)?
    var requests: [SpeechRequest] = []; var pauses = 0
    func speak(_ request: SpeechRequest) throws { requests.append(request) }
    func pause() { pauses += 1 }
    func resume() throws {}
    func cancel() {}
}
