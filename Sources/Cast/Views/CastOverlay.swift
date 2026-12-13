import Combine
import SwiftUI

/// One render surface for a window or an explicitly embedded presentation.
/// Each presenter still owns its identifiers, queues, theme and lifetime.
@MainActor
final class CastOverlay: ObservableObject {
    @Published private(set) var entries: [CastEntry] = []
    let sheets = CastSheetSlot()
    private var hosts: [ObjectIdentifier: Registration] = [:]

    private struct Registration {
        let presenter: CastPresenter
        let entries: AnyCancellable
        let theme: AnyCancellable
    }

    init(_ presenter: CastPresenter? = nil) {
        if let presenter { add(presenter) }
    }

    func add(_ presenter: CastPresenter) {
        let id = ObjectIdentifier(presenter)
        guard hosts[id] == nil else { return }
        presenter.presentationOverlay = self
        let entries = presenter.$visibleEntries.sink { [weak self, weak presenter] visible in
            if let presenter { self?.update(visible, from: presenter) }
        }
        let theme = presenter.$configuration.dropFirst().sink { [weak self] _ in
            self?.objectWillChange.send()
        }
        hosts[id] = Registration(presenter: presenter, entries: entries, theme: theme)
    }

    func remove(_ presenter: CastPresenter) {
        guard hosts.removeValue(forKey: ObjectIdentifier(presenter)) != nil else { return }
        if presenter.presentationOverlay === self { presenter.presentationOverlay = nil }
        update([], from: presenter)
    }

    func disconnect() {
        for host in hosts.values {
            host.presenter.setHostActive(false)
        }
        hosts.removeAll()
    }

    private func update(_ visible: [CastEntry], from presenter: CastPresenter) {
        guard !visible.isEmpty || entries.contains(where: { $0.handle.owner === presenter }) else { return }
        let visibleIDs = Set(visible.map(\.id))
        let previousIDs = Set(entries.map(\.id))
        // Updates in one scope must preserve the order of already displayed cards in other scopes.
        var next = entries.filter { $0.handle.owner !== presenter || visibleIDs.contains($0.id) }
        next.append(contentsOf: visible.filter { !previousIDs.contains($0.id) })
        let stack = next.filter { $0.presentation.kind == .sheet }
        // A host can leave one window and later rejoin above a different parent.
        var parent: CastEntry?
        for sheet in stack {
            sheet.sheetParent = parent
            parent = sheet
        }
        entries = next
        sheets.reconcile(stack)
    }

    var topModal: CastEntry? {
        entries.last { $0.presentation.kind == .alert } ?? entries.last { $0.presentation.kind == .sheet }
    }
}
