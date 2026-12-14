import XCTest

@MainActor
final class GuidelineCardTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(_ language: String, locale: String = "en_US", interfaceStyle: String = "Light", extraArguments: [String] = []) {
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale, "-AppleInterfaceStyle", interfaceStyle] + extraArguments
        app.launch()
        XCTAssertTrue(app.buttons["run.Capsule.appearance"].waitForExistence(timeout: 8))
    }

    func testTabInitialsAndInactiveInkInBothAppearances() throws {
        let device = XCUIDevice.shared
        let original = device.appearance
        defer { device.appearance = original }
        for appearance in [XCUIDevice.Appearance.light, .dark] {
            app.terminate()
            device.appearance = appearance
            let dark = appearance == .dark
            launch("en", interfaceStyle: dark ? "Dark" : "Light")
            var previous = app.buttons["tab.Alert"]
            for family in ["Capsule", "Toast", "Sheet", "Alert"] {
                let tab = app.buttons["tab." + family]
                if !tab.isSelected { tab.tap() }
                try assertTabInk(tab, selected: true, dark: dark)
                try assertTabInk(previous, selected: false, dark: dark)
                previous = tab
            }
        }
    }

    private func assertTabInk(_ tab: XCUIElement, selected: Bool, dark: Bool,
                              file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(tab.wait(for: \.isSelected, toEqual: selected, timeout: 5), tab.identifier, file: file, line: line)
        let shot = tab.screenshot()
        add(XCTAttachment(screenshot: shot))
        let image = try XCTUnwrap(shot.image.cgImage)
        let context = try XCTUnwrap(CGContext(data: nil, width: image.width, height: image.height,
                                              bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                              space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                                                | CGBitmapInfo.byteOrder32Big.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let bytes = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        var orangeColumns = IndexSet()
        var suffix = [UInt8]()
        for y in 0..<image.height {
            for x in 0..<image.width {
                let offset = (y * image.width + x) * 4
                let red = bytes[offset], blue = bytes[offset + 2]
                if Int(red) - Int(blue) > 120 { orangeColumns.insert(x) }
                if x >= image.width / 3 { suffix.append(red) }
            }
        }
        // Measure the strongest 1% of the suffix instead of a single outlier pixel.
        suffix.sort()
        let tail = suffix.count / 100
        let suffixInk = suffix[dark ? suffix.count - 1 - tail : tail]
        let details = "\(tab.identifier), dark=\(dark), selected=\(selected), ink=\(suffixInk)"
        XCTAssertEqual(!orangeColumns.isEmpty, selected, tab.identifier, file: file, line: line)
        XCTAssertLessThan(orangeColumns.last ?? 0, image.width / 3, tab.identifier, file: file, line: line)
        if selected {
            XCTAssertTrue(dark ? suffixInk > 235 : suffixInk < 25, details, file: file, line: line)
        } else {
            XCTAssertTrue((95...165).contains(suffixInk), details, file: file, line: line)
        }
    }

    func testSwipeAcrossEveryTabAndTapBack() {
        launch("en")
        let families = ["Capsule", "Alert", "Sheet", "Toast"]
        let firstCards = ["appearance", "confirmActions", "actions", "feedback"]
        let wordmark = app.images["catalog.wordmark"]
        let firstTab = app.buttons["tab.Capsule"]
        let brandFrame = wordmark.frame
        let tabFrame = firstTab.frame
        XCTAssertFalse(brandFrame.isEmpty)
        wordmark.tap()
        wordmark.swipeLeft()
        XCTAssertTrue(firstTab.isSelected)
        for (index, family) in families.enumerated() {
            if index > 0 { swipeCards(forward: true) }
            XCTAssertTrue(app.buttons["run.\(family).\(firstCards[index])"].waitForExistence(timeout: 3))
            XCTAssertTrue(app.buttons["tab." + family].isSelected)
            let cards = app.scrollViews["catalog.scroll"]
            let firstTitle = app.staticTexts["title.\(family).\(firstCards[index])"]
            XCTAssertGreaterThanOrEqual(firstTitle.frame.minY, firstTab.frame.maxY)
            XCTAssertFalse(cards.images["catalog.wordmark"].exists)
            XCTAssertFalse(cards.buttons["tab." + family].exists)
            XCTAssertEqual(wordmark.frame, brandFrame)
            XCTAssertEqual(firstTab.frame, tabFrame)
        }
        swipeCards(forward: false)
        XCTAssertTrue(app.buttons["run.Sheet.actions"].waitForExistence(timeout: 3))
        app.buttons["tab.Capsule"].tap()
        XCTAssertTrue(app.staticTexts["Basic display"].waitForExistence(timeout: 3))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Guideline · English"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testVerticalScrollCollapsesBrandAndKeepsTabsPinnedAcrossPages() {
        launch("zh-Hans")
        let wordmark = app.images["catalog.wordmark"]
        let firstTab = app.buttons["tab.Capsule"]
        let viewport = app.scrollViews["catalog.scroll"].frame
        let initialBrand = wordmark.frame
        let initialTab = firstTab.frame
        let expanded = XCTAttachment(screenshot: app.screenshot())
        expanded.name = "Guideline header expanded"
        expanded.lifetime = .keepAlways
        add(expanded)

        let start = wordmark.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -45)),
                    withVelocity: .slow, thenHoldForDuration: 0.25)
        let travelled = initialTab.minY - firstTab.frame.minY
        XCTAssertGreaterThan(travelled, 12)
        XCTAssertEqual(initialBrand.minY - wordmark.frame.minY, travelled, accuracy: 2)
        let partialBrand = wordmark.frame
        let partialTab = firstTab.frame
        swipeCards(forward: true)
        XCTAssertTrue(app.buttons["tab.Alert"].isSelected)
        XCTAssertEqual(wordmark.frame, partialBrand)
        XCTAssertEqual(firstTab.frame, partialTab)
        swipeCards(forward: false)
        XCTAssertTrue(firstTab.isSelected)
        XCTAssertEqual(wordmark.frame, partialBrand)

        dragContent(by: -210)
        let pinnedY = firstTab.frame.minY
        XCTAssertGreaterThanOrEqual(pinnedY, viewport.minY)
        XCTAssertLessThan(pinnedY, initialBrand.minY)
        XCTAssertFalse(wordmark.isHittable)
        let collapsed = XCTAttachment(screenshot: app.screenshot())
        collapsed.name = "Guideline tabs pinned"
        collapsed.lifetime = .keepAlways
        add(collapsed)
        let card = app.staticTexts["title.Capsule.downloadProgress"]
        let before = card.frame.minY
        dragContent(by: -120)
        let readingY = card.frame.minY
        XCTAssertLessThan(readingY, before - 75)
        XCTAssertEqual(firstTab.frame.minY, pinnedY, accuracy: 1)

        swipeCards(forward: true)
        let alert = app.staticTexts["title.Alert.confirmActions"]
        XCTAssertTrue(alert.waitForExistence(timeout: 4))
        XCTAssertTrue(alert.isHittable)
        XCTAssertEqual(firstTab.frame.minY, pinnedY, accuracy: 1)
        swipeCards(forward: false)
        XCTAssertTrue(card.waitForExistence(timeout: 4))
        XCTAssertEqual(card.frame.minY, readingY, accuracy: 3)
        dragContent(by: 240)
        dragContent(by: 240)
        XCTAssertEqual(wordmark.frame, initialBrand)
        XCTAssertEqual(firstTab.frame, initialTab)
    }

    func testHorizontalSwipeAlignsFirstCardsUnderPartlyCollapsedTabs() {
        launch("zh-Hans")
        let tabs = app.buttons["tab.Capsule"]
        let capsule = app.staticTexts["title.Capsule.appearance"]
        let alert = app.staticTexts["title.Alert.confirmActions"]
        let start = tabs.frame
        let titleGap = capsule.frame.minY - start.maxY
        dragContent(by: -68)
        let partlyCollapsed = tabs.frame
        XCTAssertLessThan(partlyCollapsed.minY, start.minY - 30)
        XCTAssertTrue(app.images["catalog.wordmark"].isHittable)
        XCTAssertEqual(capsule.frame.minY - partlyCollapsed.maxY, titleGap, accuracy: 1)
        let cards = visibleCards
        let startDrag = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: cards.maxX - cards.width * 0.12, dy: cards.midY))
        startDrag.press(forDuration: 0.05, thenDragTo: startDrag.withOffset(CGVector(dx: -cards.width * 0.60, dy: 0)),
                        withVelocity: .slow, thenHoldForDuration: 0.5)
        XCTAssertTrue(app.buttons["tab.Alert"].isSelected)
        XCTAssertEqual(tabs.frame.minY, partlyCollapsed.minY, accuracy: 1)
        XCTAssertEqual(alert.frame.minY - tabs.frame.maxY, titleGap, accuracy: 1)
        dragContent(by: 32)
        let returning = tabs.frame
        XCTAssertGreaterThan(returning.minY, partlyCollapsed.minY + 10)
        swipeCards(forward: false)
        XCTAssertTrue(tabs.isSelected)
        XCTAssertEqual(tabs.frame.minY, returning.minY, accuracy: 1)
        XCTAssertEqual(capsule.frame.minY - tabs.frame.maxY, titleGap, accuracy: 1)
    }

    func testDiagonalSwipeAfterFlickingTheFirstList() {
        launch("zh-Hans")
        let tab = app.buttons["tab.Capsule"]
        let initialTab = tab.frame
        let titleGap = app.staticTexts["title.Capsule.appearance"].frame.minY - initialTab.maxY
        let cards = visibleCards
        let screen = app.coordinate(withNormalizedOffset: .zero)
        let point = screen.withOffset(CGVector(dx: cards.minX + cards.width * 0.82, dy: cards.midY))
        let left = point.withOffset(CGVector(dx: -cards.width * 0.66, dy: 25))
        point.press(forDuration: 0.02, thenDragTo: point.withOffset(CGVector(dx: 0, dy: -74)),
                    withVelocity: .fast, thenHoldForDuration: 0)
        point.press(forDuration: 0.02, thenDragTo: left, withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertTrue(app.buttons["tab.Alert"].isSelected)
        XCTAssertLessThan(tab.frame.minY, initialTab.minY - 10)
        let alert = app.staticTexts["title.Alert.confirmActions"]
        XCTAssertEqual(alert.frame.minY - tab.frame.maxY, titleGap, accuracy: 1)
    }

    func testChangingAlertContentKeepsTheFirstCardAligned() {
        launch("en")
        let tab = app.buttons["tab.Alert"]
        tab.tap()
        let content = app.buttons["option.Alert.confirmActions.content"]
        let first = app.staticTexts["title.Alert.confirmActions"]
        let second = app.staticTexts["title.Alert.duration"]
        let run = app.buttons["run.Alert.confirmActions"]
        let titleY = first.frame.minY, nextY = second.frame.minY, buttonY = run.frame.minY
        let tabFrame = tab.frame
        let list = app.scrollViews["catalog.scroll"]
        XCTAssertEqual(list.frame.maxY, app.frame.maxY, accuracy: 1)

        content.tap()
        app.buttons["Icon, title, and message"].tap()
        XCTAssertEqual(content.value as? String, "Icon, title, and message")
        XCTAssertEqual(first.frame.minY, titleY, accuracy: 1)
        XCTAssertEqual(tab.frame, tabFrame)
        let growth = run.frame.minY - buttonY
        XCTAssertEqual(second.frame.minY - nextY, growth, accuracy: 1)
        if (390...440).contains(list.frame.width) {
            XCTAssertGreaterThan(growth, 30)
        }

        content.tap()
        app.buttons["Title only"].tap()
        XCTAssertEqual(first.frame.minY, titleY, accuracy: 1)
        XCTAssertEqual(second.frame.minY, nextY, accuracy: 1)
    }

    func testOptionsDriveCodeAndRunAndSurvivePaging() {
        launch("en")
        let position = app.buttons["option.Capsule.appearance.position"]
        XCTAssertEqual(position.value as? String, "Top")
        XCTAssertEqual(app.buttons["option.Capsule.appearance.queued"].value as? String, "Yes")
        position.tap()
        app.buttons["Bottom"].tap()
        swipeCards(forward: true)
        XCTAssertTrue(app.buttons["run.Alert.confirmActions"].waitForExistence(timeout: 4))
        swipeCards(forward: false)
        XCTAssertEqual(position.value as? String, "Bottom")
        app.buttons["option.Capsule.appearance.duration"].tap()
        app.buttons["Unlimited"].tap()
        app.buttons["code.Capsule.appearance"].tap()
        let code = app.staticTexts["sourceCode"]
        XCTAssertTrue(code.waitForExistence(timeout: 4))
        XCTAssertTrue(code.label.contains("position = bottom"))
        XCTAssertTrue(code.label.contains("wifi.slash"))
        XCTAssertTrue(code.label.contains("hud.show(request)"))
        app.buttons["Done"].tap()
        app.buttons["run.Capsule.appearance"].tap()
        let capsule = app.buttons["Offline · 1"]
        XCTAssertTrue(capsule.waitForExistence(timeout: 3))
        XCTAssertGreaterThan(capsule.frame.midY, app.frame.midY)
    }

    func testInteractivePagingCanCancelAndReturnToEachListsReadingPosition() {
        launch("zh-Hans")
        let tab = app.buttons["tab.Capsule"]
        let firstTitleGap = app.staticTexts["title.Capsule.appearance"].frame.minY - tab.frame.maxY
        dragContent(by: -230)
        dragContent(by: -210)
        let capsule = app.staticTexts["title.Capsule.downloadProgress"]
        let capsuleY = capsule.frame.minY
        let pinnedY = tab.frame.minY
        let visible = visibleCards
        let start = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: visible.maxX - visible.width * 0.14, dy: visible.midY))
        func dragLeft(_ fraction: CGFloat) {
            let end = start.withOffset(CGVector(dx: -visible.width * fraction, dy: 0))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.5)
        }
        dragLeft(0.23)
        XCTAssertTrue(tab.isSelected)
        XCTAssertEqual(capsule.frame.minY, capsuleY, accuracy: 1)
        dragLeft(0.70)
        let alert = app.staticTexts["title.Alert.confirmActions"]
        XCTAssertTrue(app.buttons["tab.Alert"].isSelected)
        XCTAssertTrue(alert.isHittable)
        XCTAssertEqual(alert.frame.minY - tab.frame.maxY, firstTitleGap, accuracy: 1)
        XCTAssertEqual(tab.frame.minY, pinnedY, accuracy: 1)
        dragContent(by: -140)
        let alertY = alert.frame.minY
        tab.tap()
        XCTAssertEqual(capsule.frame.minY, capsuleY, accuracy: 1)
        swipeCards(forward: true)
        XCTAssertEqual(alert.frame.minY, alertY, accuracy: 1)
    }

    func testChineseConditionalOptionsAndUnavailableCapsule() {
        launch("zh-Hans")
        XCTAssertTrue(app.staticTexts["基础展示"].exists)
        let first = app.buttons["option.Capsule.appearance.position"]
        let icon = app.buttons["option.Capsule.appearance.icon"]
        XCTAssertEqual(first.frame.midY, icon.frame.midY, accuracy: 1)
        let style = app.buttons["option.Capsule.infiniteLoading.style"]
        reveal(style)
        style.tap()
        app.buttons["Lottie（未接入）"].tap()
        XCTAssertFalse(app.buttons["option.Capsule.infiniteLoading.spinSpeed"].exists)
        XCTAssertFalse(app.buttons["option.Capsule.infiniteLoading.spinDirection"].exists)
        let showCode = app.buttons["code.Capsule.infiniteLoading"]
        reveal(showCode)
        showCode.tap()
        let source = app.staticTexts["sourceCode"]
        XCTAssertTrue(source.waitForExistence(timeout: 3))
        XCTAssertTrue(source.label.contains("style = lottie"))
        XCTAssertTrue(source.label.contains("showUnavailable"))
        app.buttons["完成"].tap()
        let run = app.buttons["run.Capsule.infiniteLoading"]
        reveal(run)
        run.tap()
        XCTAssertTrue(app.staticTexts["暂未实现"].waitForExistence(timeout: 3))
        style.tap()
        app.buttons["SVGA（未接入）"].tap()
        run.tap()
        XCTAssertTrue(app.staticTexts["暂未实现"].exists)
        style.tap()
        app.buttons["静态图旋转"].tap()
        XCTAssertTrue(app.buttons["option.Capsule.infiniteLoading.spinSpeed"].exists)
        reveal(run)
        run.tap()
        XCTAssertTrue(app.buttons["正在加载"].waitForExistence(timeout: 3))
    }

    func testTraditionalChineseAndActionsInEveryFamily() {
        launch("zh-Hant")
        XCTAssertTrue(app.staticTexts["基礎顯示"].exists)
        XCTAssertEqual(app.buttons["run.Capsule.appearance"].label, "執行")
        app.buttons["tab.Alert"].tap()
        app.buttons["run.Alert.confirmActions"].tap()
        tapAfterArrival(app.buttons["取消"])
        app.buttons["tab.Sheet"].tap()
        app.buttons["run.Sheet.actions"].tap()
        tapAfterArrival(app.buttons["FLAC"])
        XCTAssertTrue(app.staticTexts["已選擇 FLAC"].waitForExistence(timeout: 3))
        app.buttons["tab.Toast"].tap()
        app.buttons["run.Toast.feedback"].tap()
        XCTAssertTrue(app.staticTexts["已儲存草稿"].waitForExistence(timeout: 3))
    }

    func testArabicCatalogAndConfirmationFollowTheReadingDirection() {
        launch("ar", locale: "ar_SA")
        let capsule = app.buttons["run.Capsule.appearance"]
        XCTAssertEqual(capsule.label, "تشغيل")
        XCTAssertEqual(app.staticTexts["title.Capsule.appearance"].label, "العرض الأساسي")
        XCTAssertGreaterThan(app.buttons["tab.Capsule"].frame.midX, app.buttons["tab.Alert"].frame.midX)
        let home = XCTAttachment(screenshot: app.screenshot())
        home.name = "Arabic catalog"
        home.lifetime = .keepAlways
        add(home)
        let duration = app.buttons["option.Capsule.appearance.duration"]
        reveal(duration)
        duration.tap()
        app.buttons["بلا حد زمني"].tap()
        reveal(capsule)
        capsule.tap()
        tapAfterArrival(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "دون اتصال")).firstMatch)

        swipeCards(forward: true, rightToLeft: true)
        let run = app.buttons["run.Alert.confirmActions"]
        XCTAssertTrue(run.waitForExistence(timeout: 4))
        chooseConfirmation("content", "أيقونة وعنوان ونص")
        let title = app.staticTexts["هذا هو العنوان"]
        let message = app.staticTexts["هذا هو النص. جرّب تركيبات المحتوى وأنماط الأزرار المختلفة."]
        let cancel = app.buttons["إلغاء"], confirm = app.buttons["تأكيد"]
        for centered in [false, true] {
            chooseConfirmation("contentAlignment", centered ? "توسيط" : "بداية القراءة")
            reveal(run)
            run.tap()
            waitForArrival(confirm)
            XCTAssertTrue(title.exists)
            XCTAssertTrue(message.exists)
            XCTAssertGreaterThan(cancel.frame.midX, confirm.frame.midX)
            if centered {
                let middle = cancel.frame.union(confirm.frame).midX
                XCTAssertEqual(title.frame.midX, middle, accuracy: 3)
                XCTAssertEqual(message.frame.midX, middle, accuracy: 3)
            } else {
                XCTAssertEqual(title.frame.maxX, message.frame.maxX, accuracy: 3)
                XCTAssertGreaterThan(title.frame.midX, cancel.frame.union(confirm.frame).midX + 8)
            }
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = centered ? "Arabic centered confirmation" : "Arabic leading confirmation"
            shot.lifetime = .keepAlways
            add(shot)
            (centered ? confirm : cancel).tap()
            XCTAssertTrue(confirm.waitForNonExistence(timeout: 3))
        }

        let codeButton = app.buttons["code.Alert.confirmActions"]
        reveal(codeButton)
        codeButton.tap()
        waitForArrival(app.buttons["الملف الكامل"])
        XCTAssertTrue(app.staticTexts["sourceCode"].label.contains("contentAlignment"))
        app.buttons["تم"].tap()
        app.buttons["tab.Sheet"].tap()
        app.buttons["run.Sheet.actions"].tap()
        tapAfterArrival(app.buttons["FLAC"])
        // Foundation isolates the interpolated Latin format name inside the Arabic sentence.
        let selected = NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "اختير ", "FLAC")
        let receipt = app.staticTexts.matching(selected).firstMatch
        XCTAssertTrue(receipt.waitForExistence(timeout: 5))
        // The top toast can cover the tab strip on compact displays.
        XCTAssertTrue(receipt.waitForNonExistence(timeout: 15))
        tapAfterArrival(app.buttons["tab.Toast"])
        tapAfterArrival(app.buttons["run.Toast.feedback"])
        let saved = app.staticTexts["حُفظت المسودة"]
        XCTAssertTrue(saved.exists || saved.waitForExistence(timeout: 5))
    }

    func testRepeatedRunsQueueAndUpdateInPlace() {
        launch("en")
        let appearance = app.buttons["run.Capsule.appearance"]
        app.buttons["option.Capsule.appearance.duration"].tap()
        app.buttons["Unlimited"].tap()
        appearance.tap()
        appearance.tap()
        let first = app.buttons["Offline · 1"]
        XCTAssertTrue(first.exists)
        tapAfterArrival(first)
        let second = app.buttons["Offline · 2"]
        XCTAssertTrue(second.waitForExistence(timeout: 3))
        tapAfterArrival(second)
        let update = app.buttons["run.Capsule.updateByID"]
        reveal(update)
        update.tap()
        XCTAssertTrue(app.staticTexts["Update 1"].waitForExistence(timeout: 3))
        update.tap()
        XCTAssertTrue(app.staticTexts["Update 2"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Update 1"].exists)
    }

    func testDownloadProgressShowsSelectedOutcome() {
        launch("en")
        let outcome = app.buttons["option.Capsule.downloadProgress.state"]
        reveal(outcome)
        outcome.tap()
        app.buttons["Download failed"].tap()
        let run = app.buttons["run.Capsule.downloadProgress"]
        reveal(run)
        run.tap()
        XCTAssertTrue(app.staticTexts["Download failed"].waitForExistence(timeout: 12))
        outcome.tap()
        app.buttons["Download succeeded"].tap()
        run.tap()
        XCTAssertTrue(app.staticTexts["Download complete"].waitForExistence(timeout: 18))
    }

    func testConfirmationAppearanceOptionsKeepBothActionsUsable() {
        launch("en")
        app.buttons["tab.Alert"].tap()
        let run = app.buttons["run.Alert.confirmActions"]
        let alignment = app.buttons["option.Alert.confirmActions.contentAlignment"]
        XCTAssertEqual(alignment.value as? String, "Centered")
        reveal(alignment)
        alignment.tap()
        XCTAssertFalse(app.buttons["Automatic"].exists)
        app.buttons["Centered"].tap()
        func confirm(_ sample: String, using action: String, centered: Bool = true) {
            reveal(run)
            run.tap()
            let cancel = app.buttons["Cancel"], accept = app.buttons["Confirm"]
            waitForArrival(accept)
            XCTAssertEqual(cancel.frame.midY, accept.frame.midY, accuracy: 2)
            XCTAssertEqual(cancel.frame.width, accept.frame.width, accuracy: 3)
            XCTAssertEqual(cancel.frame.height, accept.frame.height, accuracy: 2)
            XCTAssertGreaterThan(accept.frame.width, 110)
            let title = app.staticTexts["This is the title"]
            let message = app.staticTexts["This is the message. Try different content combinations and button styles."]
            let middle = cancel.frame.union(accept.frame).midX
            if centered {
                XCTAssertEqual(title.frame.midX, middle, accuracy: 3)
                if message.exists { XCTAssertEqual(message.frame.midX, middle, accuracy: 3) }
            } else {
                XCTAssertEqual(title.frame.minX, message.frame.minX, accuracy: 3)
                XCTAssertLessThan(title.frame.midX, middle - 8)
            }
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = sample
            shot.lifetime = .keepAlways
            add(shot)
            app.buttons[action].tap()
            XCTAssertTrue(accept.waitForNonExistence(timeout: 3))
        }
        func checkOtherAlert(centered: Bool) {
            let content = app.buttons["run.Alert.contentLayout"]
            reveal(content)
            content.tap()
            let done = app.buttons["Done"]
            waitForArrival(done)
            let title = app.staticTexts["Text layout"]
            let message = app.staticTexts["This sample text shows how a message wraps and scrolls within the card."]
            if centered {
                XCTAssertEqual(title.frame.midX, done.frame.midX, accuracy: 3)
                XCTAssertEqual(message.frame.midX, done.frame.midX, accuracy: 3)
            } else {
                XCTAssertEqual(title.frame.minX, message.frame.minX, accuracy: 3)
                XCTAssertLessThan(title.frame.midX, done.frame.midX - 8)
            }
            done.tap()
            XCTAssertTrue(done.waitForNonExistence(timeout: 3))
        }
        confirm("Default glass", using: "Cancel")
        chooseConfirmation("content", "Icon, title, and message")
        confirm("Default centered icon, title, and message", using: "Cancel")
        chooseConfirmation("material", "Blur")
        chooseConfirmation("contentAlignment", "Leading")
        chooseConfirmation("buttonMaterial", "Solid button")
        chooseConfirmation("buttonStyle", "Filled color")
        confirm("Blur with global leading content and filled action", using: "Confirm", centered: false)
        checkOtherAlert(centered: false)
        chooseConfirmation("material", "Solid color")
        chooseConfirmation("contentAlignment", "Centered")
        chooseConfirmation("buttonMaterial", "Custom rounded")
        confirm("Solid with centered content and generated action", using: "Confirm")
        chooseConfirmation("buttonMaterial", "Glass button")
        confirm("Solid with glass action", using: "Confirm")
        chooseConfirmation("buttonStyle", "Text only")
        confirm("Glass material with text-only color style", using: "Confirm")
        checkOtherAlert(centered: true)
        reveal(app.buttons["code.Alert.confirmActions"])
        app.buttons["code.Alert.confirmActions"].tap()
        let code = app.staticTexts["sourceCode"]
        XCTAssertTrue(code.waitForExistence(timeout: 3))
        XCTAssertTrue(code.label.contains("// material = solid"))
        XCTAssertTrue(code.label.contains("actionAppearances[\"confirm\"]"))
        XCTAssertTrue(code.label.contains(".init(colorStyle: colors)"))
        XCTAssertTrue(code.label.contains(".init(material: actionMaterial, colorStyle: .gray)"))
        XCTAssertTrue(code.label.contains("CastPresenter.defaultConfiguration[native: .alert].contentAlignment"))
        XCTAssertFalse(code.label.contains("request.options.nativeStyle.contentAlignment"))
    }

    func testRetryInheritsGlobalButtonMaterialAndCompletes() {
        launch("en")
        app.buttons["tab.Alert"].tap()
        for material in ["Solid button", "Glass button", "Custom rounded"] {
            chooseConfirmation("buttonMaterial", material)
            let confirm = app.buttons["run.Alert.confirmActions"]
            reveal(confirm)
            confirm.tap()
            waitForArrival(app.buttons["Cancel"])
            app.buttons["Cancel"].tap()

            let run = app.buttons["run.Alert.lifecycle"]
            reveal(run)
            run.tap()
            let cancel = app.buttons["Cancel"], retry = app.buttons["Retry"]
            waitForArrival(retry)
            XCTAssertEqual(cancel.frame.height, retry.frame.height, accuracy: 2)
            XCTAssertEqual(cancel.frame.width, retry.frame.width, accuracy: 3)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "Retry inherits \(material)"
            shot.lifetime = .keepAlways
            add(shot)
            retry.tap()
            XCTAssertTrue(app.staticTexts["Loading"].waitForExistence(timeout: 2))
            let complete = app.staticTexts["Loading complete"]
            XCTAssertTrue(complete.waitForExistence(timeout: 5))
            XCTAssertTrue(complete.waitForNonExistence(timeout: 5))
        }
    }

    func testAlertDurationSamplesDismissAndLeaveDefaultAlertsPersistent() {
        launch("en")
        app.buttons["tab.Alert"].tap()
        XCTAssertFalse(app.buttons["option.Alert.confirmActions.duration"].exists)
        let run = app.buttons["run.Alert.duration"]
        let duration = app.buttons["option.Alert.duration.duration"]
        let sample = app.buttons["option.Alert.duration.sample"]
        reveal(run)
        XCTAssertEqual(duration.value as? String, "2 seconds")
        XCTAssertEqual(sample.value as? String, "Icon and title")

        func choose(_ option: XCUIElement, _ value: String) {
            reveal(option)
            option.tap()
            app.buttons[value].tap()
            reveal(run)
        }
        let exported = app.staticTexts["Export complete"]
        let details = app.staticTexts["The recording has been exported with its transcript."]
        for showDetails in [false, true] {
            if showDetails { choose(sample, "Icon, title, and description") }
            run.tap()
            XCTAssertTrue(exported.waitForExistence(timeout: 1))
            XCTAssertEqual(details.exists, showDetails)
            XCTAssertFalse(app.buttons["Cancel"].exists)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = showDetails ? "Timed alert with description" : "Timed alert with title"
            shot.lifetime = .keepAlways
            add(shot)
            XCTAssertTrue(exported.waitForNonExistence(timeout: 4))
        }

        choose(sample, "Countdown, title, and actions")
        choose(duration, "10 seconds")
        let title = app.staticTexts["Closes when the countdown ends"]
        let progress = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Progress")).firstMatch
        for action in ["Cancel", "Confirm"] {
            run.tap()
            waitForArrival(app.buttons[action])
            XCTAssertTrue(title.exists)
            XCTAssertTrue(progress.exists)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "Countdown before \(action)"
            shot.lifetime = .keepAlways
            add(shot)
            app.buttons[action].tap()
            XCTAssertTrue(title.waitForNonExistence(timeout: 3))
        }
        choose(duration, "2 seconds")
        run.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 1))
        XCTAssertTrue(title.waitForNonExistence(timeout: 4))

        let codeButton = app.buttons["code.Alert.duration"]
        reveal(codeButton)
        codeButton.tap()
        let code = app.staticTexts["sourceCode"]
        XCTAssertTrue(code.waitForExistence(timeout: 3))
        XCTAssertTrue(code.label.contains("// duration = seconds2"))
        XCTAssertTrue(code.label.contains("handle.countdown(seconds: seconds)"))
        app.buttons["Done"].tap()

        let first = app.buttons["run.Alert.confirmActions"]
        reveal(first)
        first.tap()
        waitForArrival(app.buttons["Cancel"])
        let persistentTitle = app.staticTexts["This is the title"]
        XCTAssertTrue(persistentTitle.exists)
        XCTAssertFalse(persistentTitle.waitForNonExistence(timeout: 3))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(persistentTitle.waitForNonExistence(timeout: 3))
    }

    func testStackedAlertReturnsToTheFirstLayer() {
        launch("en")
        app.buttons["tab.Alert"].tap()
        let run = app.buttons["run.Alert.stack"]
        reveal(run)
        run.tap()
        XCTAssertTrue(app.staticTexts["Alert 1"].waitForExistence(timeout: 3))
        // Covered alerts retain identically named controls; operate on the enabled foreground card.
        let enabled = NSPredicate(format: "isEnabled == true")
        let showAnother = app.buttons.matching(identifier: "Show another alert").matching(enabled).firstMatch
        let close = app.buttons.matching(identifier: "Close this alert").matching(enabled).firstMatch
        for level in 2...12 {
            tapAfterArrival(showAnother)
            XCTAssertTrue(app.staticTexts["Alert \(level)"].waitForExistence(timeout: 3))
            if level == 3 || level == 12 {
                waitForArrival(close)
                let screenshot = XCTAttachment(screenshot: app.screenshot())
                screenshot.name = "Alert stack · \(level) layers"
                screenshot.lifetime = .keepAlways
                add(screenshot)
            }
        }
        for level in stride(from: 12, through: 2, by: -1) {
            tapAfterArrival(close)
            XCTAssertTrue(app.staticTexts["Alert \(level)"].waitForNonExistence(timeout: 3))
            XCTAssertTrue(app.staticTexts["Alert \(level - 1)"].exists)
        }
        tapAfterArrival(showAnother)
        XCTAssertTrue(app.staticTexts["Alert 2"].waitForExistence(timeout: 3))
        tapAfterArrival(close)
        tapAfterArrival(close)
        XCTAssertTrue(app.staticTexts["Alert 1"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(run.isHittable)
    }

    func testFullScreenSheetKeepsItsHeadingAndDismissActionReachable() {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let layout = app.buttons["option.Sheet.placement.layout"]
        reveal(layout)
        layout.tap()
        app.buttons["Full screen"].tap()
        let run = app.buttons["run.Sheet.placement"]
        reveal(run)
        run.tap()
        let title = app.staticTexts["Sheet placement"]
        waitForArrival(title)
        XCTAssertLessThan(title.frame.minY, app.frame.height / 3)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Full screen sheet container and safe area"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        waitForArrival(title)
        XCTAssertTrue(app.frame.contains(title.frame))
        tapAfterArrival(app.buttons["Dismiss sheet"])
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
        // Rotation may move the original card below the shorter landscape viewport.
        reveal(run)
        XCTAssertTrue(run.isHittable)
    }

    func testStackedGlassToastsKeepTheirButtonsAndUpdateIndependently() {
        launch("zh-Hans", locale: "zh_CN")
        app.buttons["tab.Toast"].tap()
        let run = app.buttons["run.Toast.multiple"]
        reveal(run)
        run.tap()
        let first = app.buttons["标记已读 · 序曲.wav"]
        waitForArrival(first)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Stacked glass toast container boundaries"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        first.tap()
        XCTAssertTrue(app.staticTexts["序曲.wav 已读"].waitForExistence(timeout: 3))
        app.buttons["收起 访谈.m4a"].tap()
        XCTAssertTrue(app.buttons["收起 访谈.m4a"].waitForNonExistence(timeout: 3))
        tapAfterArrival(app.buttons["标记已读 · 尾声.wav"])
        XCTAssertTrue(app.staticTexts["尾声.wav 已读"].waitForExistence(timeout: 3))
        app.buttons["收起 序曲.wav"].tap()
        tapAfterArrival(app.buttons["收起 尾声.wav"])
        XCTAssertTrue(first.waitForNonExistence(timeout: 3))
        XCTAssertTrue(run.isHittable)
    }

    func testGlassToastReboundsDismissesAndKeepsItsCloseAction() {
        launch("en")
        app.buttons["tab.Toast"].tap()
        let run = app.buttons["run.Toast.locked"]
        reveal(run)
        run.tap()
        let message = app.staticTexts["Swipe up on this notification to close it."]
        waitForArrival(message)
        let resting = message.frame
        let finger = message.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: 60)),
                     withVelocity: .slow, thenHoldForDuration: 0.3)
        waitForArrival(message)
        XCTAssertEqual(message.frame.minY, resting.minY, accuracy: 1.5)
        XCTAssertTrue(app.buttons["Close"].isHittable)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Glass toast after drag and rebound"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        let start = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: message.frame.minX + 4, dy: app.buttons["Close"].frame.midY))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -60)),
                    withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(message.waitForNonExistence(timeout: 3))
        run.tap()
        tapAfterArrival(app.buttons["Close"])
        XCTAssertTrue(message.waitForNonExistence(timeout: 3))
    }

    func testGlassSheetReboundsDismissesAndReopensWithWorkingActions() {
        launch("zh-Hans", locale: "zh_CN")
        app.buttons["tab.Sheet"].tap()
        let run = app.buttons["run.Sheet.actions"]
        run.tap()
        let title = app.staticTexts["选择导出格式"]
        waitForArrival(title)
        let resting = title.frame
        let finger = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: 36)),
                     withVelocity: .slow, thenHoldForDuration: 0.3)
        waitForArrival(title)
        XCTAssertEqual(title.frame.minY, resting.minY, accuracy: 1.5)
        XCTAssertTrue(app.buttons["WAV"].isHittable)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Glass sheet after drag and rebound"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: 360)),
                     withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
        run.tap()
        tapAfterArrival(app.buttons["WAV"])
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["已选择 WAV"].waitForExistence(timeout: 3))
    }

    func testSheetNameActionsValidateCurrentInputAndCancel() throws {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let run = app.buttons["run.Sheet.form"]
        reveal(run)
        run.tap()
        let field = app.textFields["Filename"]
        tapAfterArrival(field)
        let original = try XCTUnwrap(field.value as? String)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: original.count))
        let save = app.buttons["Save name"]
        XCTAssertFalse(save.isEnabled)
        field.typeText("   ")
        XCTAssertFalse(save.isEnabled)
        field.typeText("Evening mix ")
        XCTAssertTrue(save.isEnabled)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "Sheet form · Shared save and cancel actions"
        image.lifetime = .keepAlways
        add(image)
        save.tap()
        XCTAssertTrue(app.staticTexts["New name · Evening mix"].waitForExistence(timeout: 3), app.debugDescription)
        XCTAssertTrue(field.waitForNonExistence(timeout: 3))

        run.tap()
        tapAfterArrival(app.buttons["Cancel"])
        XCTAssertTrue(field.waitForNonExistence(timeout: 3))
        XCTAssertTrue(run.isHittable)
    }

    func testSheetMixActionsSaveCurrentTogglesAndCancel() {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let option = app.buttons["option.Sheet.form.sample"]
        reveal(option)
        option.tap()
        app.buttons["Edit mixing options"].tap()
        let run = app.buttons["run.Sheet.form"]
        reveal(run)
        run.tap()
        tapAfterArrival(app.buttons["Cancel"])
        XCTAssertTrue(app.buttons["Save mix"].waitForNonExistence(timeout: 3))

        run.tap()
        let stereo = app.switches["Stereo"]
        waitForArrival(stereo)
        XCTAssertEqual(stereo.value as? String, "1")
        stereo.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertEqual(stereo.value as? String, "0")
        let normalization = app.switches["Normalize loudness"]
        XCTAssertEqual(normalization.value as? String, "1")
        normalization.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertEqual(normalization.value as? String, "0")
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "Sheet mix · Shared save and cancel actions"
        image.lifetime = .keepAlways
        add(image)
        app.buttons["Save mix"].tap()
        XCTAssertTrue(app.staticTexts["Mono · Normalization off"].waitForExistence(timeout: 3), app.debugDescription)
        XCTAssertTrue(stereo.waitForNonExistence(timeout: 3))
        XCTAssertTrue(run.isHittable)
    }

    func testSheetReopenKeepsItsDraftAndShowsItsSource() throws {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let run = app.buttons["run.Sheet.reuse"]
        reveal(run)
        run.tap()
        let field = app.textFields["Filename"]
        tapAfterArrival(field)
        field.typeText(" v2")
        let edited = try XCTUnwrap(field.value as? String)
        XCTAssertTrue(edited.contains("v2"))
        tapAfterArrival(app.buttons["Show this sheet again"])
        XCTAssertEqual(field.value as? String, edited)
        tapAfterArrival(app.buttons["Open second sheet"])
        tapAfterArrival(app.buttons["Back to the first sheet"])
        XCTAssertEqual(field.value as? String, edited)
        tapAfterArrival(app.buttons["Save name"])
        // Check immediately: the success toast only lasts two seconds.
        let saved = app.staticTexts[edited]
        XCTAssertTrue(saved.exists || saved.waitForExistence(timeout: 5))
        tapAfterArrival(app.buttons["code.Sheet.reuse"])
        let code = app.staticTexts["sourceCode"]
        XCTAssertTrue(code.waitForExistence(timeout: 3))
        XCTAssertTrue(code.label.contains("hud.openSheet"))
        XCTAssertTrue(code.label.contains("struct RenameForm"))
    }

    func testNativeSheetKeepsTypingAfterShowingAndOperatingToast() throws {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let run = app.buttons["run.Sheet.form"]
        reveal(run)
        run.tap()
        let field = app.textFields["Filename"]
        tapAfterArrival(field)
        field.typeText(" A")
        tapAfterArrival(app.buttons["Show notification"])
        XCTAssertTrue(app.staticTexts["You can keep typing"].waitForExistence(timeout: 3))
        field.typeText(" B")
        app.buttons["Dismiss notification"].tap()
        field.typeText(" C")
        app.buttons["Change sheet material"].tap()
        field.typeText(" D")
        app.buttons["Change sheet material"].tap()
        field.typeText(" E")
        app.buttons["Show alert"].tap()
        tapAfterArrival(app.buttons["Keep"])
        field.typeText(" F")
        XCTAssertTrue((field.value as? String ?? "").hasSuffix(" A B C D E F"))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 3))
    }

    func testUpdatingThenImmediatelyReopeningTheSameSheetID() {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let option = app.buttons["option.Sheet.reuse.sample"]
        reveal(option)
        option.tap()
        app.buttons["Update content by ID"].tap()
        let run = app.buttons["run.Sheet.reuse"]
        reveal(run)
        run.tap()
        tapAfterArrival(app.buttons["Update this sheet"])
        XCTAssertTrue(app.staticTexts["Content updated"].exists)
        tapAfterArrival(app.buttons["Close and reopen"])
        waitForArrival(app.staticTexts["Before the update"])
        app.buttons["Close"].tap()
        XCTAssertTrue(app.staticTexts["Before the update"].waitForNonExistence(timeout: 3))
    }

    func testNativeSheetMaterialsAndDetentsHaveReachableActionsAndMatchingSource() {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        for material in ["System glass", "Blur material", "Solid color", "Gradient", "Clear background", "Larger corners"] {
            let option = app.buttons["option.Sheet.style.sample"]
            reveal(option)
            option.tap()
            app.buttons[material].tap()
            let run = app.buttons["run.Sheet.style"]
            reveal(run)
            run.tap()
            let close = app.buttons["Dismiss sheet"]
            waitForArrival(close)
            if UIDevice.current.userInterfaceIdiom == .phone {
                XCTAssertGreaterThan(app.staticTexts["Sheet material"].frame.minY, app.frame.height / 2)
            }
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "Native sheet · \(material)"
            screenshot.lifetime = .keepAlways
            add(screenshot)
            close.tap()
            XCTAssertTrue(app.staticTexts["Sheet material"].waitForNonExistence(timeout: 3))
        }
        let layout = app.buttons["option.Sheet.placement.layout"]
        reveal(layout)
        layout.tap()
        app.buttons["Medium and large detents"].tap()
        let run = app.buttons["run.Sheet.placement"]
        reveal(run)
        run.tap()
        let title = app.staticTexts["Sheet placement"]
        waitForArrival(title)
        let before = title.frame
        let finger = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: -300)))
        waitForArrival(title)
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertLessThan(title.frame.minY, before.minY - 24)
        }
        app.buttons["Dismiss sheet"].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
        app.buttons["code.Sheet.placement"].tap()
        let code = app.staticTexts["sourceCode"]
        XCTAssertTrue(code.waitForExistence(timeout: 3))
        XCTAssertTrue(code.label.contains("sheetDetents = [.medium, .large]"))
    }

    func testNativeNestedSheetsReturnAndParentClosureDismissesBoth() {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let run = app.buttons["run.Sheet.stacking"]
        reveal(run)
        run.tap()
        tapAfterArrival(app.buttons["Open second sheet"])
        tapAfterArrival(app.buttons["Back to the first sheet"])
        XCTAssertTrue(app.staticTexts["Sheet 2"].waitForNonExistence(timeout: 3))
        tapAfterArrival(app.buttons["Open second sheet"])
        tapAfterArrival(app.buttons["Back to the first sheet"])
        tapAfterArrival(app.buttons["Close"])
        XCTAssertTrue(app.staticTexts["Sheet 1"].waitForNonExistence(timeout: 3))
        let option = app.buttons["option.Sheet.stacking.sample"]
        reveal(option)
        option.tap()
        app.buttons["Close parent"].tap()
        run.tap()
        tapAfterArrival(app.buttons["Open second sheet"])
        tapAfterArrival(app.buttons["Close both sheets"])
        XCTAssertTrue(app.staticTexts["Sheet 2"].waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Sheet 1"].exists)
        XCTAssertTrue(run.isHittable)
    }

    func testNativeSheetAlertCanCancelThenConfirmAndDismissBoth() {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let run = app.buttons["run.Sheet.confirm"]
        reveal(run)
        run.tap()
        tapAfterArrival(app.buttons["Remove draft"])
        tapAfterArrival(app.buttons["Keep"])
        XCTAssertTrue(app.buttons["Keep"].waitForNonExistence(timeout: 3))
        tapAfterArrival(app.buttons["Remove draft"])
        tapAfterArrival(app.buttons["Confirm removal"])
        XCTAssertTrue(app.staticTexts["Draft removed"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Remove draft"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(run.isHittable)
    }

    func testNativeSheetPreventsInteractiveDismissalAndScrollsLongText() {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let option = app.buttons["option.Sheet.background.sample"]
        reveal(option)
        option.tap()
        app.buttons["Prevent interactive dismissal"].tap()
        let run = app.buttons["run.Sheet.background"]
        reveal(run)
        run.tap()
        let title = app.staticTexts["Dismissal prevented"]
        waitForArrival(title)
        let finger = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: 360)))
        XCTAssertTrue(title.exists)
        tapAfterArrival(app.buttons["Close"])
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
        let transcript = app.buttons["run.Sheet.scroll"]
        reveal(transcript)
        transcript.tap()
        let heading = app.staticTexts["Live transcript"]
        let close = app.buttons["Finished reading"]
        waitForArrival(close)
        let initial = heading.frame
        let message = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Paragraph 1")).firstMatch
        XCTAssertTrue(message.exists)
        let messageTop = message.frame.minY
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: heading.frame.midX, dy: close.frame.minY - 28))
        let end = origin.withOffset(CGVector(dx: heading.frame.midX, dy: heading.frame.maxY + 28))
        start.press(forDuration: 0.05, thenDragTo: end)
        XCTAssertLessThan(message.frame.minY, messageTop - 12)
        XCTAssertEqual(heading.frame.minY, initial.minY, accuracy: 2)
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(heading.waitForNonExistence(timeout: 3))
    }

    func testLocalHostKeepsItsSessionAcrossNativeFullScreenPresentation() {
        launch("en", extraArguments: ["--cast-local-host"])
        app.buttons["tab.Sheet"].tap()
        let layout = app.buttons["option.Sheet.placement.layout"]
        reveal(layout)
        layout.tap()
        app.buttons["Full screen"].tap()
        let run = app.buttons["run.Sheet.placement"]
        reveal(run)
        for _ in 0..<2 {
            run.tap()
            tapAfterArrival(app.buttons["Dismiss sheet"])
            XCTAssertTrue(app.staticTexts["Sheet placement"].waitForNonExistence(timeout: 3))
            XCTAssertTrue(run.isHittable)
        }
    }

    func testNativeSheetFitsChangesOwnedByCustomContent() {
        launch("en")
        app.buttons["tab.Sheet"].tap()
        let run = app.buttons["run.Sheet.customContent"]
        reveal(run)
        run.tap()
        let title = app.staticTexts["Clip preview"]
        let toggle = app.buttons["Resize preview"]
        waitForArrival(toggle)
        let compact = title.frame.minY
        toggle.tap()
        waitForArrival(toggle)
        // A centered iPad sheet grows in both directions.
        XCTAssertLessThan(title.frame.minY, compact - 40)
        toggle.tap()
        waitForArrival(toggle)
        XCTAssertEqual(title.frame.minY, compact, accuracy: 2)
        app.buttons["Dismiss"].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
    }

    private var visibleCards: CGRect {
        let viewport = app.scrollViews["catalog.scroll"].frame.intersection(app.frame)
        let top = max(viewport.minY, app.buttons["tab.Capsule"].frame.maxY + 8)
        return CGRect(x: viewport.minX, y: top, width: viewport.width, height: viewport.maxY - top)
    }

    private func chooseConfirmation(_ option: String, _ value: String) {
        let menu = app.buttons["option.Alert.confirmActions." + option]
        reveal(menu)
        menu.tap()
        app.buttons[value].tap()
    }

    private func swipeCards(forward: Bool, rightToLeft: Bool = false) {
        let cards = visibleCards
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let toLeft = forward != rightToLeft
        let start = origin.withOffset(CGVector(dx: cards.minX + cards.width * (toLeft ? 0.8 : 0.2), dy: cards.midY))
        let end = origin.withOffset(CGVector(dx: cards.minX + cards.width * (toLeft ? 0.2 : 0.8), dy: cards.midY))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
    }

    private func dragContent(by distance: CGFloat) {
        let cards = visibleCards
        let start = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: cards.midX, dy: cards.midY - distance / 2))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)),
                    withVelocity: .slow, thenHoldForDuration: 0.25)
    }

    private func reveal(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<18 {
            let visible = visibleCards.insetBy(dx: 0, dy: 24)
            let frame = element.exists ? element.frame : .null
            if !frame.isEmpty, visible.contains(CGPoint(x: frame.midX, y: frame.midY)), element.isHittable { return }
            let limit = visible.height * 0.55
            let distance = frame.isEmpty ? -limit : min(limit, max(-limit, visible.midY - frame.midY))
            dragContent(by: distance)
        }
        XCTFail("Could not reach \(element)", file: file, line: line)
    }
}
