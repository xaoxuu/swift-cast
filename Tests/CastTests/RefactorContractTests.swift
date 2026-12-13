import SwiftUI
import Testing
@testable import Cast

@MainActor
struct RefactorContractTests {
    @Test func refreshingKeepsDeadlineAndExplicitRenewalReplacesIt() async throws {
        let (waits, clock) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        var ticks = waits.makeAsyncIterator()
        let host = CastPresenter(sleep: { _ in await withCheckedContinuation { clock.yield($0) } })
        var content = CastContent("下载")
        content.duration = .seconds(3)
        let handle = try host.show(.toast(content)).get()
        let old = try #require(host.entries.first?.timeout)
        let initial = await ticks.next()
        content.message = "下载 50%"
        handle.update(content)
        #expect(host.entries.first?.timeout == old)
        handle.update(content, restartTimeout: true)
        initial?.resume()
        await old.value
        #expect(handle.isVisible)
        let renewed = try #require(host.entries.first?.timeout)
        let next = await ticks.next()
        next?.resume()
        await renewed.value
        #expect(!handle.isVisible)
        clock.finish()
    }

    @Test func cancelledDragRestartsTimeoutAndUpdatesDuringDragStayPaused() async throws {
        let (waits, clock) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        var ticks = waits.makeAsyncIterator()
        let host = CastPresenter(sleep: { _ in await withCheckedContinuation { clock.yield($0) } })
        let handle = try host.show(.toast("Toast")).get()
        let entry = try #require(host.entries.first)
        let previous = try #require(entry.timeout)
        let old = await ticks.next()
        host.drag(entry, active: true)
        handle.update(.success("更新"))
        #expect(entry.timeout == nil)
        old?.resume()
        await previous.value
        #expect(handle.isVisible)
        host.drag(entry, active: false)
        let restarted = try #require(entry.timeout)
        (await ticks.next())?.resume()
        await restarted.value
        #expect(!handle.isVisible)
        clock.finish()
    }

    @Test func scopedShortcutsAndCallbacksStayWithTheirHost() async throws {
        let origin = CastPresenter(), editor = CastPresenter()
        let id = UUID().uuidString
        let delayed = AppContext.withPresenter(origin) {
            Task { @MainActor in Toast("A", id: id) }
        }
        AppContext.withPresenter(editor) { Toast("B", id: id) }
        _ = await delayed.value
        #expect(origin.entry(id: id, kind: .toast)?.content?.message == "A")
        #expect(editor.entry(id: id, kind: .toast)?.content?.message == "B")
        var sheet = CastPresentation.sheet(CastContent())
        sheet.options.onDismiss = { Toast("done", id: "result") }
        let handle = try origin.show(sheet).get()
        AppContext.withPresenter(editor) { handle.dismiss() }
        #expect(origin.find(id: "result", kind: .toast) != nil)
        #expect(editor.find(id: "result", kind: .toast) == nil)
        origin.setHostActive(false)
        AppContext.withPresenter(origin) { Toast("过期") }
        #expect(origin.entries.isEmpty)
        #expect(editor.find(id: id, kind: .toast) != nil)
    }

    @Test func findScopesEachCallbackAndClosedHostsSkipInitialization() {
        let origin = CastPresenter(), editor = CastPresenter()
        AppContext.hosts.add(origin)
        AppContext.hosts.add(editor)
        defer {
            AppContext.hosts.remove(origin)
            AppContext.hosts.remove(editor)
        }
        let id = UUID().uuidString
        for host in [origin, editor] {
            AppContext.withPresenter(host) { Toast("正在导出", id: id) }
        }
        AppContext.withPresenter(editor) {
            AppContext.findAll(id: id, kind: .toast) { _ in Alert("完成", id: id) }
        }
        #expect(origin.find(id: id, kind: .alert) != nil)
        #expect(editor.find(id: id, kind: .alert) != nil)
        origin.setHostActive(false)
        var creations = 0
        AppContext.withPresenter(origin) {
            origin.openSheet(id: id) { creations += 1; return .sheet(CastContent()) }
        }
        #expect(creations == 0)
    }

    @Test func openingWhilePausedPreservesTheExistingFormAndItsActions() throws {
        let host = CastPresenter()
        var creations = 0
        func open() -> CastResult {
            host.openSheet(id: "form") {
                creations += 1
                var form = CastContent(title: "表单")
                form.actions = [CastAction("提交", id: "save")]
                return .sheet(form)
            }
        }
        let first = try open().get()
        host.allowsNewPresentations = false
        let again = try open().get()
        #expect(again === first)
        #expect(creations == 1)
        #expect(host.entry(id: "form", kind: .sheet)?.content?.actions.count == 1)
        #expect(throws: CastError.presentationsDisabled) { try host.show(.toast("另外一条")).get() }
        first.modify { $0.title = "修改后的标题" }
        #expect(host.entry(id: "form", kind: .sheet)?.content?.title == "修改后的标题")
        first.dismiss()
        #expect(throws: CastError.presentationsDisabled) { try open().get() }
        #expect(creations == 1)
    }

    @Test func queuedCancellationAndPositionLookupPreserveOrder() throws {
        let host = CastPresenter()
        let first = try host.show(.capsule(.loading("A"))).get()
        var pending = CastPresentation.capsule(.loading("B"), queued: true)
        var dismissals = 0
        pending.options.onDismiss = { dismissals += 1 }
        let second = try host.show(pending, id: "B").get()
        let third = try host.show(.capsule(.loading("C"), queued: true)).get()
        #expect(host.capsules(at: .top).map(\.token) == [first, second, third].map(\.token))
        second.modify { $0.message = "更新 B" }
        #expect(!second.isVisible)
        second.dismiss()
        second.dismiss()
        first.dismiss()
        #expect(dismissals == 1)
        #expect(third.isVisible)
    }

