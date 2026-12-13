import Cast
import SwiftUI

/// Every action goes through the originating Cast instance, including custom buttons.
struct RelaActions: View {
    enum Placement { case banner, dialog, sheet }

    let actions: [CastAction]
    let context: CastContext
    let placement: Placement
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if !actions.isEmpty {
            if placement == .sheet || typeSize.isAccessibilitySize {
                VStack(spacing: 8) { buttons }
            } else {
                HStack(spacing: 8) { buttons }
            }
        }
    }

    private var buttons: some View {
        ForEach(actions) { action in
            SwiftUI.Button(role: action.role) { context.perform(action) } label: {
                Text(action.title)
            }
            .buttonStyle(teamButton(for: action))
            .disabled(!action.isEnabled)
        }
    }

    private func teamButton(for action: CastAction) -> CastButtonStyle {
        let secondary = action.role == .cancel
        return CastButtonStyle(material: .custom { button, colors in
            button.label
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: placement == .banner ? 44 : 49)
                .foregroundStyle(colors.foreground)
                .background(colors.background, in: SwiftUI.Capsule())
                .contentShape(Rectangle())
                .opacity(action.isEnabled ? (button.isPressed ? 0.7 : 1) : 0.45)
        }, colorStyle: .filled(fill(secondary: secondary), foreground: secondary ? .primary : RelaDesign.ink))
    }

    private func fill(secondary: Bool) -> Color {
        if !secondary { return RelaDesign.brand }
        return placement == .sheet ? .clear : RelaDesign.neutral
    }
}
