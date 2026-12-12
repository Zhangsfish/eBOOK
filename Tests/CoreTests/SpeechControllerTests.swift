import XCTest
import AVFoundation
@testable import EBook

@MainActor private final class FakeSpeechProvider: SpeechProvider {
    var voices: [VoiceDescriptor] = []
    var onEvent: ((SpeechEvent) -> Void)?
    var requests: [SpeechRequest] = []
    var pauses = 0, resumes = 0, cancellations = 0
    var shouldFail = false
    func speak(_ request: SpeechRequest) throws {
        if shouldFail { throw ReaderError.invalid("synthetic failure") }
        requests.append(request); onEvent?(.started)
    }
    func pause() { pauses += 1 }
    func resume() throws { resumes += 1 }
    func cancel() { cancellations += 1 }
}

@MainActor final class SpeechControllerTests: XCTestCase {
    private var root: URL!
    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }
    private func context(text: String = "第一章 晨光\n你好，清晨。第二句。\n第二章 小路\n晚风吹来。\n第三章 回来\n故事结束。") throws -> (LibraryModel, BookRecord, BookDocument, BookStorage) {
        let storage = try BookStorage(root: root.appendingPathComponent("Library"))
        let input = root.appendingPathComponent("original.txt")
        try Data(text.utf8).write(to: input)
        let book = try BookImporter.importFile(input, storage: storage)
        var state = LibraryState(); state.books = [book]; try storage.saveLibrary(state)
        return (LibraryModel(root: storage.root), book, try storage.document(for: book.id), storage)
    }

    func testPauseResumeSeekChapterProgressAndSeparateReadingPosition() throws {
        let (library, book, doc, storage) = try context()
        let fake = FakeSpeechProvider()
        // The explicit fake is retained so test events pass through the real controller.
        let controller = SpeechController(provider: fake, managesAudio: false)
        controller.attach(library); controller.load(book, document: doc, storage: storage); controller.play()
        XCTAssertEqual(controller.status, .playing); XCTAssertEqual(fake.requests.count, 1)
        fake.onEvent?(.range(startUTF16: 3, length: 1))
        controller.pause()
        XCTAssertEqual(controller.status, .paused); XCTAssertEqual(fake.pauses, 1)
        XCTAssertEqual(library.record(book.id)?.listening.utf16Offset, 3)
        XCTAssertEqual(library.record(book.id)?.reading, ReadingAnchor())
        controller.play(); XCTAssertEqual(fake.resumes, 1)
        let oldEvent = fake.onEvent
        controller.skipChapter(1)
        XCTAssertEqual(controller.position.block, doc.chapters[1].firstBlock)
        oldEvent?(.finished) // A cancelled utterance cannot advance the new position.
        XCTAssertEqual(controller.position.block, doc.chapters[1].firstBlock)
        let expected = fake.requests.last!.chunk.endUTF16
        fake.onEvent?(.finished)
        XCTAssertGreaterThanOrEqual(controller.position.utf16Offset, expected)
        controller.pause()
        let reopened = try storage.loadLibrary()
        XCTAssertEqual(reopened.books[0].listening, controller.position)
    }

    func testVoiceSwitchRestartsAtLiveOffsetAndInvalidatesPreviousCallbacks() throws {
        let (library, book, doc, storage) = try context()
        let fake = FakeSpeechProvider()
        let controller = SpeechController(provider: fake, managesAudio: false)
        controller.attach(library); controller.load(book, document: doc, storage: storage); controller.play()
        fake.onEvent?(.voice("Previous voice"))
        fake.onEvent?(.range(startUTF16: 3, length: 1))
        let live = controller.position
        let previous = fake.onEvent

        var preferences = library.state.preferences
        preferences.voiceIdentifier = SuxinSpeechProvider.voiceID
        preferences.suxinRate = 1.4
        controller.updatePreferences(preferences)

        XCTAssertEqual(controller.status, .playing)
        XCTAssertEqual(fake.requests.last?.voiceID, SuxinSpeechProvider.voiceID)
        XCTAssertEqual(fake.requests.last?.rate, 1.4)
        XCTAssertEqual(fake.requests.last?.chunk.startUTF16, live.utf16Offset)
        XCTAssertEqual(try storage.loadLibrary().preferences.voiceIdentifier, SuxinSpeechProvider.voiceID)
        previous?(.voice("Previous voice")); previous?(.finished)
        XCTAssertEqual(controller.position, live)
        XCTAssertNil(controller.activeVoiceName)
        fake.onEvent?(.voice("Suxin"))
        XCTAssertEqual(controller.activeVoiceName, "Suxin")
    }

    func testVoiceSwitchWhilePausedWaitsAndResumesAtSavedOffset() throws {
        let (library, book, doc, storage) = try context()
        let fake = FakeSpeechProvider()
        let controller = SpeechController(provider: fake, managesAudio: false)
        controller.attach(library); controller.load(book, document: doc, storage: storage); controller.play()
        fake.onEvent?(.range(startUTF16: 4, length: 1))
        controller.pause()
        let live = controller.position
        var preferences = library.state.preferences
        preferences.voiceIdentifier = "explicit-system-voice"
        preferences.speechRate = 0.58
        controller.updatePreferences(preferences)
        XCTAssertEqual(controller.status, .paused)
        XCTAssertEqual(fake.requests.count, 1)
        XCTAssertEqual(controller.position, live)

        controller.play()
        XCTAssertEqual(fake.resumes, 0)
        XCTAssertEqual(fake.requests.last?.voiceID, "explicit-system-voice")
        XCTAssertEqual(fake.requests.last?.chunk.startUTF16, live.utf16Offset)
        XCTAssertEqual(fake.requests.last?.rate, 0.58)
    }

    func testUnavailableExplicitAppleVoiceReportsErrorWithoutStartingDefault() throws {
        let provider = AppleSpeechProvider()
        var events: [SpeechEvent] = []
        provider.onEvent = { events.append($0) }
        let text = "原创语音测试。"
        let chunk = SpeechChunk(text: text, startUTF16: 0, endUTF16: text.utf16.count)
        XCTAssertThrowsError(try provider.speak(SpeechRequest(stableID: "missing-voice", chunk: chunk,
                                                             voiceID: "ebook.test.missing.apple.voice", rate: 0.5)))
        XCTAssertTrue(events.isEmpty)
    }

    func testInterruptionOnlyResumesWhenPermittedAndRouteLossPauses() throws {
        let (library, book, doc, storage) = try context()
        let controller = SpeechController(provider: FakeSpeechProvider(), managesAudio: false)
        controller.attach(library); controller.load(book, document: doc, storage: storage); controller.play()
        controller.interruptionBegan(); XCTAssertEqual(controller.status, .paused)
        controller.interruptionEnded(shouldResume: false); XCTAssertEqual(controller.status, .paused)
        controller.play(); controller.interruptionBegan(); controller.interruptionEnded(shouldResume: true)
        XCTAssertEqual(controller.status, .playing)
        controller.headphonesDisconnected(); XCTAssertEqual(controller.status, .paused)
        controller.interruptionBegan(); controller.interruptionEnded(shouldResume: true)
        XCTAssertEqual(controller.status, .paused)
    }

    func testInterruptionCannotResumeOnSpeakerOrOverrideNewUserIntent() throws {
        let (library, book, doc, storage) = try context()
        let fake = FakeSpeechProvider()
        let player = SpeechController(provider: fake, managesAudio: false)
        player.attach(library); player.load(book, document: doc, storage: storage)

        player.play(); player.interruptionBegan()
        player.headphonesDisconnected()
        player.interruptionEnded(shouldResume: true)
        XCTAssertEqual(player.status, .paused)
        XCTAssertEqual(fake.requests.count, 1)

        player.play(); player.interruptionBegan()
        player.pause() // A remote pause while the call is in progress.
        player.interruptionEnded(shouldResume: true)
        XCTAssertEqual(player.status, .paused)

        player.play(); player.interruptionBegan()
        player.skipChapter(1)
        player.interruptionEnded(shouldResume: true)
        XCTAssertEqual(player.status, .paused)
        XCTAssertEqual(player.position.block, doc.chapters[1].firstBlock)

        let otherURL = root.appendingPathComponent("other.txt")
        try Data("另一册书。".utf8).write(to: otherURL)
        let other = try BookImporter.importFile(otherURL, storage: storage)
        player.play(); player.interruptionBegan()
        player.clearBook()
        player.load(other, document: try storage.document(for: other.id), storage: storage)
        player.interruptionEnded(shouldResume: true)
        XCTAssertEqual(player.book?.id, other.id)
        XCTAssertEqual(player.status, .paused)
        XCTAssertEqual(fake.requests.count, 4)
        XCTAssertEqual(fake.resumes, 0)
    }

    func testInterruptionRebuildsOnlyOnceFromLastConfirmedListeningPosition() throws {
        let (library, book, doc, storage) = try context()
        let fake = FakeSpeechProvider()
        let player = SpeechController(provider: fake, managesAudio: false)
        player.attach(library); player.load(book, document: doc, storage: storage)
        player.play()
        fake.onEvent?(.range(startUTF16: 3, length: 1))
        let live = player.position
        let old = fake.onEvent
        player.interruptionBegan()
        old?(.range(startUTF16: 5, length: 1)); old?(.finished); old?(.failed("stale"))
        XCTAssertNil(player.error)
        XCTAssertEqual(player.position, live)
        XCTAssertEqual(try storage.loadLibrary().books[0].listening, live)
        player.interruptionEnded(shouldResume: true)
        player.interruptionEnded(shouldResume: true)
        player.play() // A second play command must not resume an already active provider.
        XCTAssertEqual(player.status, .playing)
        XCTAssertEqual(fake.requests.count, 2)
        XCTAssertEqual(fake.requests.last?.chunk.startUTF16, live.utf16Offset)
        XCTAssertEqual(fake.resumes, 0)
    }

    func testUnreadableLookaheadFailsOnlyWhenPlaybackReachesThatBlock() throws {
        let (library, book, doc, storage) = try context(text: "第一章 黎明\n第二章 夜色")
        var damaged = doc
        XCTAssertEqual(damaged.blocks.count, 2)
        damaged.blocks[1].byteCount = -1
        var preferences = library.state.preferences
        preferences.voiceIdentifier = SuxinSpeechProvider.voiceID
        library.setPreferences(preferences)
        let fake = FakeSpeechProvider()
        let player = SpeechController(provider: fake, managesAudio: false)
        player.attach(library); player.load(book, document: damaged, storage: storage)
        player.play()
        XCTAssertEqual(player.status, .playing)
        XCTAssertNil(player.error)
        XCTAssertEqual(fake.requests.first?.chunk.text, "第一章 黎明")
        fake.onEvent?(.finished)
        XCTAssertEqual(player.status, .paused)
        XCTAssertNotNil(player.error)
        XCTAssertEqual(player.position, TextPosition(block: 1))
        XCTAssertEqual(fake.requests.count, 1)
    }

    func testSpeechSkipsImageRunsWithoutReadingTheirPlaceholderBytes() throws {
        let (library, book, doc, storage) = try context(text: "风吹过树梢。")
        var mixed = doc
        var illustration = doc.blocks[0]
        illustration.imagePath = "Images/0.png"
        illustration.byteCount = -1 // Any attempt to read as text would throw.
        mixed.blocks = Array(repeating: illustration, count: 1_024)
        XCTAssertNil(mixed.nextTextBlock(from: 0))
        var text = doc.blocks[0]
        text.id = mixed.blocks.count
        mixed.blocks.append(text)
        XCTAssertEqual(mixed.nextTextBlock(from: 0), text.id)
        let fake = FakeSpeechProvider()
        let player = SpeechController(provider: fake, managesAudio: false)
        player.attach(library); player.load(book, document: mixed, storage: storage)
        player.play()
        XCTAssertEqual(player.position.block, text.id)
        XCTAssertNil(player.error)
        XCTAssertEqual(fake.requests.first?.chunk.text, "风吹过树梢。")
        player.skipParagraph(-1)
        XCTAssertNil(player.error)
        player.stop()
    }

    func testEndOfBookReleasesAudioAndIgnoresLateEvents() throws {
        let (library, book, doc, storage) = try context(text: "溪水逐渐远去。")
        let fake = FakeSpeechProvider()
        let player = SpeechController(provider: fake, managesAudio: false)
        player.attach(library); player.load(book, document: doc, storage: storage)
        player.play()
        let old = fake.onEvent, before = fake.cancellations
        old?(.finished)
        XCTAssertEqual(fake.cancellations, before + 1)
        old?(.range(startUTF16: 1, length: 0)); old?(.cancelled)
        XCTAssertEqual(player.status, .stopped)
        XCTAssertEqual(player.position.utf16Offset, doc.blocks[0].utf16Count)
        XCTAssertEqual(try storage.loadLibrary().books[0].listening, player.position)
    }

    func testFailureAndRateChangeDoNotDiscardSavedListeningPosition() throws {
        let (library, book, doc, storage) = try context()
        let fake = FakeSpeechProvider()
        let player = SpeechController(provider: fake, managesAudio: false)
        player.attach(library); player.load(book, document: doc, storage: storage)
        player.seek(TextPosition(block: 1, utf16Offset: 3))
        fake.shouldFail = true; player.play()
        XCTAssertNotNil(player.error); XCTAssertEqual(player.status, .paused)
        XCTAssertEqual(library.record(book.id)?.listening, TextPosition(block: 1, utf16Offset: 3))
        fake.shouldFail = false
        var preferences = library.state.preferences; preferences.speechRate = 0.6
        library.setPreferences(preferences); player.play()
        XCTAssertEqual(fake.requests.last?.rate, 0.6)
    }

    func testSuxinRateLookaheadAndCancelledSameBlockEventsDoNotMoveNewPosition() throws {
        let (library, book, doc, storage) = try context(text: String(repeating: "清晨的风吹过石桥，她把书轻轻合上。", count: 45))
        var preferences = library.state.preferences
        preferences.voiceIdentifier = SuxinSpeechProvider.voiceID; preferences.suxinRate = 1.5
        library.setPreferences(preferences)
        let fake = FakeSpeechProvider()
        let controller = SpeechController(provider: fake, managesAudio: false)
        controller.attach(library); controller.load(book, document: doc, storage: storage); controller.play()
        XCTAssertEqual(fake.requests.first?.rate, 1.5)
        XCTAssertLessThanOrEqual(fake.requests[0].chunk.text.utf16.count, 240)
        let old = fake.onEvent
        fake.onEvent?(.finished)
        let next = controller.position
        old?(.range(startUTF16: 1, length: 1)); old?(.failed("stale failure"))
        XCTAssertEqual(controller.position, next); XCTAssertNil(controller.error)
        controller.pause()
        XCTAssertEqual(library.record(book.id)?.reading, ReadingAnchor())
        XCTAssertEqual(try storage.loadLibrary().preferences.suxinRate, 1.5)
    }

    func testCorruptLibraryBlocksWritesRatherThanReplacingExistingState() throws {
        let storage = try BookStorage(root: root.appendingPathComponent("corrupt"))
        let url = storage.root.appendingPathComponent("library.json")
        let original = Data("original corrupt state retained for recovery".utf8)
        try original.write(to: url)
        let library = LibraryModel(root: storage.root)
        XCTAssertTrue(library.persistenceBlocked); XCTAssertNotNil(library.error)
        library.setPreferences(ReaderPreferences()); library.persist()
        XCTAssertEqual(try Data(contentsOf: url), original)
    }

    func testParagraphSeekWorksWithinABlockAndAcrossChapterBoundaries() throws {
        let (library, book, doc, storage) = try context()
        let controller = SpeechController(provider: FakeSpeechProvider(), managesAudio: false)
        controller.attach(library); controller.load(book, document: doc, storage: storage)
        controller.skipParagraph(1)
        XCTAssertEqual(controller.position.block, 0); XCTAssertGreaterThan(controller.position.utf16Offset, 0)
        controller.skipParagraph(-1); XCTAssertEqual(controller.position, TextPosition())
        controller.skipParagraph(1); controller.skipParagraph(1)
        XCTAssertEqual(controller.position.block, doc.chapters[1].firstBlock)
        controller.skipParagraph(-1)
        XCTAssertEqual(controller.position.block, 0); XCTAssertGreaterThan(controller.position.utf16Offset, 0)
    }

    func testPreviousParagraphSkipsTrailingBlockSeparators() throws {
        let text = "第一章 测试\n" + String(repeating: String(repeating: "甲", count: 57) + "。\n", count: 60)
        let (library, book, doc, storage) = try context(text: text)
        XCTAssertGreaterThan(doc.blocks.count, 1)
        let first = try storage.text(for: doc.blocks[0], book: book.id)
        XCTAssertTrue(first.hasSuffix("\n\n"))
        let controller = SpeechController(provider: FakeSpeechProvider(), managesAudio: false)
        controller.attach(library); controller.load(book, document: doc, storage: storage)
        controller.seek(TextPosition(block: 1)); controller.skipParagraph(-1)
        XCTAssertEqual(controller.position.block, 0)
        XCTAssertLessThan(controller.position.utf16Offset, first.utf16.count - 2)
        controller.play(); XCTAssertEqual(controller.position.block, 0)
    }

    func testParagraphSeekSkipsEPUBIllustrationsInBothDirections() throws {
        let storage = try BookStorage(root: root.appendingPathComponent("illustrated"))
        let fixture = try XCTUnwrap(Bundle(for: Self.self).resourceURL).appendingPathComponent("Fixtures/synthetic.epub")
        let book = try BookImporter.importFile(fixture, storage: storage)
        let doc = try storage.document(for: book.id)
        var state = LibraryState(); state.books = [book]; try storage.saveLibrary(state)
        let library = LibraryModel(root: storage.root)
        let controller = SpeechController(provider: FakeSpeechProvider(), managesAudio: false)
        controller.attach(library); controller.load(book, document: doc, storage: storage)
        let image = try XCTUnwrap(doc.blocks.firstIndex { $0.imagePath != nil })
        controller.seek(TextPosition(block: image + 1)); controller.skipParagraph(-1)
        XCTAssertLessThan(controller.position.block, image)
        let beforeImage = controller.position.block
        controller.seek(TextPosition(block: beforeImage, utf16Offset: doc.blocks[beforeImage].utf16Count))
        controller.skipParagraph(1)
        XCTAssertGreaterThan(controller.position.block, image)
    }

    func testActualAppleSynthesizerCallbacksWhenSimulatorHasVoiceAssets() async throws {
        let catalog = AVSpeechSynthesisVoice.speechVoices()
        guard catalog.contains(where: { $0.language.hasPrefix("zh") }) else {
            throw XCTSkip("This simulator has no installed Mandarin voice; real speech remains a device check.")
        }
        let voice = try XCTUnwrap(AVSpeechSynthesisVoice(language: "zh-CN"))
        @MainActor func probe(_ attempt: Int) async throws -> Bool {
            let provider = AppleSpeechProvider()
            // A standalone waiter records an incomplete attempt without having
            // XCTestCase declare failure before the one permitted retry.
            let finished = XCTestExpectation(description: "real Apple speech finished: attempt \(attempt)")
            var sawRange = false, eventKinds: [String] = [], actualVoiceName: String?
            var waitStatus = "NOT_WAITED", contractSatisfied = false
            defer {
                provider.cancel()
                let record: [String: Any] = ["phase": "verification", "attempt": attempt,
                    "wait_result": waitStatus, "callback_contract_satisfied": contractSatisfied, "range_observed": sawRange,
                    "range_status": sawRange ? "OBSERVED" : "NOT_OBSERVED", "events": eventKinds,
                    "voice_matches": actualVoiceName == voice.name, "voice_id": voice.identifier,
                    "language": voice.language, "voice_catalog_count": catalog.count]
                if let data = try? JSONSerialization.data(withJSONObject: record, options: [.sortedKeys]),
                   let json = String(data: data, encoding: .utf8) { print("S02B_APPLE_PROBE " + json) }
            }
            provider.onEvent = { event in
                switch event {
                case .voice(let name): actualVoiceName = name
                case .started: eventKinds.append("started")
                case .range: eventKinds.append("range"); sawRange = true
                case .finished: eventKinds.append("finished"); finished.fulfill()
                case .cancelled: eventKinds.append("cancelled")
                case .failed: eventKinds.append("failed")
                default: break
                }
            }
            let text = "这是一段原创朗读测试。"
            let chunk = SpeechChunk(text: text, startUTF16: 0, endUTF16: text.utf16.count)
            try provider.speak(SpeechRequest(stableID: "synthetic-real-speech-\(attempt)", chunk: chunk,
                                             voiceID: voice.identifier, rate: 0.5))
            let waited = await XCTWaiter.fulfillment(of: [finished], timeout: 30)
            waitStatus = String(describing: waited)
            contractSatisfied = waited == .completed && eventKinds.contains("started")
                && eventKinds.contains("finished") && sawRange && actualVoiceName == voice.name
                && !eventKinds.contains("failed") && !eventKinds.contains("cancelled")
            return contractSatisfied
        }
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try AVAudioSession.sharedInstance().setActive(true)
        defer { try? AVAudioSession.sharedInstance().setActive(false) }
        // The first utterance is already a formal genuine probe. Retry only
        // when that complete contract is missing; never combine callbacks from
        // separate attempts or require a second invocation after a real pass.
        var verified = false
        for attempt in 1...2 {
            if try await probe(attempt) { verified = true; break }
        }
        XCTAssertTrue(verified, "One actual attempt must deliver the selected voice, started, range and finished callbacks")
    }
}