    @Test(arguments: [CastKind.toast, .alert, .sheet])
    func replacingActionsRetainsTextAndCustomControls(kind: CastKind) throws {
        let host = CastPresenter()
        var content = CastContent("正文", title: "标题")
        content.actions = [CastAction("A", id: "a"), CastAction("C", id: "c")]
        let h = try host.show(.init(kind, content), accessory: { _ in Toggle("选项", isOn: .constant(true)) }).get()
        h.modify {
            $0.actions.insert(CastAction("B", id: "b"), at: 1)
            $0.actions[2].isEnabled = false
        }
        let item = try #require(host.entries.first)
        #expect(item.content?.actions.map(\.identifier) == ["a", "b", "c"])
        #expect(item.content?.actions[2].isEnabled == false)
        h.modify { $0.actions.removeAll() }
        #expect(item.content?.actions.isEmpty == true)
        #expect(item.presentation.model.accessory != nil)
        #expect(item.content?.message == "正文")
    }

    @Test(arguments: [0.0, -3.0])
    func expiredDurationCannotRemoveRecreatedInstance(seconds: TimeInterval) async throws {
        let (waits, clock) = AsyncStream<(TimeInterval, CheckedContinuation<Void, Never>)>.makeStream()
        var ticks = waits.makeAsyncIterator()
        let host = CastPresenter(now: { 10 }, sleep: { delay in
            await withCheckedContinuation { clock.yield((delay, $0)) }
        })
        var content = CastContent("旧提示")
        content.duration = .seconds(seconds)
        let old = try host.show(.toast(content), id: "status").get()
        let task = try #require(host.entries.first?.timeout)
        let (delay, resume) = try #require(await ticks.next())
        #expect(delay == 0)
        old.dismiss()
        let next = try host.show(.toast(.loading("新提示")), id: "status").get()
        resume.resume()
        await task.value
        #expect(next.isVisible)
        clock.finish()
    }

    @Test func restartingCountdownIgnoresOlderTickAndCompletesOnce() async throws {
        let (waits, clock) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        var events = waits.makeAsyncIterator()
        final class Clock { var time: TimeInterval = 0 }
        let time = Clock()
        let host = CastPresenter(now: { time.time }, sleep: { _ in await withCheckedContinuation { clock.yield($0) } })
        let handle = try host.show(.toast(.loading("倒计时"))).get()
        var ticks: [TimeInterval] = []
        var completions = 0
        handle.countdown(seconds: 3, onTick: { ticks.append($0) }) { completions += 1 }
        let old = try #require(host.entries.first?.countdown)
        let stale = await events.next()
        handle.countdown(seconds: 5, onTick: { ticks.append($0) }) { completions += 1 }
        let current = try #require(host.entries.first?.countdown)
        let latest = await events.next()
        time.time = 6
        stale?.resume()
        await old.value
        #expect(ticks.isEmpty && completions == 0)
        latest?.resume()
        await current.value
        #expect(ticks == [0] && completions == 1)
        clock.finish()
    }

    enum ImageChange { case url, local, clear, recreate }

    @Test(arguments: [ImageChange.url, .local, .clear, .recreate])
    func lateImageHonorsFinalSource(change: ImageChange) async throws {
        let (loads, source) = AsyncStream<CheckedContinuation<Data, Never>>.makeStream()
        var requests = loads.makeAsyncIterator()
        let host = CastPresenter(loadImage: { _ in await withCheckedContinuation { source.yield($0) } })
        var content = CastContent.loading("封面")
        content.iconURL = URL(string: "https://example.org/a")
        let handle = try host.show(.toast(content), id: "cover").get()
        let original = try #require(host.entries.first)
        let stale = try #require(original.imageLoad)
        let first = await requests.next()
        // A valid one-pixel PNG lets the test distinguish ignoring the reply from decoding failure.
        let png = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII="))
        content.iconURL = nil
        switch change {
        case .url:
            content.iconURL = URL(string: "https://example.org/b")
            handle.update(content)
            let current = try #require(original.imageLoad)
            (await requests.next())?.resume(returning: png)
            await current.value
            #expect(original.image != nil)
        case .local:
            content.icon = Image(systemName: "headphones")
            handle.update(content)
        case .clear:
            handle.update(content)
        case .recreate:
            handle.dismiss()
            host.show(.toast(content), id: "cover")
        }
        let expected = original.image
        first?.resume(returning: png)
        await stale.value
        #expect(original.image == expected)
        let current = try #require(host.entry(id: "cover", kind: .toast))
        #expect(current.content?.icon == content.icon)
        if case .recreate = change { #expect(current !== original && current.image == nil) }
        source.finish()
    }

    @Test func styleResolutionUsesInstanceHostAndApplicationValuesIndependently() {
        var instance = CastNativeStyle(), host = CastNativeStyle(), app = CastNativeStyle()
        app.cornerRadius = 16
        app.iconSize = 20
        host.cornerRadius = 24
        host.spacing = 10
        instance.cornerRadius = 32
        let style = CastValues(instance: instance, host: host, application: app)
        #expect(style[\.cornerRadius] == 32)
        #expect(style[\.spacing] == 10)
        #expect(style[\.iconSize] == 20)
    }
}
