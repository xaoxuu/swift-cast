import Cast
import SwiftUI
import XCTest

// A hostless XCTest window on iOS 18.1 can miss SwiftUI appearance callbacks during push/pop.
@MainActor
final class PageLifecycleTests: XCTestCase {
    func testReturningToPagePreservesViewStateAndUsesAFreshPresenter() async throws {
        let appeared = expectation(description: "Page appeared")
        let left = expectation(description: "Original HUD ended when its page left")
        let returned = expectation(description: "Page returned")
        var sessions: [(UUID, CastPresenter, CastHandle)] = []
        let page = UIHostingController(rootView: CastHost { presenter in
            PageProbe { stateID in
                var item = CastPresentation.toast(.loading("页面状态"))
                if sessions.isEmpty { item.options.onDismiss = { left.fulfill() } }
                let handle: CastHandle
                do {
                    handle = try presenter.show(item, id: "page").get()
                } catch {
                    return XCTFail("Unable to show the page toast: \(error)")
                }
                sessions.append((stateID, presenter, handle))
                if sessions.count == 1 { appeared.fulfill() }
                if sessions.count == 2 { returned.fulfill() }
            }
        })
        let navigation = UINavigationController(rootViewController: page)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = navigation
        window.isHidden = false
        defer { window.isHidden = true }
        await fulfillment(of: [appeared], timeout: 3)
        navigation.pushViewController(UIViewController(), animated: false)
        await fulfillment(of: [left], timeout: 3)
        navigation.popViewController(animated: false)
        await fulfillment(of: [returned], timeout: 3)
        guard sessions.count >= 2 else { return XCTFail("Missing the returning page") }
        let (oldID, original, oldHandle) = sessions[0]
        let (newID, newHost, current) = sessions[1]
        XCTAssertEqual(oldID, newID)
        XCTAssertFalse(original === newHost)
        XCTAssertFalse(oldHandle.isVisible)
        XCTAssertThrowsError(try original.show(.toast("晚到的任务")).get())
        XCTAssertTrue(current.isVisible)
    }
}

private struct PageProbe: View {
    @State private var stateID = UUID()
    let arrived: (UUID) -> Void
    var body: some View { Text("业务页面").onAppear { arrived(stateID) } }
}
