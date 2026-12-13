import SwiftUI

@MainActor
public struct CastContext {
    let entry: CastEntry
    let style: CastValues<CastNativeStyle>
    public var handle: CastHandle { entry.handle }
    public var id: String? { entry.businessID }
    public var kind: CastKind { entry.presentation.kind }
    public var image: Image? { entry.image }
    public var progress: Double? { entry.countdownProgress ?? entry.content?.progress }

    public func dismiss() { handle.dismiss() }
    public func perform(_ action: CastAction) {
        guard action.isEnabled else { return }
        entry.perform(action.handler)
    }

    /// Compose these parts in a team-owned surface.
    public func nativeContent(_ content: CastContent) -> some View {
        CastNativeContent(entry: entry, content: content, style: style)
    }
    public func nativeActions(_ actions: [CastAction]) -> some View {
        CastActions(entry: entry, actions: actions, style: style)
    }
    @ViewBuilder public var accessory: some View {
        if let build = entry.presentation.model.accessory { build(self) }
    }
}
