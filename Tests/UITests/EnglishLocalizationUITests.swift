import XCTest

final class EnglishLocalizationUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    private func launch(_ language: String, reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--test-import", "synthetic.epub",
                               "-AppleLanguages", "(\(language))", "-AppleLocale", language == "en" ? "en_US" : "zh_CN"]
        if reset { app.launchArguments.append("--reset-library") }
        app.launch()
        XCTAssertTrue(app.buttons["library.book.合成的清晨"].waitForExistence(timeout: 180))
        return app
    }

    private func chooseMode(_ app: XCUIApplication, id: String, title: String) {
        app.buttons["library.preferences"].tap()
        let item = app.buttons[id]
        XCTAssertTrue(item.waitForExistence(timeout: 10)); XCTAssertEqual(item.label, title); item.tap()
        let saved = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            (app.buttons["library.preferences"].value as? String)?.contains(title) == true
        }, object: app)
        XCTAssertEqual(XCTWaiter.wait(for: [saved], timeout: 10), .completed)
    }

    private func controls(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["reader.controls"].waitForExistence(timeout: 15))
        app.buttons["reader.controls"].tap()
        XCTAssertTrue(app.buttons["reader.settings"].waitForExistence(timeout: 10))
    }

    private func snapshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "localization-" + name; attachment.lifetime = .keepAlways; add(attachment)
    }

    func testEnglishLibraryTutorialReaderSettingsAndModePersistence() {
        let app = launch("en")
        XCTAssertTrue(app.navigationBars["Library"].exists)
        XCTAssertEqual(app.buttons["library.import"].firstMatch.label, "Import Book")
        XCTAssertFalse(app.navigationBars["书架"].exists)
        chooseMode(app, id: "library.mode.horizontal", title: "Turn Pages")
        app.buttons["library.preferences"].tap(); app.buttons["library.tutorial"].tap()
        let titles = ["Bring your books", "Read your way", "Controls when you need them", "Rest your eyes and listen"]
        for (index, title) in titles.enumerated() {
            let expected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", title),
                                                     object: app.staticTexts["tutorial.title"])
            XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 15), .completed)
            if index == 0 {
                XCTAssertEqual(app.buttons["tutorial.skip"].label, "Skip")
                snapshot(app, "en-tutorial")
            }
            app.buttons["tutorial.next"].tap()
        }
        XCTAssertTrue(app.buttons["library.preferences"].waitForExistence(timeout: 10))
        app.buttons["library.book.合成的清晨"].tap()
        XCTAssertTrue(app.textViews["reader.page.text"].waitForExistence(timeout: 20))
        controls(app); app.buttons["reader.toc"].tap()
        XCTAssertTrue(app.navigationBars["Chapters"].waitForExistence(timeout: 10))
        let current = app.buttons.matching(NSPredicate(format: "value == %@", "Current chapter")).firstMatch
        XCTAssertTrue(current.waitForExistence(timeout: 15)); XCTAssertTrue(current.isSelected)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "value == %@", "当前阅读章节")).firstMatch.exists)
        snapshot(app, "en-chapters"); app.buttons["Done"].tap()
        controls(app); app.buttons["reader.settings"].tap()
        XCTAssertTrue(app.navigationBars["Reading Settings"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.sliders["settings.font"].label, "Text Size")
        XCTAssertTrue(app.sliders["Line Spacing"].exists)
        for title in ["Light", "Sepia", "Night"] { XCTAssertTrue(app.buttons[title].exists) }
        app.buttons["Sepia"].tap()
        app.sliders["settings.font"].adjust(toNormalizedSliderPosition: 9.0 / 22.0)
        let savedFont = app.sliders["settings.font"].value as? String
        app.buttons["settings.voice"].tap()
        let suxin = app.buttons["Suxin (Chinese)"]
        XCTAssertTrue(suxin.waitForExistence(timeout: 10)); suxin.tap()
        let rate = app.sliders["settings.suxinRate"]
        XCTAssertTrue(rate.waitForExistence(timeout: 10)); rate.adjust(toNormalizedSliderPosition: 0.5)
        let savedRate = rate.value as? String
        snapshot(app, "en-reading-settings"); app.buttons["Done"].tap()
        controls(app); app.buttons["reader.back"].tap()
        chooseMode(app, id: "library.mode.vertical", title: "Scroll")
        app.terminate()
        let reopened = launch("en", reset: false)
        XCTAssertTrue(reopened.navigationBars["Library"].exists)
        XCTAssertTrue((reopened.buttons["library.preferences"].value as? String)?.contains("Scroll") == true)
        reopened.buttons["library.book.合成的清晨"].tap()
        XCTAssertTrue(reopened.tables["reader.table"].waitForExistence(timeout: 20))
        controls(reopened); reopened.buttons["reader.settings"].tap()
        XCTAssertEqual(reopened.sliders["settings.font"].value as? String, savedFont)
        XCTAssertEqual(reopened.sliders["settings.suxinRate"].value as? String, savedRate)
        XCTAssertTrue(reopened.navigationBars["Reading Settings"].exists)
        reopened.buttons["Done"].tap()
    }

    func testChineseLibraryReaderAndTutorialRemainChinese() {
        let app = launch("zh-Hans")
        XCTAssertTrue(app.navigationBars["书架"].exists)
        XCTAssertEqual(app.buttons["library.import"].firstMatch.label, "导入书籍")
        XCTAssertFalse(app.navigationBars["Library"].exists)
        app.buttons["library.book.合成的清晨"].tap()
        XCTAssertTrue(app.tables["reader.table"].waitForExistence(timeout: 20))
        controls(app); app.buttons["reader.settings"].tap()
        XCTAssertTrue(app.navigationBars["阅读设置"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.sliders["settings.font"].label, "字号")
        XCTAssertTrue(app.sliders["行距"].exists); XCTAssertTrue(app.buttons["护眼"].exists)
        snapshot(app, "zh-reading-settings"); app.buttons["完成"].tap()
        controls(app); app.buttons["reader.back"].tap()
        app.buttons["library.preferences"].tap(); app.buttons["library.tutorial"].tap()
        XCTAssertTrue(app.staticTexts["tutorial.title"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["tutorial.title"].label, "把好书放进书架")
        XCTAssertEqual(app.buttons["tutorial.skip"].label, "跳过")
        app.buttons["tutorial.skip"].tap()
        XCTAssertTrue(app.navigationBars["书架"].waitForExistence(timeout: 10))
    }
}
