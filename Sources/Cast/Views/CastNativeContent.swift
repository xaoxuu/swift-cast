import SwiftUI

/// The standard information area, also available to application generators via CastContext.
struct CastNativeContent: View {
    @ObservedObject var entry: CastEntry
    let content: CastContent
    let style: CastValues<CastNativeStyle>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    private var kind: CastKind { entry.presentation.kind }

    var body: some View {
        switch kind {
        case .capsule:
            HStack(spacing: 8) {
                icon
                let text = [content.title, content.message].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
                if !text.isEmpty {
                    Text(text).font(style[\.titleFont] ?? .headline)
                        .foregroundStyle(style[\.titleColor] ?? .primary)
                        .lineLimit(style[\.lineLimit] ?? (typeSize.isAccessibilitySize ? nil : 2))
                }
            }
        case .alert:
            alertContent
        case .sheet:
            HStack(alignment: .top, spacing: 8) {
                icon
                sheetText
            }
        case .toast:
            HStack(alignment: .top, spacing: 8) { icon; toastText }
        }
    }

    @ViewBuilder private var headings: some View {
        if let title = content.title { Text(title).font(style[\.titleFont] ?? .headline).foregroundStyle(style[\.titleColor] ?? .primary) }
        if let subtitle = content.subtitle { Text(subtitle).font(style[\.subtitleFont] ?? .subheadline).foregroundStyle(style[\.subtitleColor] ?? .secondary) }
    }

    private func messageText(_ message: String) -> some View {
        Text(message).font(style[\.messageFont] ?? .body).foregroundStyle(style[\.messageColor] ?? .primary)
    }

    private var alertContent: some View {
        let hasHeading = content.title != nil || content.subtitle != nil
        let hasText = hasHeading || content.message != nil
        let alignment = style[\.contentAlignment] ?? .center
        let guide = alignment.frameAlignment
        let inset: CGFloat = entry.usesCustomCard || !hasText ? 0 : 14
        return VStack(alignment: guide.horizontal, spacing: style[\.spacing] ?? 20) {
            icon
            if hasText {
                VStack(alignment: guide.horizontal, spacing: style[\.textSpacing] ?? 8) {
                    headings.fixedSize(horizontal: false, vertical: true)
                    if let message = content.message {
                        let label = Text(message)
                            .font(style[\.messageFont] ?? (hasHeading ? .subheadline : .headline))
                            .foregroundStyle(style[\.messageColor] ?? (hasHeading ? .secondary : .primary))
                        CastModalMessage(alignment: guide, content: label)
                    }
                }
            }
        }
        .multilineTextAlignment(alignment)
        .frame(maxWidth: entry.isCompactAlert ? nil : .infinity, alignment: guide)
        .padding(style[\.textInsets] ?? EdgeInsets(top: 0, leading: inset, bottom: 0, trailing: inset))
    }

    private var sheetText: some View {
        VStack(alignment: .leading, spacing: style[\.textSpacing] ?? 4) {
            headings.fixedSize(horizontal: false, vertical: true)
            if let message = content.message {
                CastModalMessage(alignment: .leading, content: messageText(message))
            }
        }
        .padding(style[\.textInsets] ?? EdgeInsets())
    }

    private var toastText: some View {
        VStack(alignment: .leading, spacing: style[\.textSpacing] ?? 4) {
            headings
            if let message = content.message { messageText(message) }
        }
        .padding(style[\.textInsets] ?? EdgeInsets())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var icon: some View {
        let progress = min(1, max(0, entry.countdownProgress ?? content.progress ?? 0))
        if entry.image != nil || content.icon != nil || content.isLoading || content.symbol != nil || progress > 0 {
            let size: CGFloat = style[\.iconSize] ?? (kind == .capsule ? 20 : 44)
            ZStack {
                if let image = entry.image ?? content.icon { image.resizable().scaledToFit() }
                else if content.isLoading {
                    if reduceMotion { Image(systemName: "hourglass") }
                    else { SwiftUI.ProgressView() }
                } else if let symbol = content.symbol { Image(systemName: symbol).resizable().scaledToFit() }
                if progress > 0 {
                    Circle().trim(from: 0, to: progress).stroke(.tint, lineWidth: 2).rotationEffect(.degrees(-90))
                        .animation(reduceMotion ? nil : .linear(duration: 0.1), value: progress)
                }
            }
            .frame(width: size, height: size)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Progress"))
            .accessibilityValue(Text(progress, format: .percent))
            .accessibilityHidden(progress == 0)
            // The container animates the released space. Keeping an outgoing copy here
            // would freeze its last progress value throughout that size transition.
            .transition(.identity)
        }
    }
}

extension TextAlignment {
    var frameAlignment: Alignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }
}
