import SwiftUI

struct SolidCastButtonStyle: ButtonStyle {
    let colors: CastButtonStyle.ColorStyle
    @Environment(\.isEnabled) private var enabled
    @Environment(\.controlSize) private var size

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: size == .large ? 48 : 44)
            .foregroundStyle(colors.foreground)
            .background(colors.background, in: SwiftUI.Capsule())
            .contentShape(SwiftUI.Capsule())
            .opacity(enabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
    }
}
