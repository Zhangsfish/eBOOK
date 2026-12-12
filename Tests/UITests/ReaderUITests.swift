import XCTest

final class ReaderUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }
    private func launch(_ fixture: String, reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--test-import", fixture, "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        if reset { app.launchArguments.append("--reset-library") }
        app.launch()
        return app
    }
    private func open(_ app: XCUIApplication, title: String) {
        let book = app.buttons["library.book.\(title)"]
        XCTAssertTrue(book.waitForExistence(timeout: 180))
        book.tap()
        XCTAssertTrue(app.tables["reader.table"].waitForExistence(timeout: 20))
    }
    private func snapshot(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot()); attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }

    private func assertSpeechPanelHidden(_ app: XCUIApplication) {
        // A tap can finish before the native sheet's dismissal animation ends.
        // Require actual disappearance, with a bounded wait on both OS versions.
        let hidden = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"),
                                               object: app.buttons["speech.play"])
        XCTAssertEqual(XCTWaiter.wait(for: [hidden], timeout: 10), .completed,
                       "Speech controls must disappear after closing the panel")
    }

    private func assertImmersive(_ app: XCUIApplication) {
        let entry = app.buttons["reader.controls"]
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            entry.exists && entry.isHittable
        }, object: entry)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
        for identifier in ["reader.back", "reader.speech", "reader.toc", "reader.settings", "reader.controls.dismiss", "speech.play"] {
            XCTAssertFalse(app.buttons[identifier].exists, "Hidden reading control: \(identifier)")
        }
        XCTAssertFalse(app.sliders["reader.seek"].exists)
        XCTAssertFalse(app.staticTexts["reader.progress"].exists)
        XCTAssertEqual(app.navigationBars.count, 0, "The reader has no permanent navigation bar")
        XCTAssertGreaterThanOrEqual(entry.frame.width, 44)
        XCTAssertGreaterThanOrEqual(entry.frame.height, 44)
    }

    private func showControls(_ app: XCUIApplication) {
        let entry = app.buttons["reader.controls"]
        XCTAssertTrue(entry.waitForExistence(timeout: 10)); entry.tap()
        XCTAssertTrue(app.buttons["reader.controls.dismiss"].waitForExistence(timeout: 10))
    }

    private func hideControls(_ app: XCUIApplication) {
        app.buttons["reader.controls.dismiss"].tap()
        assertImmersive(app)
    }

    private func longBookBlock(from anchor: String) -> Int {
        let digits = anchor.components(separatedBy: "/")[0].filter(\.isNumber)
        guard let block = Int(digits), block > 0 else {
            XCTFail("Missing live reading anchor: \(anchor)"); return 0
        }
        return block - 1
    }

    private func assertLongBookTOCTracksReading(_ app: XCUIApplication, snapshotName: String) {
        // The original 625-chapter fixture has three bounded blocks per chapter.
        // Read the live anchor, rather than assuming a previous navigation target.
        let anchor = app.staticTexts["reader.anchor"].label
        let block = longBookBlock(from: anchor)
        app.buttons["reader.toc"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertNotEqual(search.value as? String, "624", "Opening the TOC clears the previous search")
        let current = app.buttons["toc.entry.\(block / 3)"]
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            current.exists && current.isHittable && current.isSelected
        }, object: current)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 15), .completed,
                       "Current chapter must be visible and selected without scrolling the TOC")
        XCTAssertEqual(current.value as? String, "当前阅读章节")
        snapshot(snapshotName, app)
        app.buttons["完成"].tap()
        assertImmersive(app)
        showControls(app)
        XCTAssertEqual(app.staticTexts["reader.anchor"].label, anchor, "Opening the TOC must not move the reader")
    }

    private func jumpLongBook(_ app: XCUIApplication, to chapter: Int) {
        app.buttons["reader.toc"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap(); search.typeText(String(chapter))
        let entry = app.buttons["toc.entry.\(chapter - 1)"]
        XCTAssertTrue(entry.waitForExistence(timeout: 10)); entry.tap()
        assertImmersive(app)
        showControls(app)
    }

    func testTOCReopensAtLiveChapterAfterScrollingSearchAndRelaunch() throws {
        let app = launch("synthetic_long_gb18030.txt")
        open(app, title: "synthetic_long_gb18030")
        showControls(app)
        jumpLongBook(app, to: 500)
        let previousChapter = longBookBlock(from: app.staticTexts["reader.anchor"].label) / 3
        var currentChapter = previousChapter
        // Cross an actual chapter boundary by reading, independently of the
        // last TOC selection. Bound the gesture count on both simulator sizes.
        for _ in 0..<4 {
            hideControls(app)
            for _ in 0..<8 { app.tables["reader.table"].swipeUp() }
            showControls(app)
            currentChapter = longBookBlock(from: app.staticTexts["reader.anchor"].label) / 3
            if currentChapter > previousChapter { break }
        }
        XCTAssertGreaterThan(currentChapter, previousChapter)
        assertLongBookTOCTracksReading(app, snapshotName: "toc-follows-manual-reading")
        jumpLongBook(app, to: 624)
        XCTAssertEqual(longBookBlock(from: app.staticTexts["reader.anchor"].label), 1869)
        assertLongBookTOCTracksReading(app, snapshotName: "toc-current-chapter-624")
        let saved = app.staticTexts["reader.anchor"].label
        app.terminate()
        let reopened = launch("synthetic_long_gb18030.txt", reset: false)
        open(reopened, title: "synthetic_long_gb18030")
        showControls(reopened)
        XCTAssertEqual(reopened.staticTexts["reader.anchor"].label, saved)
        assertLongBookTOCTracksReading(reopened, snapshotName: "toc-follows-restored-reading")
    }

    func testLongBookIncrementalScrollingChapterNavigationTypographyAndRelaunch() throws {
        let app = launch("synthetic_long_gb18030.txt")
        open(app, title: "synthetic_long_gb18030")
        let table = app.tables["reader.table"]
        assertImmersive(app)
        showControls(app)
        XCTAssertTrue(app.staticTexts["reader.anchor"].waitForExistence(timeout: 10))
        let beginning = app.staticTexts["reader.anchor"].label
        hideControls(app)
        for _ in 0..<42 { table.swipeUp() }
        assertImmersive(app) // Scrolling must not reveal the panel.
        snapshot("long-book-warm", app)
        showControls(app)
        XCTAssertNotEqual(app.staticTexts["reader.anchor"].label, beginning)
        app.buttons["reader.toc"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10)); search.tap(); search.typeText("624")
        let chapter = app.buttons["toc.entry.623"]
        XCTAssertTrue(chapter.waitForExistence(timeout: 10)); chapter.tap()
        XCTAssertTrue(table.waitForExistence(timeout: 10))
        assertImmersive(app)
        showControls(app)
        let anchor = app.staticTexts["reader.anchor"].label
        XCTAssertNotEqual(anchor, beginning)
        XCTAssertEqual(anchor.components(separatedBy: "/")[0].filter(\.isNumber), "1870")
        app.buttons["reader.settings"].tap()
        let font = app.sliders["settings.font"]
        XCTAssertTrue(font.waitForExistence(timeout: 10)); font.adjust(toNormalizedSliderPosition: 0.65)
        app.buttons["夜间"].tap(); app.buttons["完成"].tap()
        assertImmersive(app)
        snapshot("long-book-dark", app)
        showControls(app)
        let saved = app.staticTexts["reader.anchor"].label
        XCTAssertEqual(saved, anchor, "Typography changes must retain the absolute reading block")
        app.terminate()
        let reopened = launch("synthetic_long_gb18030.txt", reset: false)
        open(reopened, title: "synthetic_long_gb18030")
        assertImmersive(reopened)
        showControls(reopened)
        XCTAssertEqual(reopened.staticTexts["reader.anchor"].label, saved)
        reopened.buttons["reader.settings"].tap()
        XCTAssertTrue(reopened.buttons["夜间"].isSelected)
        reopened.buttons["完成"].tap()
        assertImmersive(reopened)
        snapshot("long-book-restored", reopened)
    }

    func testHTMLVoidEPUBImportsReadsAndRestoresChapterNavigation() throws {
        let app = launch("compat_void.epub")
        open(app, title: "合成的清晨")
        let first = app.tables["reader.table"].staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "换行前")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        XCTAssertTrue(first.label.contains("换行后。"))
        snapshot("original-html-void-reader", app)
        showControls(app); app.buttons["reader.toc"].tap()
        let next = app.buttons["toc.entry.1"]
        XCTAssertTrue(next.waitForExistence(timeout: 10)); next.tap()
        let last = app.tables["reader.table"].staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "风从窗边经过。测试结束。")).firstMatch
        XCTAssertTrue(last.waitForExistence(timeout: 10)); XCTAssertTrue(last.isHittable)
        snapshot("original-html-void-second-chapter", app)
        app.terminate()
        let restored = launch("compat_void.epub", reset: false)
        open(restored, title: "合成的清晨")
        showControls(restored); restored.buttons["reader.toc"].tap()
        let selected = restored.buttons["toc.entry.1"]
        XCTAssertTrue(selected.waitForExistence(timeout: 10)); XCTAssertTrue(selected.isSelected)
    }

    func testEPUBTOCImageAndReaderControls() throws {
        let app = launch("synthetic.epub")
        open(app, title: "合成的清晨")
        assertImmersive(app)
        let table = app.tables["reader.table"]
        let viewport = table.frame
        table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        assertImmersive(app) // Only the deliberate ellipsis entry opens controls.
        snapshot("epub-reader", app)
        showControls(app)
        XCTAssertEqual(table.frame, viewport, "Showing controls must not resize the text viewport")
        app.buttons["reader.toc"].tap()
        let chapter = app.buttons["toc.entry.2"]
        XCTAssertTrue(chapter.waitForExistence(timeout: 10)); chapter.tap()
        XCTAssertTrue(app.tables["reader.table"].waitForExistence(timeout: 10))
        assertImmersive(app)
        showControls(app)
        let anchor = app.staticTexts["reader.anchor"].label
        XCTAssertEqual(app.staticTexts["reader.chapter"].label, "回声")
        XCTAssertEqual(app.staticTexts["reader.progress"].label, "100%")
        hideControls(app)
        showControls(app)
        XCTAssertEqual(app.staticTexts["reader.anchor"].label, anchor)
        snapshot("reading-controls-expanded", app)
        app.buttons["reader.speech"].tap()
        XCTAssertTrue(app.buttons["speech.play"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["下一章"].exists)
        XCTAssertTrue(app.buttons["从当前阅读位置开始朗读"].exists)
        snapshot("speech-controls-expanded", app)
        app.buttons["speech.dismiss"].tap()
        assertSpeechPanelHidden(app)
        assertImmersive(app)
        showControls(app)
        XCTAssertEqual(app.staticTexts["reader.anchor"].label, anchor)
        app.buttons["reader.speech"].tap()
        XCTAssertTrue(app.buttons["speech.play"].waitForExistence(timeout: 10))
        app.buttons["speech.dismiss"].tap()
        assertSpeechPanelHidden(app)
        assertImmersive(app)
        snapshot("epub-reader-speech-hidden", app)
        for (theme, name) in [("明亮", "light"), ("护眼", "warm"), ("夜间", "dark")] {
            showControls(app)
            app.buttons["reader.settings"].tap()
            XCTAssertTrue(app.buttons[theme].waitForExistence(timeout: 10)); app.buttons[theme].tap()
            app.buttons["完成"].tap()
            assertImmersive(app)
            XCTAssertEqual(table.frame, viewport)
            snapshot("immersive-\(name)", app)
        }
        showControls(app)
        app.buttons["reader.back"].tap()
        XCTAssertTrue(app.buttons["library.book.合成的清晨"].waitForExistence(timeout: 10))
    }

    func testRecentBookAndDirectVoiceSettingsKeepQuietReader() {
        let app = launch("synthetic.epub")
        open(app, title: "合成的清晨")
        showControls(app)
        XCTAssertTrue(app.staticTexts["reader.chapter"].waitForExistence(timeout: 10))
        app.buttons["reader.speech"].tap()
        let shortcut = app.buttons["speech.settings"]
        XCTAssertTrue(shortcut.waitForExistence(timeout: 10))
        if !shortcut.isHittable { app.buttons["speech.play"].swipeUp() }
        shortcut.tap()
        XCTAssertTrue(app.buttons["settings.voice"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.sliders["settings.font"].exists)
        app.buttons["完成"].tap()
        XCTAssertTrue(app.buttons["speech.dismiss"].waitForExistence(timeout: 10))
        app.buttons["speech.dismiss"].tap()
        assertImmersive(app)
        showControls(app); app.buttons["reader.back"].tap()
        let book = app.buttons["library.book.合成的清晨"]
        XCTAssertTrue(book.waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(identifier: "library.book.合成的清晨").count, 1)
        XCTAssertTrue(book.label.contains("继续阅读"), book.label)
        snapshot("recent-book", app)
        app.terminate()
        let restored = launch("synthetic.epub", reset: false)
        let recent = restored.buttons["library.book.合成的清晨"]
        XCTAssertTrue(recent.waitForExistence(timeout: 20))
        XCTAssertTrue(recent.label.contains("继续阅读"), recent.label)
        recent.tap()
        assertImmersive(restored)
    }

    func testSystemDocumentPickerPresentsAndCanCancel() throws {
        let app = launch("sample_utf8.txt")
        let button = app.buttons["library.import"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 180)); button.tap()
        let cancel = app.buttons.matching(NSPredicate(format: "label == '取消' OR label == 'Cancel'")).firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 20)); cancel.tap()
        XCTAssertTrue(button.waitForExistence(timeout: 10))
    }

    func testSuxinVoiceAndSeparateRatePersistWhileQuietReaderRemains() throws {
        let app = launch("synthetic.epub")
        XCTAssertFalse(app.staticTexts["书籍保存在本机，仅导入你有权使用的文件。"].exists)
        open(app, title: "合成的清晨")
        showControls(app); app.buttons["reader.settings"].tap()
        let voice = app.buttons["settings.voice"]
        XCTAssertTrue(voice.waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "手机上合成中文")).firstMatch.exists)
        snapshot("clean-reading-settings", app)
        voice.tap()
        let suxin = app.buttons["苏心"]
        XCTAssertTrue(suxin.waitForExistence(timeout: 10)); suxin.tap()
        let rate = app.sliders["settings.suxinRate"]
        XCTAssertTrue(rate.waitForExistence(timeout: 10)); rate.adjust(toNormalizedSliderPosition: 2.0 / 3.0)
        let saved = rate.value as? String
        app.buttons["完成"].tap(); assertImmersive(app)
        app.terminate()
        let reopened = launch("synthetic.epub", reset: false)
        open(reopened, title: "合成的清晨"); showControls(reopened)
        reopened.buttons["reader.settings"].tap()
        XCTAssertTrue(reopened.sliders["settings.suxinRate"].waitForExistence(timeout: 10))
        XCTAssertEqual(reopened.sliders["settings.suxinRate"].value as? String, saved)
        reopened.buttons["完成"].tap(); assertImmersive(reopened)
    }

    func testVoiceControlsSwitchWhilePlaybackRemainsActive() throws {
        // Pure Mandarin remains in real playback while both sheets are open.
        // The separate large import fixture has six-digit record IDs which
        // correctly route those unsupported spans to Apple system speech.
        let app = launch("speech_mandarin.txt")
        defer { app.terminate() }
        open(app, title: "speech_mandarin")
        showControls(app)
        let readingAnchor = app.staticTexts["reader.anchor"].label
        app.buttons["reader.settings"].tap()

        func makeHittable(_ element: XCUIElement) {
            XCTAssertTrue(element.waitForExistence(timeout: 15))
            for _ in 0..<4 {
                if element.isHittable { break }
                // Scroll inside Form content, away from the sheet drag handle
                // and toolbar. Upward drags cannot dismiss the sheet downward.
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            }
            XCTAssertTrue(element.isHittable)
        }
        func chooseVoice(_ label: String) {
            let picker = app.buttons["settings.voice"]
            makeHittable(picker)
            // Query the screen once before the menu. Repeated app-frame AX
            // requests can consume several seconds while real audio plays.
            let appFrame = app.frame
            picker.tap()
            let options = app.buttons.matching(NSPredicate(format: "label == %@", label))
            let option = options.firstMatch
            XCTAssertTrue(option.waitForExistence(timeout: 10))
            var lastFrame: CGRect?, stableSince: Date?
            var polls = 0, candidateCount = 0
            var lastReason = "not_polled", candidateEvidence: [[String: Any]] = []
            func sameRow(_ lhs: CGRect, _ rhs: CGRect) -> Bool {
                abs(lhs.minX - rhs.minX) <= 1 && abs(lhs.minY - rhs.minY) <= 1
                    && abs(lhs.width - rhs.width) <= 1 && abs(lhs.height - rhs.height) <= 1
            }
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                // Off-screen AX entries and the picker itself are not targets.
                // Accept only one distinct valid on-screen row, never guess.
                polls += 1
                let candidates = options.allElementsBoundByIndex
                candidateCount = candidates.count; candidateEvidence = []
                guard candidates.count <= 64 else {
                    lastFrame = nil; stableSince = nil; lastReason = "candidate_limit"; return false
                }
                var frames: [CGRect] = []
                for (index, candidate) in candidates.enumerated() {
                    // Each attribute is sampled once per poll; no debug tree,
                    // book contents or device identifiers enter diagnostics.
                    let enabled = candidate.isEnabled
                    let isPicker = candidate.identifier == "settings.voice"
                    let frame = candidate.frame
                    let numeric = [Double(frame.minX), Double(frame.minY), Double(frame.width), Double(frame.height)]
                    let finite = numeric.allSatisfy(\.isFinite)
                    let inside = finite && !frame.isNull && !frame.isInfinite && appFrame.contains(frame)
                    let reason: String
                    if !enabled { reason = "disabled" }
                    else if isPicker { reason = "picker" }
                    else if !finite { reason = "non_finite" }
                    else if frame.width <= 10 || frame.height <= 10 { reason = "too_small" }
                    else if !inside { reason = "outside_screen" }
                    else { reason = "valid" }
                    if index < 8 {
                        var row: [String: Any] = ["index": index, "enabled": enabled, "is_picker": isPicker,
                                                  "frame_finite": finite, "inside_screen": inside, "reason": reason]
                        if finite { row["frame"] = numeric }
                        candidateEvidence.append(row)
                    }
                    guard reason == "valid" else { continue }
                    if !frames.contains(where: { sameRow($0, frame) }) { frames.append(frame) }
                }
                guard frames.count == 1, let frame = frames.first else {
                    lastFrame = nil; stableSince = nil
                    lastReason = frames.isEmpty ? "no_visible_row" : "ambiguous_visible_rows"; return false
                }
                if lastFrame.map({ sameRow($0, frame) }) != true {
                    lastFrame = frame; stableSince = Date(); lastReason = "row_not_yet_stable"; return false
                }
                lastFrame = frame; lastReason = "stable_row"
                return stableSince.map { Date().timeIntervalSince($0) >= 0.25 } ?? false
            }, object: option)
            // Logs show individual AX polls taking up to six seconds. Keep a
            // bounded budget that permits multiple actual observations.
            let readiness = XCTWaiter.wait(for: [ready], timeout: 45)
            // isHittable/element.tap can share iOS26's invalid AX activation
            // point. Use only the exact row's verified, stable on-screen frame.
            guard readiness == .completed, let frame = lastFrame else {
                let evidence: [String: Any] = ["target": label == "苏心" ? "suxin" : "default",
                    "polls": polls, "candidate_count": candidateCount, "reason": lastReason,
                    "screen": [Double(appFrame.minX), Double(appFrame.minY), Double(appFrame.width), Double(appFrame.height)],
                    "candidates": candidateEvidence]
                if let data = try? JSONSerialization.data(withJSONObject: evidence, options: [.sortedKeys]),
                   let json = String(data: data, encoding: .utf8) { print("S02B_VOICE_MENU_PROBE " + json) }
                return XCTFail("The exact voice option must settle in one verified on-screen menu row")
            }
            app.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX - appFrame.minX, dy: frame.midY - appFrame.minY)).tap()
            let selected = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                guard picker.exists else { return false }
                let selection = picker.label + " " + (picker.value as? String ?? "")
                let rate = app.sliders[label == "苏心" ? "settings.suxinRate" : "settings.speechRate"]
                return selection.contains(label) && rate.exists
            }, object: picker)
            XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 12), .completed,
                           "The picker must report the requested selection after its menu closes")
        }
        func showPlayback() {
            let done = app.buttons["完成"]
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in done.exists && done.isHittable }, object: done)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
            done.tap()
            assertImmersive(app); showControls(app)
            app.buttons["reader.speech"].tap()
            makeHittable(app.buttons["speech.play"])
        }
        func showPreferencesWhilePlaying() {
            app.buttons["speech.dismiss"].tap()
            assertSpeechPanelHidden(app); assertImmersive(app); showControls(app)
            XCTAssertEqual(app.staticTexts["reader.anchor"].label, readingAnchor,
                           "Changing voices must not move the separate reading anchor")
            app.buttons["reader.settings"].tap()
        }
        func waitForPlayingVoice(suxin: Bool) {
            let status = app.descendants(matching: .any).matching(identifier: "speech.status").firstMatch
            let voice = app.staticTexts["speech.activeVoice"]
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                guard status.exists, status.label.contains("正在朗读"), voice.exists else { return false }
                return voice.label.contains("苏心") == suxin && !voice.label.isEmpty
            }, object: voice)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 60), .completed,
                           "Real provider start/voice reporting must reflect the current selection")
            XCTAssertEqual(app.buttons["speech.play"].label, "暂停")
            if suxin {
                XCTAssertFalse(app.staticTexts["speech.notice"].exists,
                               "This original Mandarin span must use Suxin without a fallback notice")
            }
        }

        chooseVoice("苏心")
        XCTAssertTrue(app.sliders["settings.suxinRate"].waitForExistence(timeout: 10))
        showPlayback()
        let playbackStarted = Date()
        app.buttons["speech.play"].tap()
        waitForPlayingVoice(suxin: true)

        showPreferencesWhilePlaying()
        chooseVoice("默认语音")
        let appleRate = app.sliders["settings.speechRate"]
        makeHittable(appleRate)
        appleRate.adjust(toNormalizedSliderPosition: 0.5)
        showPlayback()
        waitForPlayingVoice(suxin: false)

        showPreferencesWhilePlaying()
        chooseVoice("苏心")
        let suxinRate = app.sliders["settings.suxinRate"]
        makeHittable(suxinRate)
        suxinRate.adjust(toNormalizedSliderPosition: 0.6)
        showPlayback()
        waitForPlayingVoice(suxin: true)
        snapshot("voice-switched-during-real-playback", app)
        app.buttons["speech.play"].tap()
        let paused = app.descendants(matching: .any).matching(identifier: "speech.status").firstMatch
        let stopped = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "已暂停"), object: paused)
        XCTAssertEqual(XCTWaiter.wait(for: [stopped], timeout: 10), .completed)
        let observation: [String: Any] = ["playback_seconds": Date().timeIntervalSince(playbackStarted),
            "voice_switches": 2, "rate_changes": 2, "physical_audio_quality": "NOT_VERIFIED"]
        let data = try JSONSerialization.data(withJSONObject: observation, options: [.sortedKeys])
        print("S02B_VOICE_UI " + String(decoding: data, as: UTF8.self))
    }

    private func chooseExternalBook(_ filename: String, expectedTitle: String, in app: XCUIApplication) {
        let button = app.buttons["library.import"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 30)); button.tap()
        let name = (filename as NSString).deletingPathExtension
        let file = app.staticTexts.matching(NSPredicate(format: "label == %@ OR label == %@", name, filename)).firstMatch
        let sourceFolder = "eBOOK Import Test"
        // iOS18 uses a generic navigation-bar identifier and exposes the
        // directory title as a menu button, e.g. "eBOOK, 操作菜单".
        let sourceTitle = app.navigationBars.buttons.matching(NSPredicate(
            format: "label == %@ OR label BEGINSWITH %@", sourceFolder, sourceFolder + ","
        )).firstMatch
        func atExternalSource() -> Bool { app.navigationBars[sourceFolder].exists || sourceTitle.exists }
        if !atExternalSource() {
            let browse = app.tabBars["DOC.browsingModeTabBar"].buttons.matching(
                NSPredicate(format: "label == '浏览' OR label == 'Browse'")
            ).firstMatch
            XCTAssertTrue(browse.waitForExistence(timeout: 30)); browse.tap()
            let folder = app.staticTexts[sourceFolder].firstMatch
            if !folder.waitForExistence(timeout: 2) {
                let backToPhone = app.navigationBars.buttons.matching(NSPredicate(format:
                    "label == 'On My iPhone' OR label == '我的iPhone' OR label == '我的 iPhone' OR label == '在我的 iPhone 上'"
                )).firstMatch
                if backToPhone.waitForExistence(timeout: 5) { backToPhone.tap() }
            }
            if !folder.waitForExistence(timeout: 2) {
                let phone = app.staticTexts.matching(NSPredicate(format:
                    "label == 'On My iPhone' OR label == '我的iPhone' OR label == '我的 iPhone' OR label == '在我的 iPhone 上'"
                )).firstMatch
                if !phone.waitForExistence(timeout: 20) { print("S00_LOCATIONS_TREE \(app.debugDescription)") }
                XCTAssertTrue(phone.waitForExistence(timeout: 10)); phone.tap()
            }
            XCTAssertTrue(folder.waitForExistence(timeout: 20))
            let folderCell = app.collectionViews["File View"].cells.containing(.staticText, identifier: sourceFolder).firstMatch
            XCTAssertTrue(folderCell.waitForExistence(timeout: 10)); folderCell.tap()
        }
        let inSource = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in atExternalSource() }, object: app)
        XCTAssertEqual(XCTWaiter.wait(for: [inSource], timeout: 10), .completed,
                       "Select original files from the external system provider")
        do {
            // Both runtimes expose icon previews separately from filename
            // activation. Use the same native List mode on 18.5 and26.5.
            let more: XCUIElement
            if #available(iOS 26.0, *) { more = app.buttons["OverflowBarButtonItem"] }
            else { more = app.buttons.matching(NSPredicate(format: "label == '更多' OR label == 'More'")).firstMatch }
            XCTAssertTrue(more.waitForExistence(timeout: 10)); more.tap()
            let list = app.buttons.matching(NSPredicate(format: "label == '列表' OR label == 'List'")).firstMatch
            if !list.waitForExistence(timeout: 10) { print("S00_PICKER_VIEW_MENU \(app.debugDescription)") }
            XCTAssertTrue(list.waitForExistence(timeout: 2)); list.tap()
        }
        snapshot("system-picker-\(name)", app)
        if !file.waitForExistence(timeout: 10) { print("S00_PICKER_TREE \(app.debugDescription)") }
        XCTAssertTrue(file.waitForExistence(timeout: 10))
        print("S02B_PICKER_TARGET enabled=\(file.isEnabled) hittable=\(file.isHittable) frame=\(file.frame)")
        XCTAssertTrue(file.isEnabled, "The real Files entry must accept this ebook type")
        XCTAssertTrue(file.isHittable)
        let fileCell = app.collectionViews["File View"].cells.containing(.staticText, identifier: file.label).firstMatch
        XCTAssertTrue(fileCell.waitForExistence(timeout: 10)); XCTAssertTrue(fileCell.isEnabled)
        fileCell.tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label == '打开' OR label == 'Open'")).firstMatch
        if confirm.waitForExistence(timeout: 2), confirm.isHittable { confirm.tap() }
        let libraryBook = app.buttons["library.book.\(expectedTitle)"]
        let imported = libraryBook.waitForExistence(timeout: 30)
        if !imported {
            snapshot("system-picker-import-result-\(name)", app)
            print("S00_NATIVE_IMPORT_RESULT \(app.debugDescription)")
        }
        XCTAssertTrue(imported)
    }

    func testFilesPickerImportsSelectedTXTAndEPUB() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--reset-library", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        chooseExternalBook("sample_utf8.txt", expectedTitle: "sample_utf8", in: app)
        chooseExternalBook("synthetic.epub", expectedTitle: "合成的清晨", in: app)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'library.book.'")).count, 2)
        snapshot("files-imported-library", app)
    }

    func testFilesPickerImportsTextPDFAndOpensReader() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--reset-library", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        chooseExternalBook("format_text_layer.pdf", expectedTitle: "format_text_layer", in: app)
        open(app, title: "format_text_layer")
        showControls(app)
        XCTAssertTrue(app.buttons["reader.speech"].exists)
        app.buttons["reader.toc"].tap()
        XCTAssertTrue(app.buttons["toc.entry.0"].waitForExistence(timeout: 10))
    }

    func testFilesPickerImportsKF8AndOpensReader() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--reset-library", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        chooseExternalBook("kindle_original_kf8.azw3", expectedTitle: "Original Kindle Walks", in: app)
        open(app, title: "Original Kindle Walks")
        showControls(app)
        XCTAssertTrue(app.buttons["reader.speech"].exists)
        app.buttons["reader.toc"].tap()
        XCTAssertTrue(app.buttons["toc.entry.0"].waitForExistence(timeout: 10))
    }
}
