import SwiftUI

/// Every native presentation gets a foreground Cast layer. Only the foremost one draws it.
struct CastPresentationRoot<Content: View>: View {
    @ObservedObject var overlay: CastOverlay
    @ObservedObject var slot: CastSheetSlot
    @StateObject private var inheritedEnvironment = CastHostEnvironment()
    let content: Content

    init(overlay: CastOverlay, slot: CastSheetSlot, @ViewBuilder content: () -> Content) {
        self.overlay = overlay
        self.slot = slot
        self.content = content()
    }

    private var alert: CastEntry? { overlay.entries.last { $0.presentation.kind == .alert } }

    var body: some View {
        surface.background {
            // Apply the source environment to the presenter. SwiftUI then supplies the
            // sheet's own dismiss action, size classes and other presentation values.
            anchor.modifier(CastCardEnvironment(source: slot.presented?.presenter.viewEnvironment ?? inheritedEnvironment))
        }
    }

    private var anchor: some View {
        let presented = slot.presented
        return Color.clear
            .allowsHitTesting(false)
            .sheet(item: binding(fullScreen: false), onDismiss: {
                if let presented, !presented.fullScreen { slot.didDismiss(presented.id) }
            }) { session in
                AnyView(CastNativeSheet(overlay: overlay, session: session))
            }
            #if !os(macOS)
            .fullScreenCover(item: binding(fullScreen: true), onDismiss: {
                if let presented, presented.fullScreen { slot.didDismiss(presented.id) }
            }) { session in
                AnyView(CastNativeSheet(overlay: overlay, session: session))
            }
            #endif
    }

    private var surface: some View {
        content
            .disabled(alert != nil)
            .accessibilityHidden(alert != nil)
            .overlay {
                if slot.presented == nil {
                    CastLayer(overlay: overlay)
                }
            }
            #if os(macOS) || os(tvOS)
            .onExitCommand(perform: alert.map { entry in { entry.backgroundTapped() } })
            #endif
    }

    private func binding(fullScreen: Bool) -> Binding<CastSheetSession?> {
        let presented = slot.presented
        return Binding {
            slot.nativeItem(fullScreen: fullScreen)
        } set: { value in
            if value == nil, let presented, presented.fullScreen == fullScreen {
                slot.dismissInteractively(presented.id)
            }
        }
    }

}
