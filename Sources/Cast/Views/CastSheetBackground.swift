import SwiftUI

struct CastSheetBackground: ViewModifier {
    let material: CastNativeStyle.CardMaterial

    func body(content: Content) -> some View {
        // Preferences can originate below the sheet root. Keeping them in a background
        // preserves the content's structural identity when its material changes.
        content.background { preference.frame(width: 0, height: 0) }
    }

    @ViewBuilder private var preference: some View {
        switch material {
        case .glass: Color.clear // The system supplies glass (or its native fallback) once.
        case .blur: Color.clear.presentationBackground(.regularMaterial)
        case .solid(let color): Color.clear.presentationBackground(color)
        case .custom(let fill): Color.clear.presentationBackground(fill)
        }
    }
}
