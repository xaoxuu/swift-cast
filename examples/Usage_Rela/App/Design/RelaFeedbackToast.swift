import Cast
import SwiftUI

struct RelaFeedbackToast: View {
    let content: CastContent
    let context: CastContext
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isError: Bool { content.status == .error }
    private var foreground: Color { isError ? RelaDesign.ink : .white }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    message
                    actions
                }
            } else {
                HStack(spacing: 12) {
                    message
                    actions
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, content.actions.isEmpty ? 10 : 4)
        .frame(minHeight: 49)
        .foregroundStyle(foreground)
        .background(isError ? RelaDesign.error : RelaDesign.toastSurface,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .frame(maxWidth: 343)
        .accessibilityElement(children: .contain)
    }

    private var message: some View {
        HStack(spacing: 8) {
            if content.isLoading {
                ProgressView().tint(foreground).accessibilityHidden(true)
            } else if let symbol = content.symbol {
                Image(systemName: symbol).accessibilityHidden(true)
            }
            Text(content.message ?? "")
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(isError ? "feedback.error" : "feedback.message")
        }
    }

    private var actions: some View {
        ForEach(content.actions) { action in
            SwiftUI.Button(role: action.role) { context.perform(action) } label: {
                Text(action.title).underline()
            }
            .buttonStyle(feedbackButton(for: action))
            .disabled(!action.isEnabled)
        }
    }

    private func feedbackButton(for action: CastAction) -> CastButtonStyle {
        CastButtonStyle(material: .custom { button, colors in
            button.label
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 4).frame(minWidth: 44, minHeight: 44)
                .foregroundStyle(colors.foreground)
                .contentShape(Rectangle())
                .opacity(action.isEnabled ? (button.isPressed ? 0.7 : 1) : 0.45)
        }, colorStyle: .plain(foreground))
    }
}
