import SwiftUI

struct CastSheetSizing: ViewModifier {
    let detents: Set<PresentationDetent>?
    let fullScreen: Bool
    let contentHeight: CGFloat

    @ViewBuilder func body(content: Content) -> some View {
        if fullScreen {
            content
        } else {
            content.presentationSizing(.fitted)
                .presentationDetents(effectiveDetents)
                .presentationDragIndicator(effectiveDetents.count > 1 ? .visible : .automatic)
        }
    }

    private var effectiveDetents: Set<PresentationDetent> {
        if let detents, !detents.isEmpty { return detents }
        // Compact iPhone sheets need a height detent even when fitted sizing is requested.
        // Follow the content as it changes; the system clamps the detent to available space.
        return contentHeight > 0 ? [.height(contentHeight)] : [.large]
    }
}
