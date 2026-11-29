import XCTest

/// Added only to the disposable frozen-reader checkout. No shipping test hooks.
final class StoreShowcaseCaptureTests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    private func ready(_ element: XCUIElement, _ timeout: TimeInterval = 20) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout))
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            element.exists && element.isHittable && !element.frame.isEmpty
        }, object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: timeout), .completed)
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
                ready(local, 20); local.tap()
            }
            ready(folder, 20)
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
        ready(more); more.tap()
        let list = app.buttons.matching(NSPredicate(format: "label == '列表' OR label == 'List'")).firstMatch
        ready(list); list.tap()
        let basename = (filename as NSString).deletingPathExtension
        let file = app.staticTexts.matching(NSPredicate(format: "label == %@ OR label == %@", filename, basename)).firstMatch
        ready(file, 20); XCTAssertTrue(file.isEnabled)
        let fileCell = app.collectionViews["File View"].cells.containing(.staticText, identifier: file.label).firstMatch
        if fileCell.exists { ready(fileCell); fileCell.tap() } else { file.tap() }
        let open = app.buttons.matching(NSPredicate(format: "label == '打开' OR label == 'Open'")).firstMatch
        if open.waitForExistence(timeout: 2), open.isHittable { open.tap() }
        ready(app.buttons["library.book.\(title)"], 40)
    }

    func testCaptureSixAuthenticReleaseScenes() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        // This is the real first-launch tutorial, dismissed through its own UI.
        let skip = app.buttons["tutorial.skip"]
        if skip.waitForExistence(timeout: 30) { ready(skip); skip.tap() }
        ready(app.buttons["library.preferences"], 30)
        chooseFile("lighthouse.epub", title: "灯塔边的来信", app: app)
        chooseFile("slow-train.epub", title: "山间慢车", app: app)
        chooseFile("雨停后的书店.txt", title: "雨停后的书店", app: app)
        chooseFile("河岸上的星期天.txt", title: "河岸上的星期天", app: app)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'library.book.'")).count, 4)
        capture("01-bookshelf", app: app)

        app.buttons["library.book.灯塔边的来信"].tap()
        ready(app.tables["reader.table"])
        let prose = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "雨在清晨停了")).firstMatch
        XCTAssertTrue(prose.waitForExistence(timeout: 20))
        controls(app); app.buttons["reader.settings"].tap()
        ready(app.buttons["护眼"]); app.buttons["护眼"].tap()
        app.buttons["完成"].tap()
        ready(app.buttons["reader.controls"])
        XCTAssertFalse(app.buttons["reader.back"].exists)
        capture("02-quiet-reading", app: app)

        controls(app); app.buttons["reader.settings"].tap()
        let voice = app.buttons["settings.voice"]
        ready(voice); voice.tap()
        ready(app.buttons["苏心"]); app.buttons["苏心"].tap()
        let rate = app.sliders["settings.suxinRate"]
        ready(rate); rate.adjust(toNormalizedSliderPosition: 1.0 / 3.0)
        XCTAssertTrue(app.staticTexts["苏心语速"].exists)
        app.swipeUp()
        ready(rate)
        capture("03-suxin-rate", app: app)
        ready(app.buttons["完成"]); app.buttons["完成"].tap()

        controls(app); app.buttons["reader.speech"].tap()
        ready(app.buttons["speech.play"]); ready(app.buttons["speech.dismiss"])
        XCTAssertTrue(app.staticTexts["未播放"].exists)
        capture("07-speech-panel", app: app) // Additional reference; synthesis is never started.
        app.buttons["speech.dismiss"].tap()

        controls(app); app.buttons["reader.toc"].tap()
        let third = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "第三章 沿着旧地图")).firstMatch
        ready(third); third.tap()
        ready(app.tables["reader.table"])
        controls(app); app.buttons["reader.toc"].tap()
        let current = app.buttons.matching(NSPredicate(format: "value == %@ AND label CONTAINS %@",
            "当前阅读章节", "第三章 沿着旧地图")).firstMatch
        ready(current)
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in current.isSelected }, object: current)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 15), .completed)
        XCTAssertTrue(current.isSelected)
        XCTAssertTrue(current.label.contains("第三章 沿着旧地图"))
        capture("04-current-chapter", app: app)
        app.buttons["完成"].tap()

        controls(app); app.buttons["reader.settings"].tap()
        let font = app.sliders["settings.font"]
        ready(font); font.adjust(toNormalizedSliderPosition: 9.0 / 22.0)
        let spacing = app.sliders["行距"]
        ready(spacing)
        spacing.adjust(toNormalizedSliderPosition: 10.0 / 24.0)
        ready(app.buttons["护眼"]); app.buttons["护眼"].tap()
        XCTAssertTrue(app.staticTexts["字号"].exists && app.staticTexts["行距"].exists)
        capture("05-reading-settings", app: app)
        app.buttons["完成"].tap()

        controls(app); app.buttons["reader.back"].tap()
        ready(app.buttons["library.preferences"]); app.buttons["library.preferences"].tap()
        ready(app.buttons["library.mode.vertical"])
        ready(app.buttons["library.mode.horizontal"])
        capture("06-shelf-modes", app: app)
    }
}
