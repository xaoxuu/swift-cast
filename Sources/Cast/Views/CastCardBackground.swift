import SwiftUI

struct CastCardBackground<S: InsettableShape>: View {
    let shape: S
    let material: CastNativeStyle.CardMaterial

    #if os(watchOS)
    @Environment(\.colorScheme) private var colorScheme
    #endif

    var body: some View {
        switch material {
        case .solid(let color): shape.fill(color)
        case .custom(let fill): shape.fill(fill)
        case .blur: blurBackground
        case .glass:
            #if os(visionOS)
            Color.clear.glassBackgroundEffect(in: shape)
            #elseif compiler(>=6.2)
            if #available(iOS 26, macCatalyst 26, macOS 26, tvOS 26, watchOS 26, *) {
                Color.clear.glassEffect(.regular, in: shape)
            } else {
                blurBackground
            }
            #else
            blurBackground
            #endif
        }
    }

    @ViewBuilder private var blurBackground: some View {
        #if os(watchOS)
        if #available(watchOS 10, *) {
            shape.fill(.regularMaterial)
        } else {
            shape.fill(colorScheme == .dark ? Color(white: 0.15) : .white)
        }
        #else
        shape.fill(.regularMaterial)
        #endif
    }
}
