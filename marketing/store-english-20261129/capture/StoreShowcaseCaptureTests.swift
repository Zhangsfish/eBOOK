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

    private func fixtureRole(_ filename: String) -> String {
        switch filename {
        case "lighthouse.epub": return "lighthouse"
        case "slow-train.epub": return "train"
        case "The Bookshop After Rain.txt": return "bookshop"
        case "A Sunday by the River.txt": return "river"
        default: XCTFail("Only the four original fixtures may be captured"); return "unknown"
        }
    }

    private func filesMenuDiagnostic(_ phase: String, fixture: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "store-files-diagnostic-" + fixture + "-" + phase
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func listViewControl(_ app: XCUIApplication) -> (element: XCUIElement, role: String)? {
        let label = NSPredicate(format: "label == '列表' OR label == 'List'")
        // Preserve the proven button query first. Native menu roles differ on
        // iPad; every fallback must have the same exact label and be hittable.
        let roles: [(String, XCUIElementQuery)] = [("button", app.buttons),
            ("menu-item", app.menuItems), ("static-text", app.staticTexts),
            ("other", app.otherElements)]
        for (role, query) in roles {
            for element in query.matching(label).allElementsBoundByIndex.prefix(8) {
                if element.exists && element.isHittable { return (element, role) }
            }
        }
        return nil
    }

    private func filesViewMenu(_ app: XCUIApplication) -> (button: XCUIElement?, failure: String) {
        let bounds = app.frame
        if bounds.width > 600 {
            // Actual run46257163674 PNG:2064x2752, grid centre1642,793.
            // Match a real accessible button at821,396.5pt; never tap a coordinate.
            guard abs(bounds.width - 1032) <= 2, abs(bounds.height - 1376) <= 2 else {
                return (nil, "files-view-menu-requires-observed-ipad-portrait-frame")
            }
            let target = CGPoint(x: bounds.minX + 821, y: bounds.minY + 396.5)
            let toolbar = CGRect(x: bounds.minX + 785, y: bounds.minY + 370, width: 72, height: 60)
            let buttons = app.buttons.allElementsBoundByIndex
            let matches = buttons.filter { $0.exists && $0.isHittable && $0.frame.contains(target) }
            guard matches.count == 1 else {
                let permitted = CharacterSet.letters.union(.decimalDigits)
                    .union(CharacterSet(charactersIn: " -_()"))
                let labels = buttons.filter {
                    $0.exists && $0.isHittable && $0.frame.intersects(toolbar)
                }.prefix(4).map { button -> String in
                    let label = button.label
                    guard label.unicodeScalars.allSatisfy({ permitted.contains($0) }) else { return "<restricted>" }
                    return label.isEmpty ? "<empty>" : String(label.prefix(32))
                }
                return (nil, "files-view-menu-unique-button count=\(matches.count) nearby=\(labels.joined(separator: "|"))")
            }
            print("ENGLISH_CAPTURE_VIEW_MENU_ROLE ipad-toolbar-button")
            return (matches[0], "")
        }
        print("ENGLISH_CAPTURE_VIEW_MENU_ROLE phone-overflow-button")
        if #available(iOS 26.0, *) { return (app.buttons["OverflowBarButtonItem"], "") }
        return (app.buttons.matching(NSPredicate(format: "label == '更多' OR label == 'More'")).firstMatch, "")
    }

    private func selectionState(_ step: String, app: XCUIApplication, file: XCUIElement,
                                cell: XCUIElement, open: XCUIElement, book: XCUIElement,
                                cellTapped: Bool, filenameTapped: Bool, openTapped: Bool,
                                outcomeObserved: Bool) {
        // Only authored step names and booleans enter the public failure summary.
        // Never print labels, original text, file paths, IDs or an accessibility tree.
        let foreground = app.state == .runningForeground
        var values: [String: Any] = ["step": step, "app_foreground": foreground,
            "cell_tapped": cellTapped, "filename_tapped": filenameTapped,
            "open_tapped": openTapped, "known_outcome_observed": outcomeObserved]
        if foreground {
            values["file_label_exists"] = file.exists
            values["file_cell_exists"] = cell.exists
            values["file_cell_hittable"] = cell.exists && cell.isHittable
            values["open_exists"] = open.exists
            values["open_hittable"] = open.exists && open.isHittable
            values["book_exists"] = book.exists
            values["picker_file_view_exists"] = app.collectionViews["File View"].exists
            values["alert_exists"] = app.alerts.firstMatch.exists
            let importing = app.buttons["library.import"].firstMatch
            values["library_import_hittable"] = importing.exists && importing.isHittable
            values["importing_label_exists"] = app.staticTexts["Importing…"].exists
        }
        if let data = try? JSONSerialization.data(withJSONObject: values, options: [.sortedKeys]),
           let summary = String(data: data, encoding: .utf8) {
            print("ENGLISH_CAPTURE_STATE " + summary)
        }
    }

    private func chooseFile(_ filename: String, title: String, app: XCUIApplication) {
        let originalFixture = fixtureRole(filename)
        print("ENGLISH_CAPTURE_FIXTURE " + originalFixture)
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
        scene("files-view-menu")
        filesMenuDiagnostic("before", fixture: originalFixture)
        let menu = filesViewMenu(app)
        guard let more = menu.button else {
            filesMenuDiagnostic("after", fixture: originalFixture)
            XCTFail(menu.failure); return
        }
        ready(more, context: "files-view-menu"); more.tap()
        scene("files-required-list-view")
        let listVisible = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            self.listViewControl(app) != nil
        }, object: app)
        let listResult = XCTWaiter.wait(for: [listVisible], timeout: 20)
        // Persist the actual open-menu state before an assertion can stop XCTest.
        filesMenuDiagnostic("after", fixture: originalFixture)
        XCTAssertEqual(listResult, .completed, "files-required-list-view")
        guard let list = listViewControl(app) else {
            XCTFail("files-required-list-view"); return
        }
        print("ENGLISH_CAPTURE_LIST_ROLE " + list.role)
        ready(list.element, context: "files-required-list-control"); list.element.tap()
        let basename = (filename as NSString).deletingPathExtension
        let file = app.staticTexts.matching(NSPredicate(format: "label == %@ OR label == %@", filename, basename)).firstMatch
        scene("files-original-book")
        ready(file, 20, context: "files-original-book"); XCTAssertTrue(file.isEnabled)
        let fileCell = app.collectionViews["File View"].cells.containing(.staticText, identifier: file.label).firstMatch
        let open = app.buttons.matching(NSPredicate(format: "label == '打开' OR label == 'Open'")).firstMatch
        let book = app.buttons["library.book.\(title)"]
        selectionState("before-file-activation", app: app, file: file, cell: fileCell,
                       open: open, book: book, cellTapped: false, filenameTapped: false,
                       openTapped: false, outcomeObserved: false)
        var cellTapped = false
        var filenameTapped = false
        if fileCell.exists {
            scene("files-ready-original-cell")
            ready(fileCell, context: "files-original-cell")
            scene("files-activate-original-cell")
            fileCell.tap(); cellTapped = true
        } else {
            scene("files-activate-filename")
            file.tap(); filenameTapped = true
        }
        // Wait for an actual observable outcome. The native picker can activate
        // directly or expose Open asynchronously; a fixed 2-second probe can miss
        // the latter state. No blind second tap or synthetic import is used.
        scene("files-await-native-outcome")
        let outcome = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            book.exists || app.alerts.firstMatch.exists || (open.exists && open.isHittable)
        }, object: app)
        let observed = XCTWaiter.wait(for: [outcome], timeout: 12) == .completed
        selectionState("after-file-activation", app: app, file: file, cell: fileCell,
                       open: open, book: book, cellTapped: cellTapped, filenameTapped: filenameTapped,
                       openTapped: false, outcomeObserved: observed)
        var openTapped = false
        if !book.exists, !app.alerts.firstMatch.exists, open.exists, open.isHittable {
            scene("files-open-selected-book")
            open.tap(); openTapped = true
        }
        scene("files-await-library-book")
        let imported = book.waitForExistence(timeout: 40)
        selectionState("after-import-wait", app: app, file: file, cell: fileCell,
                       open: open, book: book, cellTapped: cellTapped, filenameTapped: filenameTapped,
                       openTapped: openTapped, outcomeObserved: observed)
        XCTAssertTrue(imported, "library-import-completion")
        ready(book, context: "library-import-visible")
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
