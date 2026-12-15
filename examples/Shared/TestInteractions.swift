import XCTest

extension XCTestCase {
    @MainActor func goBackFromSource(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        // The source page has one navigation button. Its system identifier varies by OS.
        let back = app.navigationBars.buttons.element
        guard back.waitForExistence(timeout: 3) else {
            return XCTFail("Missing source navigation button: \(app.debugDescription)", file: file, line: line)
        }
        back.tap()
        XCTAssertTrue(app.staticTexts["sourceCode"].waitForNonExistence(timeout: 3), file: file, line: line)
    }

    // A moving control can change coordinates between XCTest's lookup and its synthesized tap.
    // These flows exercise the controls after arrival. CardMotionTests covers the intervening frames.
    @MainActor func tapAfterArrival(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        waitForArrival(element, file: file, line: line)
        element.tap()
    }

    @MainActor func waitForArrival(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        var lastFrame = CGRect.null
        var lastMove = ProcessInfo.processInfo.systemUptime
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            guard element.exists, element.isHittable else { return false }
            let frame = element.frame.integral
            let now = ProcessInfo.processInfo.systemUptime
            if frame != lastFrame {
                lastFrame = frame
                lastMove = now
            }
            return now - lastMove >= 0.12
        }, object: nil)
        if XCTWaiter.wait(for: [settled], timeout: 15) != .completed {
            XCTFail("Control did not settle: \(element), last frame: \(lastFrame)", file: file, line: line)
        }
    }
}
