import XCTest

extension XCTestCase {
    @MainActor func goBackFromSource(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let back = app.buttons["BackButton"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 3), app.debugDescription, file: file, line: line)
        back.tap()
        XCTAssertTrue(app.staticTexts["sourceCode"].waitForNonExistence(timeout: 3), file: file, line: line)
    }

    // A moving control can change coordinates between XCTest's lookup and its synthesized tap.
    // These flows exercise the controls after arrival. CardMotionTests covers the intervening frames.
    @MainActor func tapAfterArrival(_ element: XCUIElement) {
        waitForArrival(element)
        element.tap()
    }

    @MainActor func waitForArrival(_ element: XCUIElement) {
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
        wait(for: [settled], timeout: 5)
    }
}
