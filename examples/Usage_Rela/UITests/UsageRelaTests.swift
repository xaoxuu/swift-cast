import XCTest

@MainActor
final class UsageRelaTests: XCTestCase {
    private let app = XCUIApplication()

    func testNetworkErrorsShareAppearanceAndRetryUpdatesOneToast() {
        app.launch()
        run("network")
        let error = app.staticTexts["feedback.error"]
        XCTAssertTrue(error.waitForExistence(timeout: 4))
        XCTAssertEqual(error.label, "网络连接失败，请稍后重试")
        capture("可重试的网络错误")
        app.buttons["重试"].tap()
        let feedback = app.staticTexts["feedback.message"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 3))
        XCTAssertEqual(feedback.label, "正在重连")
        XCTAssertFalse(error.exists)
        waitForResult("网络已恢复", in: "network")
        XCTAssertEqual(feedback.label, "网络已恢复")
        XCTAssertEqual(app.staticTexts.matching(identifier: "feedback.message").count, 1)
        XCTAssertTrue(feedback.waitForNonExistence(timeout: 5))

        pressInList("模拟列表加载失败")
        // The four-second toast may already be visible when XCTest finishes the tap.
        let listError = app.staticTexts.matching(identifier: "feedback.error")
            .matching(NSPredicate(format: "label == %@", "直播列表加载失败")).firstMatch
        XCTAssertTrue(listError.exists || listError.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["重试"].exists)
        capture("列表加载错误")
    }

    func testMicQueueCanCancelAndCallsTheSameSeatSheet() {
        app.launch()
        run("seat")
        let sheet = app.descendants(matching: .any)["rela.sheet"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 3))
        waitForArrival(app.buttons["确定"])
        capture("上麦确认")
        app.buttons["取消"].tap()
        waitForResult("已取消上麦", in: "seat")

        run("queue")
        let queueNotice = app.staticTexts["主播开启了排麦模式"]
        XCTAssertTrue(queueNotice.waitForExistence(timeout: 3))
        let screen = app.windows.firstMatch.frame
        XCTAssertEqual(queueNotice.frame.midY, screen.midY, accuracy: screen.height * 0.15)
        pressInList("申请排麦")
        waitForResult("前面还有 2 人", in: "queue")
        pressInList("取消排麦")
        waitForResult("已取消排麦", in: "queue")
        XCTAssertFalse(app.buttons["模拟前一位上麦"].exists)
        XCTAssertFalse(sheet.exists)

        pressInList("申请排麦")
        pressInList("模拟前一位上麦")
        waitForResult("前面还有 1 人", in: "queue")
        pressInList("模拟前一位上麦")
        XCTAssertTrue(sheet.waitForExistence(timeout: 3))
        tapAfterArrival(app.buttons["确定"])
        waitForResult("已上麦", in: "queue")
    }

    func testBothInvitationActionsAndButtonlessLiveBanner() {
        app.launch()
        run("invitation")
        let banner = app.descendants(matching: .any)["live.banner"].firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: 4))
        capture("好友直播邀请")
        tapAfterArrival(app.buttons["忽略"])
        waitForResult("已忽略邀请", in: "invitation")
        run("invitation")
        tapAfterArrival(app.buttons["去看看"])
        waitForResult("正在观看小满的直播", in: "invitation")

        run("live")
        XCTAssertTrue(app.staticTexts["你关注的主播开播啦"].waitForExistence(timeout: 3))
        XCTAssertTrue(banner.exists)
        XCTAssertEqual(banner.buttons.count, 0)
        XCTAssertTrue(banner.waitForNonExistence(timeout: 7))
    }

    func testConfirmationAndAcknowledgementAtAccessibilitySize() {
        app.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        run("unfollow")
        XCTAssertTrue(app.staticTexts["确定不再关注她了吗？"].waitForExistence(timeout: 3))
        app.buttons["取消"].tap()
        waitForResult("仍在关注", in: "unfollow")
        run("unfollow")
        waitForArrival(app.buttons["取消关注"])
        capture("大字号取关确认")
        app.buttons["取消关注"].tap()
        waitForResult("已取消关注", in: "unfollow")

        run("kicked")
        let dialog = app.descendants(matching: .any)["rela.alert"].firstMatch
        XCTAssertTrue(dialog.waitForExistence(timeout: 3))
        XCTAssertEqual(dialog.buttons.count, 1)
        app.buttons["我知道了"].tap()
        waitForResult("已退出直播间", in: "kicked")
        run("seat")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        waitForArrival(app.buttons["确定"])
        capture("大字号横屏上麦")
        tapAfterArrival(app.buttons["确定"])
        XCTAssertTrue(app.buttons["确定"].waitForNonExistence(timeout: 3), app.debugDescription)
        XCUIDevice.shared.orientation = .portrait
        waitForResult("已上麦", in: "seat")
    }

    func testBroadcastProgressAndBottomCapture() {
        app.launch()
        let screen = app.windows.firstMatch.frame
        run("broadcast")
        let stages = ["正在准备开播", "正在连接直播服务", "已开播"]
        let progress = app.staticTexts.matching(NSPredicate(format: "label IN %@", stages)).firstMatch
        XCTAssertTrue(app.staticTexts["正在准备开播"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["正在连接直播服务"].waitForExistence(timeout: 3))
        XCTAssertLessThan(progress.frame.midY, screen.midY)
        waitForResult("已开播", in: "broadcast")
        run("capture")
        XCTAssertTrue(app.staticTexts["视频采集已开启"].waitForExistence(timeout: 2))
        XCTAssertGreaterThan(app.staticTexts["视频采集已开启"].frame.midY, screen.midY)
    }

    func testEverySourceOpensTheCompiledCallAndDesign() {
        app.launch()
        let matches = [
            ("broadcast", "func startBroadcast", "theme[native: .capsule]"),
            ("queue", "func joinQueue", "RelaRoomSheet"),
            ("capture", "func startCapture", "theme[native: .capsule]"),
            ("unfollow", "func confirmUnfollow", "RelaConfirmationCard"),
            ("kicked", "func showRemoval", "RelaConfirmationCard"),
            ("seat", "func confirmSeat", "RelaRoomSheet"),
            ("invitation", "func inviteToWatch", "RelaLiveBanner"),
            ("live", "func notifyLive", "RelaLiveBanner"),
            ("network", "func showNetworkFailure", "RelaFeedbackToast")
        ]
        for (id, call, design) in matches {
            pressInList("source." + id)
            let code = app.staticTexts["sourceCode"]
            XCTAssertTrue(code.waitForExistence(timeout: 4))
            XCTAssertTrue(code.label.contains(call), id)
            XCTAssertTrue(code.label.contains(design), id)
            if id == "network" {
                app.buttons["完整文件"].tap()
                XCTAssertTrue(code.label.contains("final class LiveRoomExamples"))
            }
            goBackFromSource(in: app)
            XCTAssertEqual(app.buttons["run." + id].value as? String ?? "", "", "阅读源码时运行了 " + id)
        }
    }

    func testSourceScrollUsesWindowEdgesAndKeepsCodeInsideTheSafeArea() {
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        app.launch()
        pressInList("source.capture")
        let code = app.staticTexts["sourceCode"]
        let scroll = app.scrollViews.containing(.staticText, identifier: "sourceCode").firstMatch
        let picker = app.segmentedControls.firstMatch
        XCTAssertTrue(code.waitForExistence(timeout: 3))
        app.buttons["完整文件"].tap()
        XCTAssertTrue(code.label.contains("final class LiveRoomExamples"))
        waitForArrival(picker)
        let pickerInset = picker.frame.minX - code.frame.minX

        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            waitForArrival(picker)
            let window = app.windows.firstMatch.frame
            XCTAssertEqual(window.width > window.height, orientation.isLandscape)
            let viewport = scroll.frame
            XCTAssertEqual(viewport.minX, window.minX, accuracy: 1)
            XCTAssertEqual(viewport.maxX, window.maxX, accuracy: 1)
            XCTAssertEqual(viewport.maxY, window.maxY, accuracy: 1)
            XCTAssertLessThan(viewport.minY, picker.frame.maxY)
            XCTAssertEqual(picker.frame.minX - code.frame.minX, pickerInset, accuracy: 1)
            XCTAssertGreaterThan(code.frame.minY, picker.frame.maxY)
        }

        let start = code.frame
        if start.width > scroll.frame.width {
            scroll.swipeLeft()
            XCTAssertLessThan(code.frame.minX, start.minX - 8)
        }
        scroll.swipeUp()
        XCTAssertLessThan(code.frame.minY, start.minY - 8)
        capture("源码页横屏滚动")
        picker.buttons["仅此示例"].tap()
        XCTAssertFalse(code.label.contains("final class LiveRoomExamples"))
    }

    private func run(_ example: String) { pressInList("run." + example) }

    private func pressInList(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id]
        scrollTo(button)
        guard button.exists, button.isHittable else {
            capture("目录按钮不可见 " + id)
            XCTFail(id + "\n" + app.debugDescription, file: file, line: line)
            return
        }
        button.tap()
    }

    private func scrollTo(_ button: XCUIElement) {
        guard !button.exists || !button.isHittable else { return }
        let list = app.collectionViews.firstMatch
        for _ in 0..<4 {
            list.swipeDown()
            if button.exists && button.isHittable { return }
        }
        for _ in 0..<6 {
            list.swipeUp()
            if button.exists && button.isHittable { return }
        }
    }

    private func waitForResult(_ text: String, in example: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons["run." + example]
        if !button.exists { scrollTo(button) }
        // A single accessibility snapshot after rotation can outlast the predicate timeout.
        if button.exists, button.value as? String == text { return }
        let matches = NSPredicate(format: "value == %@", text)
        let outcome = XCTNSPredicateExpectation(predicate: matches, object: button)
        guard XCTWaiter.wait(for: [outcome], timeout: 15) == .completed else {
            capture("操作结果 " + example)
            XCTFail("Expected \(text)\n" + app.debugDescription, file: file, line: line)
            return
        }
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }
}
