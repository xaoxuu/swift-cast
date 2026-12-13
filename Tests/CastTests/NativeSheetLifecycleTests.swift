import SwiftUI
import Testing
@testable import Cast

@MainActor
struct NativeSheetLifecycleTests {
    @Test func oldSceneDismissalCannotCloseASheetMovedToAnotherScene() throws {
        let host = CastPresenter()
        let firstWindow = CastOverlay(host), secondWindow = CastOverlay()
        let page = CastPresenter()
        firstWindow.add(page)
        let handle = try host.show(.sheet("Moving draft")).get()
        let old = try #require(firstWindow.sheets.nativeItem(fullScreen: false))
        let remaining = try page.show(.sheet("Stays here")).get()
        firstWindow.remove(host)
        secondWindow.add(host)
        firstWindow.sheets.dismissInteractively(old.id)
        firstWindow.sheets.didDismiss(old.id)
        #expect(handle.isVisible)
        #expect(secondWindow.sheets.item?.entry.handle === handle)
        #expect(firstWindow.sheets.item?.entry.handle === remaining)
        #expect(firstWindow.sheets.item?.entry.sheetParent == nil)
        secondWindow.remove(host)
        firstWindow.add(host)
        firstWindow.sheets.didDismiss(old.id)
        #expect(firstWindow.sheets.item?.child.item?.entry.handle === handle)
        remaining.dismiss()
        #expect(!handle.isVisible)
    }

    @Test func replacementWaitsForNativeDismissalAndIgnoresOldCompletion() throws {
        let host = CastPresenter()
        let overlay = CastOverlay(host)
        var callbacks = 0
        var request = CastPresentation.sheet(CastContent("A"))
        request.options.onDismiss = { callbacks += 1 }
        let first = try host.show(request, id: "draft").get()
        let oldSession = try #require(overlay.sheets.nativeItem(fullScreen: false))
        first.dismiss()
        let next = try host.show(.sheet("B"), id: "draft").get()
        #expect(overlay.sheets.item == nil)
        #expect(overlay.sheets.presented === oldSession)
        #expect(callbacks == 1)
        overlay.sheets.didDismiss(oldSession.id)
        #expect(overlay.sheets.item?.entry.handle === next)
        overlay.sheets.didDismiss(oldSession.id)
        first.dismiss()
        #expect(next.isVisible)
        #expect(callbacks == 1)
    }

    @Test func synchronousDismissBeforeFirstLayoutDoesNotBlockReopening() throws {
        let host = CastPresenter()
        let overlay = CastOverlay(host)
        let first = try host.show(.sheet("Old"), id: "draft").get()
        let old = try #require(overlay.sheets.item)
        first.dismiss()
        let next = try host.show(.sheet("New"), id: "draft").get()
        #expect(overlay.sheets.nativeItem(fullScreen: false)?.entry.handle === next)
        overlay.sheets.didDismiss(old.id)
        #expect(next.isVisible)
    }

    @Test func interactiveDismissalReentryPreservesNewInstance() throws {
        let host = CastPresenter()
        let overlay = CastOverlay(host)
        var callbacks = 0
        var request = CastPresentation.sheet(CastContent("A"))
        request.options.onDismiss = {
            callbacks += 1
            host.show(.sheet("B"), id: "draft")
        }
        let first = try host.show(request, id: "draft").get()
        let session = try #require(overlay.sheets.nativeItem(fullScreen: false))
        overlay.sheets.dismissInteractively(session.id)
        let next = try #require(host.find(id: "draft", kind: .sheet))
        overlay.sheets.didDismiss(session.id)
        #expect(next !== first)
        #expect(overlay.sheets.item?.entry.handle === next)
        #expect(callbacks == 1)
    }

    @Test func topDismissalKeepsParentAndParentDismissalClosesAcrossScopes() throws {
        let scene = CastPresenter(), page = CastPresenter(), otherWindow = CastPresenter()
        let overlay = CastOverlay(scene)
        let otherOverlay = CastOverlay(otherWindow)
        overlay.add(page)
        let other = try otherWindow.show(.sheet("Other"), id: "draft").get()
        let parent = try scene.show(.sheet("Draft"), id: "draft").get()
        let session = try #require(overlay.sheets.item)
        let child = try page.show(.sheet("Child")).get()
        let childSession = try #require(session.child.nativeItem(fullScreen: false))
        session.child.dismissInteractively(childSession.id)
        session.child.didDismiss(childSession.id)
        #expect(!child.isVisible)
        #expect(parent.isVisible)
        #expect(overlay.sheets.item === session)
        let nextChild = try page.show(.sheet("Second child")).get()
        parent.dismiss()
        #expect(!nextChild.isVisible)
        #expect(other.isVisible)
        #expect(otherOverlay.sheets.item?.entry.handle === other)
        #expect(page.visibleEntries.isEmpty)
    }

    @Test func descendantsEndBeforeReentrantParentCallbackAndHostShutdownRejectsReentry() throws {
        let host = CastPresenter()
        let overlay = CastOverlay(host)
        var completions = 0
        var parent = CastPresentation.sheet(CastContent("Parent"))
        parent.options.onDismiss = {
            completions += 1
            host.show(.sheet("Replacement"), id: "replacement")
        }
        let handle = try host.show(parent).get()
        let original = try #require(overlay.sheets.nativeItem(fullScreen: false))
        var child = CastPresentation.sheet(CastContent("Child"))
        child.options.onDismiss = { completions += 1 }
        let childHandle = try host.show(child).get()
        handle.dismiss()
        #expect(!childHandle.isVisible)
        #expect(completions == 2)
        overlay.sheets.didDismiss(original.id)
        #expect(overlay.sheets.nativeItem(fullScreen: false)?.entry.businessID == "replacement")
        host.setHostActive(false)
        #expect(host.visibleEntries.isEmpty)
        overlay.sheets.didDismiss(try #require(overlay.sheets.presented?.id))
        #expect(overlay.sheets.item == nil)
    }

    @Test func updatingAndReopeningKeepsNativeSessionAndDetentsInherit() throws {
        let host = CastPresenter()
        host.configuration[layout: .sheet].sheetDetents = [.medium, .large]
        let overlay = CastOverlay(host)
        var builds = 0
        func open() throws -> CastHandle {
            try host.openSheet(id: "draft") {
                builds += 1
                return .sheet("Draft")
            }.get()
        }
        let first = try open()
        let session = try #require(overlay.sheets.item)
        try first.update("Updated").get()
        #expect(try open() === first)
        #expect(builds == 1)
        #expect(overlay.sheets.item === session)
        #expect(host.layout(for: session.entry)[\.sheetDetents] == [.medium, .large])
    }
}
