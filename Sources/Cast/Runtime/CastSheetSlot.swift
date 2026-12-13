import SwiftUI

/// Serializes native presentation at one level. A replacement waits for the outgoing animation.
@MainActor
final class CastSheetSlot: ObservableObject {
    @Published private(set) var item: CastSheetSession?
    @Published private(set) var presented: CastSheetSession?
    private var requested: [CastEntry] = []

    func reconcile(_ entries: [CastEntry]) {
        requested = entries
        guard let presented else {
            presentNext()
            return
        }
        if entries.first === presented.entry, item != nil {
            presented.child.reconcile(Array(entries.dropFirst()))
        } else if item != nil {
            item = nil
            // A show followed by a dismiss in the same event may never reach SwiftUI.
            // In that case there is no native animation or onDismiss to wait for.
            if !presented.wasOfferedToSystem {
                self.presented = nil
                presentNext()
            }
        }
    }

    func nativeItem(fullScreen: Bool) -> CastSheetSession? {
        guard let item, item.fullScreen == fullScreen else { return nil }
        item.wasOfferedToSystem = true
        return item
    }

    func dismissInteractively(_ id: UUID) {
        guard let presented, presented.id == id, item?.id == id else { return }
        presented.entry.handle.dismiss()
        item = nil
    }

    func didDismiss(_ id: UUID) {
        guard let completed = presented, completed.id == id else { return }
        // System dismiss and programmatic dismiss converge on the same idempotent handle.
        // A host can move to another scene while its former container retires.
        // Only a still-presented item is an unsolicited system dismissal.
        if item?.id == id { completed.entry.handle.dismiss() }
        item = nil
        presented = nil
        presentNext()
    }

    private func presentNext() {
        requested.removeAll { !$0.handle.isVisible }
        guard let next = requested.first else { return }
        guard let session = CastSheetSession(next) else { return }
        session.child.reconcile(Array(requested.dropFirst()))
        presented = session
        item = session
    }
}
