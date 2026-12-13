import SwiftUI

struct CastNativeCardLayout {
    let kind: CastKind
    let style: CastValues<CastNativeStyle>

    var maxWidth: CGFloat { style[\.maxWidth] ?? (kind == .capsule || kind == .alert ? 320 : 500) }

    func alertWidths(hostWidth: CGFloat, margin: CGFloat, compact: Bool, typeSize: DynamicTypeSize) -> ClosedRange<CGFloat> {
        let available = max(0, hostWidth - 2 * margin)
        let preferred: CGFloat = typeSize.isAccessibilitySize ? 402 : (compact ? min(400, hostWidth * 0.72) : 320)
        let minimum = max(0, style[\.minWidth] ?? 32)
        let maximum = min(available, max(0, style[\.maxWidth] ?? max(preferred, minimum)))
        return (compact ? min(minimum, maximum) : maximum)...maximum
    }

    var insets: EdgeInsets {
        if kind == .alert { return style[\.contentInsets] ?? EdgeInsets(top: 22, leading: 16, bottom: 16, trailing: 16) }
        let horizontal: CGFloat = kind == .sheet ? 24 : 16
        let vertical = kind == .capsule ? 10 : horizontal
        return style[\.contentInsets] ?? EdgeInsets(top: vertical, leading: horizontal, bottom: vertical, trailing: horizontal)
    }

    @MainActor var surface: CastCardSurface {
        let radius = style[\.cornerRadius] ?? (kind == .toast ? 16 : 32)
        return CastCardSurface(radius: radius, material: style[\.material] ?? .glass,
                               shadow: style[\.shadowRadius] ?? 0)
    }

    @MainActor func body(for content: CastContent, context: CastContext) -> some View {
        let minHeight = style[\.minHeight] ?? (kind == .capsule ? 40 : nil)
        let actionPriority: Double = kind == .alert || kind == .sheet ? 1 : 0
        let spacing: CGFloat = kind == .capsule ? 8 : (kind == .alert ? 20 : 16)
        return VStack(alignment: kind == .alert ? .center : .leading, spacing: style[\.spacing] ?? spacing) {
            if content.title != nil || content.subtitle != nil || content.message != nil ||
                content.icon != nil || content.iconURL != nil || content.symbol != nil || content.isLoading || context.progress != nil {
                context.nativeContent(content)
            }
            if context.entry.presentation.model.accessory != nil {
                context.accessory.id(context.handle.token).layoutPriority(actionPriority)
            }
            if !content.actions.isEmpty { context.nativeActions(content.actions).layoutPriority(actionPriority) }
        }
        .frame(minWidth: kind == .alert ? nil : style[\.minWidth].map { max(0, $0 - insets.leading - insets.trailing) },
               maxWidth: kind == .toast || kind == .sheet ? .infinity : nil,
               minHeight: minHeight.map { max(0, $0 - insets.top - insets.bottom) },
               alignment: kind == .alert ? .center : .leading)
        .tint(style[\.tint])
        .contentShape(Rectangle())
    }
}
