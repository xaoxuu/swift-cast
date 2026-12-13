import Foundation
import Testing
@testable import Cast

@MainActor
struct PresenterTests {
    @Test func identityIsScopedToPresenterAndKind() throws {
        let first = CastPresenter(), second = CastPresenter()
        let handle = try first.show(.toast("甲"), id: "status").get()
        let updated = try first.show(.toast("乙"), id: "status").get()
        #expect(handle === updated)
        #expect(first.entry(id: "status", kind: .toast)?.content?.message == "乙")
        first.show(.alert(CastContent("弹窗")), id: "status")
        second.show(.toast("丙"), id: "status")
        handle.dismiss()
        #expect(first.entries.count == 1)
        #expect(second.entries.count == 1)
    }
}


extension PresenterTests {
    @Test func capsuleReplacementAndFIFOAreIndependentByPosition() throws {
        let hud = CastPresenter()
        let first = try hud.show(.capsule(.loading("A"))).get()
        let second = try hud.show(.capsule(.loading("B"), queued: true)).get()
        let third = try hud.show(.capsule(.loading("C"), queued: true)).get()
        hud.show(.capsule(.loading("独立位置"), position: .bottom))
        #expect(hud.entries.map(\.visible) == [true, false, false, true])

        let cover = try hud.show(.capsule(.loading("替换"))).get()
        first.dismiss()
        cover.dismiss()
        #expect(hud.entries.first?.handle === second)
        #expect(hud.entries.first?.visible == true)
        second.dismiss()
        #expect(hud.entries.first?.handle === third)
        #expect(hud.entries.map(\.visible) == [true, true])
    }

    @Test func dismissalIsIdempotentAndCanReenter() throws {
        let hud = CastPresenter()
        var calls = 0
        var sheet = CastPresentation.sheet(CastContent("A"))
        sheet.options.onDismiss = {
            calls += 1
            hud.show(.sheet(CastContent("B")), id: "sheet")
        }
        let old = try hud.show(sheet, id: "sheet").get()
        old.dismiss()
        old.dismiss()
        old.update(CastContent("过期"))
        #expect(calls == 1)
        #expect(hud.entries.compactMap { $0.content?.message } == ["B"])
        hud.dismissAll()
        #expect(hud.entries.isEmpty)
    }

    @Test func obsoleteTimeoutCannotDismissUpdatedOrRecreatedCast() async throws {
        let (waits, sender) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        var iterator = waits.makeAsyncIterator()
        let hud = CastPresenter(sleep: { _ in await withCheckedContinuation { sender.yield($0) } })
        let handle = try hud.show(.toast("A"), id: "same").get()
        let old = try #require(hud.entries.first?.timeout)
        let first = await iterator.next()
        handle.update(.loading("持续显示"))
        first?.resume()
        await old.value
        #expect(hud.find(id: "same", kind: .toast) === handle)

        handle.update(.success("完成"))
        let new = try #require(hud.entries.first?.timeout)
        let next = await iterator.next()
        next?.resume()
        await new.value
        #expect(hud.entries.isEmpty)
        sender.finish()
    }

    @Test func countdownUsesElapsedTimeAndCanBeCancelled() async throws {
        let (waits, sender) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        var iterator = waits.makeAsyncIterator()
        final class Clock { var time: TimeInterval = 10 }
        let clock = Clock()
        let hud = CastPresenter(now: { clock.time }, sleep: { _ in await withCheckedContinuation { sender.yield($0) } })
        let handle = try hud.show(.toast(.loading("A"))).get()
        var completions = 0
        handle.countdown(seconds: 5) { completions += 1 }
        let task = try #require(hud.entries.first?.countdown)
        let tick = await iterator.next()
        clock.time += 6
        tick?.resume()
        await task.value
        #expect(completions == 1)
        #expect(hud.entries.first?.countdownProgress == 0)
        handle.countdown(seconds: 1) { completions += 1 }
        let cancelled = try #require(hud.entries.first?.countdown)
        let late = await iterator.next()
        hud.dismissAll()
        late?.resume()
        await cancelled.value
        #expect(completions == 1)
    }

    @Test func lateImageCannotReplaceNewContent() async throws {
        let (loads, sender) = AsyncStream<CheckedContinuation<Data, Never>>.makeStream()
        var iterator = loads.makeAsyncIterator()
        let hud = CastPresenter(loadImage: { _ in await withCheckedContinuation { sender.yield($0) } })
        var content = CastContent.loading("图片")
        content.iconURL = URL(string: "https://example.org/a")
        let handle = try hud.show(.toast(content)).get()
        let entry = try #require(hud.entries.first)
        let stale = try #require(entry.imageLoad)
        let request = await iterator.next()
        handle.update(.loading("新的内容"))
        let png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII="
        request?.resume(returning: try #require(Data(base64Encoded: png)))
        await stale.value
        #expect(entry.image == nil)
    }

}
