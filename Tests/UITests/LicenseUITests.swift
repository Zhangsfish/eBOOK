import XCTest

final class LicenseUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    func testBundledLicensesAndEigenSourceAreReadableFromEmptyShelf() {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--reset-library", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.buttons["library.preferences"].waitForExistence(timeout: 180))
        XCTAssertTrue(app.staticTexts["把好书留在手边"].exists)
        app.buttons["library.preferences"].tap()
        let entry = app.buttons["library.licenses"]
        XCTAssertTrue(entry.waitForExistence(timeout: 10)); entry.tap()
        XCTAssertTrue(app.buttons["licenses.dismiss"].waitForExistence(timeout: 10))
        let listSnapshot = XCTAttachment(screenshot: app.screenshot())
        listSnapshot.name = "licensing-local-notice-list"; listSnapshot.lifetime = .keepAlways; add(listSnapshot)

        let expected: [(String, [String])] = [
            ("suxin", ["MIT License", "Copyright (c) 2026 Zongping He", "THE SOFTWARE IS PROVIDED"]),
            ("pypinyin", ["The MIT License (MIT)", "mozillazg", "THE SOFTWARE IS PROVIDED"]),
            ("onnxruntime", ["MIT License", "Copyright (c) Microsoft Corporation", "THE SOFTWARE IS PROVIDED"]),
            ("thirdParty", ["THIRD PARTY SOFTWARE NOTICES AND INFORMATION", "Mozilla Public License", "Eigen"]),
            ("integration", ["Eigen 源码取得方式", "1d8b82b0740839c0de7f1242a3585e3390ff5f33",
                             "https://github.com/eigen-mirror/eigen/archive/", "s390x-build.patch", "s390x-build-werror.patch"]),
        ]
        for (id, phrases) in expected {
            let row = app.buttons["licenses.notice.\(id)"]
            XCTAssertTrue(row.waitForExistence(timeout: 10)); row.tap()
            let text = app.textViews["licenses.text"]
            XCTAssertTrue(text.waitForExistence(timeout: 10))
            let value = text.value as? String ?? ""
            for phrase in phrases { XCTAssertTrue(value.contains(phrase), "Missing bundled notice text: \(id) / \(phrase)") }
            if id == "thirdParty" { XCTAssertGreaterThan(value.utf8.count, 300_000) }
            if id == "integration" {
                let sourceSnapshot = XCTAttachment(screenshot: app.screenshot())
                sourceSnapshot.name = "licensing-source-notice"; sourceSnapshot.lifetime = .keepAlways; add(sourceSnapshot)
            }
            XCTAssertEqual(app.keyboards.count, 0)
            text.swipeUp()
            XCTAssertTrue(app.textViews["licenses.text"].exists)
            let back = app.navigationBars.buttons["开源许可"]
            XCTAssertTrue(back.waitForExistence(timeout: 10)); back.tap()
        }
        app.buttons["licenses.dismiss"].tap()
        XCTAssertTrue(app.buttons["library.preferences"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["把好书留在手边"].exists)
        XCTAssertFalse(app.textViews["licenses.text"].exists)
    }
}
