import SwiftUI

/// Measure the content at its available width even while the surrounding card is changing size.
/// There is one content tree, so measuring a custom control cannot create a second instance.
struct CastFittingCard<Content: View>: View {
    let widthLimit: CGFloat
    var heightLimit: CGFloat? = nil
    let insets: EdgeInsets
    let surface: CastCardSurface?
    let entry: CastEntry
    let updateAnimation: Animation?
    let reboundDuration: Double
    let content: Content
    @State private var size: CGSize?

    var body: some View {
        let measured = content.modifier(CastContentAnimation(animation: updateAnimation)).background {
            GeometryReader { bounds in
                Color.clear
                    .onAppear { resize(to: bounds.size) }
                    .onChange(of: bounds.size) { resize(to: $0) }
            }
        }
        FittingCardFrame(size: size ?? .zero, measured: size != nil, widthLimit: widthLimit, heightLimit: heightLimit, insets: insets, surface: surface,
                         entry: entry, reboundDuration: reboundDuration, content: measured)
    }

    private func resize(to proposed: CGSize) {
        guard proposed != size else { return }
        withAnimation(size == nil ? nil : updateAnimation) { size = proposed }
    }
}

/// Only the shell interpolates its size. Each intermediate layout uses that same size for
/// centering, clipping, painting and hit testing. The host moves the assembled card.
private struct FittingCardFrame<Content: View>: View, Animatable {
    var size: CGSize
    let measured: Bool
    let widthLimit: CGFloat
    let heightLimit: CGFloat?
    let insets: EdgeInsets
    let surface: CastCardSurface?
    let entry: CastEntry
    let reboundDuration: Double
    let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    nonisolated var animatableData: CGSize.AnimatableData {
        get { size.animatableData }
        set { size.animatableData = newValue }
    }

    var body: some View {
        content
            .frame(width: measured ? max(0, widthLimit - insets.leading - insets.trailing) : nil,
                   height: heightLimit.map { max(0, $0 - insets.top - insets.bottom) }, alignment: .topLeading)
            .frame(width: measured ? max(0, size.width) : nil, height: measured ? max(0, size.height) : nil, alignment: .topLeading)
            .padding(insets)
            .castSurface(surface)
            .animation(nil, value: size)
            .modifier(CardContainerGeometry())
            #if os(iOS)
            .background {
                if entry.acceptsCardTouches {
                    GeometryReader { geometry in
                        Color.clear.preference(key: CastHitRegions.self, value: [entry.id: geometry.frame(in: .global)])
                    }
                }
            }
            #endif
            .modifier(CardTap(entry: entry))
            #if !os(tvOS)
            .modifier(ToastDrag(entry: entry, reduceMotion: reduceMotion, duration: reboundDuration))
            #endif
            .allowsHitTesting(entry.acceptsCardTouches)
            .frame(width: widthLimit)
    }
}

/// Resolve the assembled card's geometry before any host moves it. Material, clipping and
/// content share this boundary, so a content update animation cannot reanimate a drag offset.
private struct CardContainerGeometry: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 17, macOS 14, tvOS 17, watchOS 10, *) {
            content.geometryGroup()
        } else {
            content.compositingGroup()
        }
    }
}

private struct CardTap: ViewModifier {
    let entry: CastEntry
    func body(content: Content) -> some View {
        if let tap = entry.presentation.options.onTap {
            #if os(tvOS)
            SwiftUI.Button { entry.perform(tap) } label: { content }
            #else
            content.onTapGesture { entry.perform(tap) }.accessibilityAction { entry.perform(tap) }
            #endif
        } else { content }
    }
}

#if !os(tvOS)
private struct ToastDrag: ViewModifier {
    let entry: CastEntry
    let reduceMotion: Bool
    let duration: Double
    @GestureState private var isDragging = false
    @State private var offset: CGFloat = 0

    func body(content: Content) -> some View {
        if entry.presentation.kind == .toast {
            content
                .offset(y: offset)
                .simultaneousGesture(DragGesture(minimumDistance: 8, coordinateSpace: .global)
                    .updating($isDragging) { _, active, _ in active = true }
                    .onChanged { drag in
                        entry.handle.owner?.drag(entry, active: true)
                        offset = drag.translation.height
                    }
                    .onEnded { drag in
                        if entry.presentation.options.isRemovable && drag.translation.height < 0 &&
                            (drag.location.y < 0 || drag.predictedEndTranslation.height < -100 || drag.translation.height < -44) {
                            entry.handle.dismiss()
                        } else {
                            rebound()
                        }
                    })
                .onChange(of: isDragging) { active in
                    if !active && entry.handle.isVisible { rebound() }
                }
                .onDisappear { entry.handle.owner?.drag(entry, active: false) }
        } else { content }
    }

    private func rebound() {
        guard entry.dragging else { return }
        withAnimation(reduceMotion || duration <= 0 ? nil : .spring(response: duration, dampingFraction: 1)) { offset = 0 }
        entry.handle.owner?.drag(entry, active: false, reboundDuration: reduceMotion ? 0 : duration)
    }
}
#endif
