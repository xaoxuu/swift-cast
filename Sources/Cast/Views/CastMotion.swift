import SwiftUI

/// Distances are measured from the painted card to the enclosing host, including its safe area.
struct CastMotion {
    let kind: CastKind
    let position: CastPosition
    let style: CastValues<CastLayout>
    let reduceMotion: Bool
    var shadowRadius: CGFloat = 0

    var entranceDuration: Double {
        if let duration = style[\.entranceDuration] { return max(0, duration) }
        switch kind {
        case .capsule, .toast: return 0.64
        case .alert: return 0.5
        case .sheet: return 0.38
        }
    }

    var exitDuration: Double {
        if let duration = style[\.exitDuration] { return max(0, duration) }
        switch kind {
        case .capsule where position == .middle: return 0.64
        case .capsule, .toast: return 0.32
        case .alert: return 0.2
        case .sheet: return 0.24
        }
    }

    var entranceAnimation: Animation? {
        guard !reduceMotion, entranceDuration > 0 else { return nil }
        let bounces = kind == .capsule && position == .bottom
        return .spring(response: entranceDuration * 0.78, dampingFraction: bounces ? 0.72 : 1)
    }

    var exitAnimation: Animation? {
        guard !reduceMotion, exitDuration > 0 else { return nil }
        return .easeIn(duration: exitDuration)
    }

    var updateAnimation: Animation? {
        let duration = style[\.updateDuration] ?? 0.2
        return reduceMotion || duration <= 0 ? nil : .easeOut(duration: duration)
    }

    var fades: Bool { kind == .alert || (kind == .capsule && position == .middle) }

    func entranceOffset(frame: CGRect, viewport: CGRect) -> CGFloat {
        switch (kind, position) {
        case (.alert, _): return 0
        case (.capsule, .middle): return 24
        case (.sheet, _), (.capsule, .bottom):
            return max(0, viewport.maxY - frame.minY) + shadowRadius
        default:
            return min(0, viewport.minY - frame.maxY) - shadowRadius
        }
    }

    func transition(edgeOffset: CGFloat) -> AnyTransition {
        guard !reduceMotion else { return .identity }
        if let custom = style[\.transition] {
            return .asymmetric(insertion: custom.animation(.easeOut(duration: entranceDuration)),
                               removal: custom.animation(.easeIn(duration: exitDuration)))
        }
        let removal: AnyTransition
        switch kind {
        case .alert:
            removal = .scale(scale: 1.05).combined(with: .opacity).animation(exitAnimation)
        case .capsule where position == .middle:
            let fade = Animation.easeIn(duration: exitDuration / 2).delay(exitDuration / 2)
            removal = .offset(y: -24).animation(exitAnimation).combined(with: .opacity.animation(fade))
        default:
            removal = .offset(y: edgeOffset).animation(exitAnimation)
        }
        // The first appearance starts once the card's resting frame has been laid out.
        return .asymmetric(insertion: .identity, removal: removal)
    }
}

/// Measure outside the moving surface so its resting frame does not chase its animated position.
struct CastEntrance: ViewModifier {
    let motion: CastMotion
    let viewport: CGRect
    let edgeOffset: CGFloat?
    let entered: Bool

    func body(content: Content) -> some View {
        let enabled = !motion.reduceMotion && motion.style[\.transition] == nil && motion.entranceDuration > 0
        let starting = enabled && !entered
        let distance = starting ? (edgeOffset ?? 0) : 0
        let fadeDuration = motion.entranceDuration * (motion.kind == .capsule ? 0.5 : 1)
        content
            .opacity(starting && motion.fades ? 0 : 1)
            .animation(enabled && motion.fades ? .easeOut(duration: fadeDuration) : nil, value: motion.fades && entered)
            .scaleEffect(starting && motion.kind == .alert ? 1.12 : 1)
            .offset(y: distance)
            .opacity(enabled && edgeOffset == nil ? 0 : 1)
            .background {
                GeometryReader { geometry in
                    let bounds = geometry.frame(in: .global)
                    Color.clear.preference(key: CastEdgeOffset.self,
                                           value: bounds.isEmpty ? nil : motion.entranceOffset(frame: bounds, viewport: viewport))
                }
            }
    }
}

struct CastEdgeOffset: PreferenceKey {
    static var defaultValue: CGFloat? { nil }
    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) { value = nextValue() ?? value }
}
