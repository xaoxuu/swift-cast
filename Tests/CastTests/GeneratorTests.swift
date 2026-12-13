import SwiftUI
import Testing
import Foundation
@testable import Cast

@MainActor
struct GeneratorTests {
    private struct Batch: Equatable {
        struct File: Equatable { let name: String; var failure: String? }
        var files: [File]
    }
    private enum Upload { case summary(String) }
    private struct Unregistered {}

    /// Exercise the selected closure at the same point that the view host consumes it.
    private func render(_ entry: CastEntry, in host: CastPresenter) {
        _ = entry.presentation.model.card.build(CastContext(entry: entry, style: host.nativeStyle(for: entry)))
    }

    @Test func stringExplicitAndConvertedContentUseTheSameGenerator() throws {
        let original = CastPresenter.defaultConfiguration
        defer { CastPresenter.defaultConfiguration = original }
        let host = CastPresenter()
        host.configuration.registerConversion(.toast, for: Upload.self) { upload in
            switch upload { case .summary(let text): CastContent(text) }
        }
        var layouts: [String] = []
        func brand(_ scope: String, _ content: CastContent, _ context: CastContext) -> some View {
            layouts.append(scope)
            #expect(content.message == "已保存" && content.status == nil && content.title == nil)
            #expect(context.id == "saved")
            return Text(content.message ?? "")
        }
        for scope in ["builtin", "application", "host"] {
            if scope == "application" {
                CastPresenter.defaultConfiguration.register(.toast, for: CastContent.self) { brand(scope, $0, $1) }
            } else if scope == "host" {
                host.configuration.register(.toast, for: CastContent.self) { brand(scope, $0, $1) }
            }
            layouts.removeAll()
            var ids: [UUID] = []
            for input in 0..<4 {
                let result = AppContext.withPresenter(host) {
                    switch input {
                    case 0: Toast("已保存", id: "saved")
                    case 1: Toast(CastContent("已保存"), id: "saved")
                    case 2: host.show(.toast("已保存"), id: "saved")
                    default: Toast(Upload.summary("已保存"), id: "saved")
                    }
                }
                let handle = try result.get()
                let entry = try #require(host.entry(id: "saved", kind: .toast))
                #expect(entry.handle === handle)
                #expect(entry.content?.message == "已保存" && entry.content?.actions.isEmpty == true)
                #expect(entry.content?.duration == .automatic && entry.timeout != nil)
                #expect((entry.presentation.model.card.nativeKind == .toast) == (scope == "builtin"))
                ids.append(entry.presentation.model.card.id)
                render(entry, in: host)
                handle.dismiss()
            }
            #expect(Set(ids).count == 1)
            #expect(layouts == (scope == "builtin" ? [] : Array(repeating: scope, count: 4)))
        }
    }

