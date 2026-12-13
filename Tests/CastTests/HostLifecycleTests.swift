import Testing
@testable import Cast

@MainActor
struct HostLifecycleTests {
    @Test func windowStacksModalsInPresentationOrderAcrossScopes() throws {
        let scene = CastPresenter()
        let page = CastPresenter()
        let overlay = CastOverlay(scene)
        overlay.add(page)
        let sheet = try scene.show(.sheet(CastContent("Draft"))).get()
        let first = try page.show(.alert(CastContent("Page")), id: "confirm").get()
        let second = try scene.show(.alert(CastContent("Window")), id: "confirm").get()

        first.update(CastContent("Updated page"))
        #expect(overlay.topModal?.handle === second)
        second.dismiss()
        #expect(overlay.topModal?.handle === first)
        page.setHostActive(false)
        overlay.remove(page)
        #expect(overlay.topModal?.handle === sheet)
        #expect(!first.isVisible)
        overlay.disconnect()
        #expect(!sheet.isVisible)
        #expect(throws: CastError.unavailableHost) { try scene.show(.toast("Late reply")).get() }
    }

    @Test func closingHostCancelsReentrantPresentationAndOldHandles() throws {
        let presenter = CastPresenter()
        var alert = CastPresentation.alert(CastContent("确认"))
        alert.options.onDismiss = { presenter.show(.toast("过期请求")) }
        let old = try presenter.show(alert, id: "action").get()
        presenter.setHostActive(false)
        #expect(presenter.visibleEntries.isEmpty)
        presenter.setHostActive(true)
        let next = try presenter.show(alert, id: "action").get()
        old.dismiss()
        #expect(presenter.find(id: "action", kind: .alert) === next)
        presenter.setHostActive(false)
    }

    @Test func nativeSheetDoesNotReceiveCustomBackdropTaps() throws {
        let presenter = CastPresenter()
        var intercepted = 0
        var sheet = CastPresentation.sheet(CastContent("面板"))
        sheet.options.onBackgroundTap = { _ in intercepted += 1 }
        presenter.show(sheet)
        let alert = try presenter.show(.alert(CastContent("弹窗"))).get()
        presenter.backgroundTapped()
        #expect(intercepted == 0)
        alert.dismiss()
        presenter.backgroundTapped()
        #expect(intercepted == 0)
        #expect(presenter.visibleEntries.count == 1)
    }

    @Test func sheetDismissGestureSettingFollowsItsInstance() throws {
        let presenter = CastPresenter()
        var request = CastPresentation.sheet(CastContent("编辑中"))
        request.options.isRemovable = false
        let sheet = try presenter.openSheet(id: "draft") { request }.get()
        let entry = try #require(presenter.entry(id: "draft", kind: .sheet))
        #expect(!entry.presentation.options.isRemovable)
        sheet.setRemovable(true)
        #expect(entry.presentation.options.isRemovable)
        sheet.dismiss()
        let replacement = try presenter.show(.sheet(CastContent("新的草稿")), id: "draft").get()
        sheet.setRemovable(false)
        #expect(presenter.entry(id: "draft", kind: .sheet)?.presentation.options.isRemovable == true)
        #expect(replacement.isVisible)
    }

    @Test func positionLookupTracksTheSharedInstance() throws {
        let presenter = CastPresenter()
        AppContext.hosts.add(presenter)
        defer { AppContext.hosts.remove(presenter) }

        let id = "recording-status"
        let original = try presenter.show(.capsule(CastContent("录制中"), position: .bottom), id: id).get()
        let target = try #require(presenter.capsules(at: .bottom).first)
        #expect(target === original)
        target.modify { $0.message = "已暂停" }
        #expect(presenter.entry(id: id, kind: .capsule)?.content?.message == "已暂停")
        original.update(CastContent("已结束"))
        #expect(target.model(as: CastContent.self)?.message == "已结束")

        original.dismiss()
        let replacement = try presenter.show(.capsule(CastContent("再次录制")), id: id).get()
        target.dismiss()
        #expect(presenter.find(id: id, kind: .capsule) === replacement)
    }

    #if !os(iOS)
    @Test func componentProvidersUseTheSelectedHost() {
        let first = CastPresenter()
        let second = CastPresenter()
        AppContext.hosts.add(first)
        AppContext.hosts.add(second)
        defer {
            AppContext.workspace = nil
            AppContext.hosts.remove(first)
            AppContext.hosts.remove(second)
        }

        AppContext.workspace = first
        Toast("加载中", id: "sync")
        Toast("已完成", id: "sync")
        Capsule("录制中", position: .bottom)
        Alert(.warning("注意"))
        var sheet = CastContent("选项")
        sheet.actions = [CastAction("完成")]
        Sheet(sheet, id: "options")
        #expect(first.visibleEntries.count == 4)
        #expect(first.entry(id: "sync", kind: .toast)?.content?.message == "已完成")

        AppContext.workspace = second
        Toast("另一个窗口", id: "sync")
        #expect(AppContext.findAll(id: "sync", kind: .toast).count == 2)
        #expect(second.visibleEntries.count == 1)
        first.dismissAll()
        second.dismissAll()
    }
    #endif
}
