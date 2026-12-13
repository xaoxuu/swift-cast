#if os(macOS)
import AppKit
import SwiftUI
import Testing
import Cast

@MainActor
struct NativeSheetWindowTests {
    @Test func sameIDInTwoNativeWindowsSurvivesClosingTheFirstHost() async throws {
        _ = NSApplication.shared
        var firstPresenter: CastPresenter?
        var secondPresenter: CastPresenter?
        let firstWindow = mount { firstPresenter = $0 }
        let secondWindow = mount { secondPresenter = $0 }
        defer {
            firstWindow.close()
            secondWindow.close()
        }
        try #require(await waitUntil { firstPresenter != nil && secondPresenter != nil })
        let first = try #require(firstPresenter)
        let second = try #require(secondPresenter)
        var request = CastPresentation.sheet(CastContent("First"))
        request.options.layout.sheetLayout = .fullScreen // macOS uses a native sheet for this route.
        let firstHandle = try first.show(request, id: "draft").get()
        let secondHandle = try second.show(.sheet("Second"), id: "draft").get()
        try #require(await waitUntil { firstWindow.attachedSheet != nil && secondWindow.attachedSheet != nil })
        let secondSheet = try #require(secondWindow.attachedSheet)
        #expect(firstWindow.attachedSheet !== secondSheet)

        firstWindow.contentView = nil
        try #require(await waitUntil { !firstHandle.isVisible && firstWindow.attachedSheet == nil })
        firstHandle.dismiss()
        try secondHandle.update("Still editing").get()
        #expect(secondWindow.attachedSheet === secondSheet)
        #expect(second.find(id: "draft", kind: .sheet) === secondHandle)
        secondHandle.dismiss()
        #expect(await waitUntil { secondWindow.attachedSheet == nil })
    }

    private func mount(_ start: @escaping @MainActor (CastPresenter) -> Void) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 360),
                              styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.alphaValue = 0
        window.contentView = NSHostingView(rootView: CastHost { presenter in
            Text("Window").onAppear { start(presenter) }
        })
        window.orderFront(nil)
        return window
    }

    private func waitUntil(_ ready: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(5)
        while !ready(), ContinuousClock.now < deadline { try? await Task.sleep(for: .milliseconds(20)) }
        return ready()
    }
}
#endif