    @Test func conditionalSelectionInlineOverrideAndInvalidUpdates() throws {
        let host = CastPresenter()
        let initial = Batch(files: [.init(name: "A", failure: nil), .init(name: "B", failure: nil)])
        var failed = initial
        failed.files[1].failure = "断开连接"
        var observed: [Batch] = []
        var layouts: [String] = []
        func card(_ name: String, _ model: Batch) -> some View {
            observed.append(model)
            layouts.append(name)
            return Text(name)
        }
        host.configuration.register(.toast, for: Batch.self, when: { $0.files.contains(where: { $0.failure != nil }) && $1 == "files" }) {
            batch, _ in card("failure", batch)
        }
        host.configuration.register(.toast, for: Batch.self) { batch, _ in card("all", batch) }
        let handle = try host.show(.toast(initial), id: "files").get()
        let entry = try #require(host.entry(id: "files", kind: .toast))
        let deadline = try #require(entry.timeout)
        render(entry, in: host)
        try handle.update(failed).get()
        render(entry, in: host)
        #expect(handle === host.find(id: "files", kind: .toast))
        #expect(observed == [initial, failed] && layouts == ["all", "failure"])
        let missing = CastError.missingGenerator(.toast, String(reflecting: Unregistered.self))
        #expect(throws: missing) { try handle.update(Unregistered()).get() }
        #expect(throws: missing) { try host.show(.toast(Unregistered()), id: "files").get() }
        #expect(entry.timeout == deadline && handle.model(as: Batch.self) == failed)

        let single = try host.show(.toast(initial), id: "files", card: { batch, _ in card("inline", batch) }).get()
        #expect(single === handle)
        try single.update(failed).get()
        render(entry, in: host)
        #expect(layouts.last == "inline" && observed.last == failed)
        single.dismiss()
        let next = try host.show(.toast(failed), id: "files").get()
        render(try #require(host.entries.first), in: host)
        #expect(next !== single && layouts.last == "failure")
        #expect(throws: CastError.expiredHandle) { try single.update(initial).get() }
    }

    @Test func queuedCapsuleBuildsOnlyTheLatestValueAtPresentation() throws {
        let host = CastPresenter()
        var observed: [Batch] = []
        host.configuration.register(.capsule, for: Batch.self) { value, _ in
            observed.append(value)
            return Text(value.files.map(\.name).joined())
        }
        let first = try host.show(.capsule(.loading("阻塞"))).get()
        let pending = try host.show(.capsule(Batch(files: []), queued: true), id: "queue").get()
        let entry = try #require(host.entry(id: "queue", kind: .capsule))
        #expect(!pending.isVisible && entry.timeout == nil && observed.isEmpty)
        let latest = Batch(files: [.init(name: "A", failure: nil)])
        try pending.update(latest).get()
        // Configuration can change while this capsule waits. Its new generator still builds lazily.
        var usedLatestRule = false
        host.configuration.register(.capsule, for: Batch.self) { value, _ in
            usedLatestRule = true
            observed.append(value)
            return Text("最新模板")
        }
        first.dismiss()
        #expect(pending.isVisible && entry.timeout != nil)
        render(entry, in: host)
        #expect(usedLatestRule && observed == [latest])
    }

    @Test func allFourShortcutsDelegateToTheOrdinaryModel() throws {
        let host = CastPresenter()
        for kind: CastKind in [.capsule, .alert, .sheet, .toast] {
            var seen: [String?] = []
            host.configuration.register(kind, for: CastContent.self) { content, _ in
                seen.append(content.message)
                return EmptyView()
            }
            for explicit in [false, true] {
                let content = CastContent("已保存")
                let result = AppContext.withPresenter(host) {
                    switch kind {
                    case .toast: explicit ? Toast(content) : Toast("已保存")
                    case .capsule: explicit ? Capsule(content) : Capsule("已保存")
                    case .sheet: explicit ? Sheet(content) : Sheet("已保存")
                    case .alert: explicit ? Alert(content) : Alert("已保存")
                    }
                }
                let handle = try result.get()
                render(try #require(host.entries.first), in: host)
                handle.dismiss()
            }
            #expect(seen == ["已保存", "已保存"])
        }
    }

    @Test func equivalentShortcutsHonorTheSameTimeoutInEveryScope() async throws {
        let original = CastPresenter.defaultConfiguration
        let (waits, clock) = AsyncStream<(TimeInterval, CheckedContinuation<Void, Never>)>.makeStream()
        let host = CastPresenter(now: { 20 }, sleep: { delay in
            await withCheckedContinuation { clock.yield((delay, $0)) }
        })
        var handles: [CastHandle] = []
        var tasks: [Task<Void, Never>] = []
        try {
            defer { CastPresenter.defaultConfiguration = original }
            for scope in 0..<3 {
                if scope == 1 {
                    CastPresenter.defaultConfiguration[layout: .toast].defaultDuration = .seconds(4)
                    CastPresenter.defaultConfiguration.register(.toast, for: CastContent.self) { _, _ in EmptyView() }
                } else if scope == 2 {
                    host.configuration[layout: .toast].defaultDuration = .seconds(8)
                    host.configuration.register(.toast, for: CastContent.self) { _, _ in EmptyView() }
                }
                try AppContext.withPresenter(host) {
                    handles.append(try Toast("已保存").get())
                    handles.append(try Toast(CastContent("已保存")).get())
                }
                tasks += host.entries.suffix(2).compactMap(\.timeout)
            }
        }()
        let entries = host.entries
        #expect(handles.count == 6 && tasks.count == 6)
        #expect(entries.allSatisfy { $0.content?.actions.isEmpty == true })
        var ticks = waits.makeAsyncIterator()
        var delays: [TimeInterval] = []
        for _ in tasks {
            let (delay, resume) = try #require(await ticks.next())
            delays.append(delay)
            resume.resume()
        }
        for task in tasks { await task.value }
        clock.finish()
        #expect(delays.sorted() == [4, 4, 8, 8, 10, 10])
        #expect(host.entries.isEmpty)
    }

    @Test func conditionFallsThroughToAppAndActionsStayInOriginHost() throws {
        let original = CastPresenter.defaultConfiguration
        defer { CastPresenter.defaultConfiguration = original }
        let host = CastPresenter(), other = CastPresenter()
        var route: [String] = []
        var actionCalls = 0
        CastPresenter.defaultConfiguration.register(.alert, for: CastContent.self) { content, context in
            route.append("app")
            context.perform(content.actions[0])
            return EmptyView()
        }
        host.configuration.register(.alert, for: CastContent.self, when: { content, _ in content.status == .warning }) { _, _ in
            route.append("warning")
            return EmptyView()
        }
        var normal = CastContent("删除")
        normal.actions = [CastAction("确认") { _ in
            actionCalls += 1
            Toast("完成", id: "result")
        }]
        let h = try host.show(.alert(normal), id: "confirm").get()
        let entry = try #require(host.entry(id: "confirm", kind: .alert))
        AppContext.withPresenter(other) { render(entry, in: host) }
        try h.update(.warning("留意")).get()
        render(entry, in: host)
        #expect(route == ["app", "warning"] && actionCalls == 1)
        #expect(host.find(id: "result", kind: .toast) != nil && other.entries.isEmpty)
    }
}
