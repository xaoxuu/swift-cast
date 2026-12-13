import SwiftUI

struct CastLayer: View {
    @ObservedObject var overlay: CastOverlay
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var items: [LayerItem] = []
    @State private var mounted = false
    @State private var containerBounds: CGRect?
    @Namespace private var viewportSpace

    var body: some View {
        GeometryReader { area in
            if let containerBounds {
                let bounds = area.frame(in: .global)
                let viewport = CGRect(x: bounds.minX, y: bounds.minY + containerBounds.minY,
                                      width: area.size.width, height: containerBounds.height)
                let alerts = items.filter { $0.entry.presentation.kind == .alert }
                let capsules = items.filter { $0.entry.presentation.kind == .capsule }
                let toasts = items.filter { $0.entry.presentation.kind == .toast }
                ZStack {
                    ZStack {
                        cards(capsules.filter { $0.id.position == .bottom }, viewport: viewport)
                    }
                    .padding(.bottom, 60)
                    .frame(maxHeight: .infinity, alignment: .bottom)

                    ZStack {
                        cards(capsules.filter { $0.id.position == .middle }, viewport: viewport)
                    }
                    .offset(y: -20)

                    alertStack(alerts, viewport: viewport)

                    VStack(spacing: 0) {
                        cards(capsules.filter { $0.id.position == .top }, viewport: viewport)
                        cards(toasts, viewport: viewport)
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background {
            GeometryReader { container in
                Color.clear.preference(key: CastContainerBounds.self, value: container.frame(in: .named(viewportSpace)))
            }
            .ignoresSafeArea(.container)
        }
        .coordinateSpace(name: viewportSpace)
        .onPreferenceChange(CastContainerBounds.self) { containerBounds = $0 }
        // A UIKit scene can first mount with an item already present. Give the overlay an empty
        // layout before inserting that item, including caller-supplied SwiftUI transitions.
        .task {
            mounted = true
            display(overlay.entries)
        }
        .onReceive(overlay.$entries) { entries in
            if mounted { display(entries) }
        }
    }

    private func display(_ entries: [CastEntry]) {
        let next = entries.filter { $0.presentation.kind != .sheet }.compactMap(LayerItem.init)
        // An update to the same entries is observed by the cards themselves.
        guard !items.elementsEqual(next, by: { $0.id == $1.id && $0.entry === $1.entry }) else { return }
        let oldIDs = Set(items.map(\.id))
        let newIDs = Set(next.map(\.id))
        let removed = items.first { !newIDs.contains($0.id) }
        let added = next.first { !oldIDs.contains($0.id) }
        let animation: Animation?
        if reduceMotion {
            animation = nil
        } else if let removed {
            animation = motion(for: removed).exitAnimation
        } else if let added {
            let motion = motion(for: added)
            animation = motion.style[\.transition] == nil ? motion.entranceAnimation : .easeOut(duration: motion.entranceDuration)
        } else {
            animation = nil
        }
        withAnimation(animation) { items = next }
    }

    private func motion(for item: LayerItem) -> CastMotion {
        CastMotion(kind: item.entry.presentation.kind, position: item.id.position,
                   style: item.style, reduceMotion: reduceMotion)
    }

    private func cards(_ items: [LayerItem], viewport: CGRect) -> some View {
        ForEach(items) { item in
            card(item, viewport: viewport)
        }
    }

    @ViewBuilder private func card(_ item: LayerItem, viewport: CGRect) -> some View {
        let card = CastCard(entry: item.entry, position: item.id.position, layout: item.style,
                            nativeStyle: item.presenter.nativeStyle(for: item.entry), viewport: viewport)
        if let environment = item.environment {
            card.modifier(CastCardEnvironment(source: environment))
        } else { card }
    }

    private func alertStack(_ stack: [LayerItem], viewport: CGRect) -> some View {
        let topStyle = stack.last?.style
        return ZStack {
            if let top = stack.last, let style = topStyle {
                let motion = motion(for: top)
                (style[\.backdrop] ?? Color.black.opacity(top.entry.presentation.model.card.nativeKind == .alert ? 0.2 : 0.35))
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .accessibilityHidden(true)
                    #if !os(tvOS)
                    .onTapGesture { top.entry.backgroundTapped() }
                    #endif
                    .transition(.asymmetric(insertion: .opacity.animation(motion.entranceAnimation),
                                            removal: .opacity.animation(motion.exitAnimation)))
                    .zIndex(-1)
            }
            ForEach(Array(stack.enumerated()), id: \.element.id) { index, item in
                let depth = stack.count - 1 - index
                // Bring distant alerts back toward the center as they shrink behind the front card.
                let offsetDecay = pow(0.85, CGFloat(depth))
                card(item, viewport: viewport)
                    .scaleEffect(pow(topStyle?[\.stackScale] ?? 0.9, CGFloat(depth)))
                    .offset(y: -CGFloat(depth) * (topStyle?[\.stackDepth] ?? 30) * offsetDecay)
                    .animation(reduceMotion ? nil : .spring(response: 0.54, dampingFraction: 1), value: depth)
                    #if os(tvOS)
                    .focusable(depth == 0 && item.entry.content?.actions.isEmpty != false && !item.entry.usesCustomLayout)
                    #endif
                    .disabled(depth > 0)
                    .allowsHitTesting(depth == 0)
                    .accessibilityHidden(depth > 0)
                    .zIndex(Double(index))
            }
        }
    }
}

/// Capture placement by value. A live entry can move to another position while its old card exits.
private struct LayerItem: Identifiable {
    struct ID: Hashable {
        let visualID: UUID
        let position: CastPosition
    }

    let id: ID
    let entry: CastEntry
    let presenter: CastPresenter
    let environment: CastHostEnvironment?
    @MainActor var style: CastValues<CastLayout> { presenter.layout(for: entry) }

    @MainActor init?(_ entry: CastEntry) {
        guard let presenter = entry.handle.owner else { return nil }
        self.presenter = presenter
        environment = presenter.viewEnvironment
        self.entry = entry
        id = ID(visualID: entry.visualID, position: entry.presentation.options.position)
    }
}
