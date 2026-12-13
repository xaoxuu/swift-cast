import SwiftUI

@MainActor
final class CastEntry: Identifiable, ObservableObject {
    nonisolated let id = UUID()
    /// A direct Capsule replacement inherits its predecessor's on-screen shell, but owns a new handle.
    var visualID: UUID
    let businessID: String?
    let handle: CastHandle
    weak var sheetParent: CastEntry?
    @Published var presentation: CastPresentation<CastRendering>
    var content: CastContent? { presentation.model.content }
    var isCompactAlert: Bool {
        presentation.model.card.nativeKind == .alert && content?.actions.isEmpty == true && presentation.model.accessory == nil
    }
    var usesCustomCard: Bool { presentation.model.card.nativeKind == nil }
    var usesCustomLayout: Bool { usesCustomCard || presentation.model.accessory != nil }
    @Published var countdownProgress: Double?
    @Published var image: Image?
    var visible = true
    var timeout: Task<Void, Never>?
    var countdown: Task<Void, Never>?
    var imageLoad: Task<Void, Never>?
    var dragging = false

    init(_ presentation: CastPresentation<CastRendering>, id: String?, owner: CastPresenter) {
        self.visualID = self.id
        self.presentation = presentation
        self.businessID = id
        self.handle = CastHandle(owner, token: self.id)
    }

    var acceptsCardTouches: Bool {
        let item = presentation
        return item.kind != .capsule || item.options.onTap != nil || usesCustomCard
            || item.model.accessory != nil || content?.actions.isEmpty == false
    }

    func perform(_ callback: (CastHandle) -> Void) {
        guard let host = handle.owner, handle.isVisible else { return }
        AppContext.withPresenter(host) { callback(handle) }
    }

    func backgroundTapped() {
        guard presentation.kind != .sheet else { return }
        if let callback = presentation.options.onBackgroundTap {
            perform(callback)
        }
    }

    func isSheetDescendant(of ancestor: CastEntry) -> Bool {
        var parent = sheetParent
        while let current = parent {
            if current === ancestor { return true }
            parent = current.sheetParent
        }
        return false
    }

    deinit {
        timeout?.cancel()
        countdown?.cancel()
        imageLoad?.cancel()
    }

    func cancelWork() {
        dragging = false
        timeout?.cancel()
        countdown?.cancel()
        imageLoad?.cancel()
    }
}
