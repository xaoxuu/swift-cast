import SwiftUI

struct CastCard: View {
    @ObservedObject var entry: CastEntry
    let position: CastPosition
    let layout: CastValues<CastLayout>
    let nativeStyle: CastValues<CastNativeStyle>
    let viewport: CGRect
    @State private var edgeOffset: CGFloat?
    @State private var entered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private var context: CastContext { CastContext(entry: entry, style: nativeStyle) }
    private var native: CastNativeCardLayout? {
        entry.presentation.model.card.nativeKind.map { CastNativeCardLayout(kind: $0, style: nativeStyle) }
    }
    private var margin: CGFloat { max(0, layout[\.edgeMargin] ?? (native?.kind == .alert ? 18 : 8)) }
    private var maxWidth: CGFloat { native?.maxWidth ?? .infinity }
    private var kind: CastKind { entry.presentation.kind }
    private var motion: CastMotion {
        CastMotion(kind: kind, position: position, style: layout, reduceMotion: reduceMotion, shadowRadius: native?.surface.shadow ?? 0)
    }

    private var entrance: CastEntrance {
        CastEntrance(motion: motion, viewport: viewport, edgeOffset: edgeOffset, entered: entered)
    }

    var body: some View {
        Group {
            if kind == .alert {
                let widths = native?.alertWidths(hostWidth: viewport.width, margin: margin, compact: entry.isCompactAlert, typeSize: typeSize)
                let alignment = nativeStyle[\.contentAlignment] ?? .center
                GeometryReader { area in
                    CastFittingCard(widthLimit: area.size.width, heightLimit: area.size.height,
                                    insets: EdgeInsets(), surface: native?.surface, entry: entry,
                                    updateAnimation: motion.updateAnimation,
                                    reboundDuration: layout[\.updateDuration] ?? 0.45,
                                    content: cardBody.frame(minWidth: widths?.lowerBound, alignment: alignment.frameAlignment))
                        .modifier(entrance)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                    .frame(maxWidth: widths?.upperBound, maxHeight: native?.style[\.maxHeight])
                    .padding(margin)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                CastFittingCard(widthLimit: min(maxWidth, max(0, viewport.width - 2 * margin)),
                                insets: insets, surface: native?.surface, entry: entry,
                                updateAnimation: motion.updateAnimation,
                                reboundDuration: layout[\.updateDuration] ?? 0.45,
                                content: fittingContent)
                    .modifier(entrance)
                    .padding(.horizontal, margin)
                    .padding(.top, kind == .toast ? layout[\.itemSpacing] ?? 8 : (position == .top ? 8 : 0))
            }
        }
        .onPreferenceChange(CastEdgeOffset.self) { measured in
            guard let measured, measured != edgeOffset else { return }
            var layout = Transaction(animation: nil)
            layout.disablesAnimations = true
            withTransaction(layout) { edgeOffset = measured }
        }
        .task(id: edgeOffset != nil) {
            guard edgeOffset != nil, !entered else { return }
            withAnimation(motion.entranceAnimation) { entered = true }
        }
        .transition(motion.transition(edgeOffset: edgeOffset ?? 0))
    }

    private var insets: EdgeInsets { native?.insets ?? EdgeInsets() }

    private var fittingContent: some View {
        let limit = native?.style[\.maxHeight] ?? (native != nil && kind == .capsule && !typeSize.isAccessibilitySize ? 120 : nil)
        return cardContents
            .frame(maxHeight: limit.map { max(0, $0 - insets.top - insets.bottom) })
            .fixedSize(horizontal: false, vertical: true)
    }

    private var cardBody: some View { cardContents.padding(insets) }

    @ViewBuilder private var cardContents: some View {
        let card = entry.presentation.model.card
        if entry.usesCustomCard {
            card.build(context).id(card.id).id(entry.id)
        } else {
            card.build(context)
        }
    }
}
