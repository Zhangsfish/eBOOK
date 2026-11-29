import XCTest

/// Actual English UI only, injected into the disposable frozen reader. No shipping hooks.
final class StoreShowcaseCaptureTests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    private func scene(_ name: String) { print("ENGLISH_CAPTURE_SCENE " + name) }

    private func ready(_ element: XCUIElement, _ timeout: TimeInterval = 20, context: String = "native-control") {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), context)
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            element.exists && element.isHittable && !element.frame.isEmpty
        }, object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: timeout), .completed, context)
    }

    private func capture(_ logical: String, app: XCUIApplication) {
        XCTAssertFalse(app.alerts.firstMatch.exists, "Unexpected alert must not become a store image")
        // State assertions precede capture; this short bound only lets the
        // system sheet animation finish, without injecting a UI response.
        Thread.sleep(forTimeInterval: 0.7)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "store-showcase-" + logical
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func controls(_ app: XCUIApplication) {
        ready(app.buttons["reader.controls"]); app.buttons["reader.controls"].tap()
        ready(app.buttons["reader.settings"])
    }

    private func chooseFile(_ filename: String, title: String, app: XCUIApplication) {
        let importButton = app.buttons["library.import"].firstMatch
        ready(importButton, 30); importButton.tap()
        let folderName = "eBOOK Stories"
        let directoryTitle = app.navigationBars.buttons.matching(NSPredicate(
            format: "label == %@ OR label BEGINSWITH %@", folderName, folderName + ",")).firstMatch
        func inFolder() -> Bool { app.navigationBars[folderName].exists || directoryTitle.exists }
        if !inFolder() {
            let browse = app.tabBars["DOC.browsingModeTabBar"].buttons.matching(
                NSPredicate(format: "label == '浏览' OR label == 'Browse'")).firstMatch
            if browse.waitForExistence(timeout: 5), browse.isHittable { browse.tap() }
            let folder = app.staticTexts[folderName].firstMatch
            let locationPredicate = NSPredicate(format:
                "label IN %@", ["On My iPhone", "我的iPhone", "我的 iPhone", "在我的 iPhone 上",
                                  "On My iPad", "我的iPad", "我的 iPad", "在我的 iPad 上"])
            if !folder.waitForExistence(timeout: 2) {
                let back = app.navigationBars.buttons.matching(locationPredicate).firstMatch
                if back.waitForExistence(timeout: 3), back.isHittable { back.tap() }
            }
            if !folder.waitForExistence(timeout: 2) {
                var local = app.staticTexts.matching(locationPredicate).firstMatch
                if !local.waitForExistence(timeout: 5) {
                    let sidebar = app.buttons.matching(NSPredicate(format:
                        "label IN %@", ["显示边栏", "Show Sidebar", "浏览", "Browse"])).firstMatch
                    if sidebar.waitForExistence(timeout: 3), sidebar.isHittable { sidebar.tap() }
                    local = app.staticTexts.matching(locationPredicate).firstMatch
                }
                scene("files-local-location")
                ready(local, 20, context: "files-local-location"); local.tap()
            }
            scene("files-original-folder")
            ready(folder, 20, context: "files-original-folder")
            let cell = app.collectionViews["File View"].cells.containing(.staticText, identifier: folderName).firstMatch
            if cell.exists { ready(cell); cell.tap() } else { folder.tap() }
        }
        let expectedFolder = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in inFolder() }, object: app)
        XCTAssertEqual(XCTWaiter.wait(for: [expectedFolder], timeout: 15), .completed,
                       "Import must come from the actual external Files directory")
        // Match the already-executed native-picker regression: icon previews
        // and filename activation differ, so List mode is a required state.
        let more: XCUIElement
        if #available(iOS 26.0, *) { more = app.buttons["OverflowBarButtonItem"] }
        else { more = app.buttons.matching(NSPredicate(format: "label == '更多' OR label == 'More'")).firstMatch }
        scene("files-view-menu")
        ready(more, context: "files-view-menu"); more.tap()
        let list = app.buttons.matching(NSPredicate(format: "label == '列表' OR label == 'List'")).firstMatch
        ready(list, context: "files-required-list-view"); list.tap()
        let basename = (filename as NSString).deletingPathExtension
        let file = app.staticTexts.matching(NSPredicate(format: "label == %@ OR label == %@", filename, basename)).firstMatch
        scene("files-original-book")
        ready(file, 20, context: "files-original-book"); XCTAssertTrue(file.isEnabled)
        let fileCell = app.collectionViews["File View"].cells.containing(.staticText, identifier: file.label).firstMatch
        if fileCell.exists { ready(fileCell); fileCell.tap() } else { file.tap() }
        let open = app.buttons.matching(NSPredicate(format: "label == '打开' OR label == 'Open'")).firstMatch
        if open.waitForExistence(timeout: 2), open.isHittable { open.tap() }
        ready(app.buttons["library.book.\(title)"], 40)
    }

    func testCaptureSixAuthenticReleaseScenes() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        // This is the real first-launch tutorial, dismissed through its own UI.
        let skip = app.buttons["tutorial.skip"]
        if skip.waitForExistence(timeout: 30) { ready(skip); skip.tap() }
        ready(app.buttons["library.preferences"], 30)
        XCTAssertTrue(app.navigationBars["Library"].exists)
        scene("import-lighthouse")
        chooseFile("lighthouse.epub", title: "Letters by the Lighthouse", app: app)
        scene("import-train")
        chooseFile("slow-train.epub", title: "The Hillside Train", app: app)
        scene("import-bookshop")
        chooseFile("The Bookshop After Rain.txt", title: "The Bookshop After Rain", app: app)
        scene("import-river")
        chooseFile("A Sunday by the River.txt", title: "A Sunday by the River", app: app)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'library.book.'")).count, 4)
        scene("bookshelf")
        capture("01-bookshelf", app: app)

        scene("open-reader")
        app.buttons["library.book.Letters by the Lighthouse"].tap()
        ready(app.tables["reader.table"])
        let prose = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "The rain stopped before sunrise.")).firstMatch
        XCTAssertTrue(prose.waitForExistence(timeout: 20))
        scene("set-sepia")
        controls(app); app.buttons["reader.settings"].tap()
        XCTAssertTrue(app.navigationBars["Reading Settings"].exists)
        ready(app.buttons["Sepia"]); app.buttons["Sepia"].tap()
        app.buttons["Done"].tap()
        ready(app.buttons["reader.controls"])
        XCTAssertFalse(app.buttons["reader.back"].exists)
        capture("02-quiet-reading", app: app)

        scene("suxin-settings")
        controls(app); app.buttons["reader.settings"].tap()
        let voice = app.buttons["settings.voice"]
        ready(voice); voice.tap()
        ready(app.buttons["Suxin (Chinese)"]); app.buttons["Suxin (Chinese)"].tap()
        let rate = app.sliders["settings.suxinRate"]
        ready(rate); rate.adjust(toNormalizedSliderPosition: 1.0 / 3.0)
        XCTAssertTrue(app.staticTexts["Suxin Speed"].exists)
        app.swipeUp()
        ready(rate)
        capture("03-suxin-rate", app: app)
        ready(app.buttons["Done"]); app.buttons["Done"].tap()

        scene("speech-panel")
        controls(app); app.buttons["reader.speech"].tap()
        ready(app.buttons["speech.play"]); ready(app.buttons["speech.dismiss"])
        XCTAssertTrue(app.staticTexts["Not playing"].exists)
        capture("07-speech-panel", app: app) // Additional reference; synthesis is never started.
        app.buttons["speech.dismiss"].tap()

        scene("current-chapter")
        controls(app); app.buttons["reader.toc"].tap()
        XCTAssertTrue(app.navigationBars["Chapters"].exists)
        let third = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Chapter 3 Along the Old Map")).firstMatch
        ready(third); third.tap()
        ready(app.tables["reader.table"])
        controls(app); app.buttons["reader.toc"].tap()
        let current = app.buttons.matching(NSPredicate(format: "value == %@ AND label CONTAINS %@",
            "Current chapter", "Chapter 3 Along the Old Map")).firstMatch
        ready(current)
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in current.isSelected }, object: current)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 15), .completed)
        XCTAssertTrue(current.isSelected)
        XCTAssertTrue(current.label.contains("Chapter 3 Along the Old Map"))
        capture("04-current-chapter", app: app)
        app.buttons["Done"].tap()

        scene("typography")
        controls(app); app.buttons["reader.settings"].tap()
        let font = app.sliders["settings.font"]
        ready(font); font.adjust(toNormalizedSliderPosition: 9.0 / 22.0)
        let spacing = app.sliders["Line Spacing"]
        ready(spacing)
        spacing.adjust(toNormalizedSliderPosition: 10.0 / 24.0)
        ready(app.buttons["Sepia"]); app.buttons["Sepia"].tap()
        XCTAssertTrue(app.staticTexts["Text Size"].exists && app.staticTexts["Line Spacing"].exists)
        capture("05-reading-settings", app: app)
        app.buttons["Done"].tap()

        scene("shelf-modes")
        controls(app); app.buttons["reader.back"].tap()
        ready(app.buttons["library.preferences"]); app.buttons["library.preferences"].tap()
        ready(app.buttons["library.mode.vertical"])
        ready(app.buttons["library.mode.horizontal"])
        XCTAssertTrue(app.buttons["library.mode.vertical"].label.contains("Scroll"))
        XCTAssertTrue(app.buttons["library.mode.horizontal"].label.contains("Turn Pages"))
        capture("06-shelf-modes", app: app)
    }
}
