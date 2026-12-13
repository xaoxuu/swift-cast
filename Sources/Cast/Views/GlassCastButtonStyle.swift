import SwiftUI

struct GlassCastButtonStyle: PrimitiveButtonStyle {
    let colors: CastButtonStyle.ColorStyle

    @ViewBuilder func makeBody(configuration: Configuration) -> some View {
        let button = SwiftUI.Button(configuration)
        #if compiler(>=6.2) && !os(visionOS)
        if #available(iOS 26.1, macCatalyst 26.1, macOS 26.1, tvOS 26.1, watchOS 26.1, *),
           case .plain(let color) = colors {
            button.buttonStyle(.glass(.identity)).foregroundStyle(color)
        } else if #available(iOS 26, macCatalyst 26, macOS 26, tvOS 26, watchOS 26, *) {
            systemButton(button, regular: .glass, prominent: .glassProminent)
        } else {
            systemButton(button, regular: .bordered, prominent: .borderedProminent)
        }
        #else
        systemButton(button, regular: .bordered, prominent: .borderedProminent)
        #endif
    }

    @ViewBuilder private func systemButton(_ button: some View, regular: some PrimitiveButtonStyle,
                                           prominent: some PrimitiveButtonStyle) -> some View {
        switch colors {
        case .tinted: button.buttonStyle(prominent)
        case .gray: button.buttonStyle(regular).tint(.gray)
        case .destructive: button.buttonStyle(prominent).tint(.red)
        case .filled(let color, let foreground): button.buttonStyle(prominent).tint(color).foregroundStyle(foreground)
        case .light(let color): button.buttonStyle(regular).tint(color).foregroundStyle(color)
        case .plain(let color): button.buttonStyle(.borderedProminent).tint(.clear).foregroundStyle(color)
        }
    }
}
