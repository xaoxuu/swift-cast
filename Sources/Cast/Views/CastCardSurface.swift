import SwiftUI

/// The background, foreground, mask and hit shape share the container's bounds.
struct CastCardSurface: ViewModifier {
    var radius: CGFloat
    let material: CastNativeStyle.CardMaterial
    let shadow: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        content
            .clipShape(shape)
            .background { CastCardBackground(shape: shape, material: material) }
            .contentShape(shape)
            .shadow(radius: shadow)
    }
}

extension View {
    @ViewBuilder func castSurface(_ surface: CastCardSurface?) -> some View {
        // Insets reserve space for layout, not a second clipping boundary. Native surfaces
        // clip the assembled card once; custom cards retain their rectangular outer limit.
        if let surface { modifier(surface) } else { clipped() }
    }
}
