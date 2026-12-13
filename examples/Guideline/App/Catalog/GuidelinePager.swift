#if os(iOS) || os(tvOS) || os(visionOS)
import SwiftUI

private enum HeaderPart: Hashable { case brand, tabs }

private struct HeaderSize: PreferenceKey {
    static let defaultValue: [HeaderPart: CGFloat] = [:]
    static func reduce(value: inout [HeaderPart: CGFloat], nextValue: () -> [HeaderPart: CGFloat]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct GuidelinePager<Brand: View, Tabs: View, Cards: View>: View {
    @Binding var selection: ComponentFamily
    @Binding var visibleFractions: [ComponentFamily: CGFloat]
    let brand: Brand
    let tabs: Tabs
    let cards: (ComponentFamily) -> Cards

    @State private var header: [HeaderPart: CGFloat] = [:]
    @State private var collapse: CGFloat = 0
    @State private var depths: [ComponentFamily: CGFloat] = [:]
    @State private var targets: [ComponentFamily: CGFloat] = [:]
    #if !os(tvOS)
    @State private var headerDragOrigin: CGFloat?
    #endif

    var body: some View {
        GeometryReader { viewport in
            let frame = viewport.frame(in: .global)
            let brandHeight = header[.brand] ?? 0
            let currentHeaderHeight = brandHeight + (header[.tabs] ?? 0)
            ZStack(alignment: .top) {
                TabView(selection: $selection) {
                    ForEach(ComponentFamily.allCases) { family in
                        ScrollingCards(family: family, selected: selection == family,
                                       visibleHeaderHeight: currentHeaderHeight - collapse, collapse: collapse,
                                       readingDepth: max(0, depths[family, default: 0] - brandHeight),
                                       scrollTarget: targets[family], cards: cards(family)) { depth in
                            record(depth, for: family)
                        }
                        .background {
                            GeometryReader { page in
                                let fraction = min(1, max(0, frame.intersection(page.frame(in: .global)).width / max(1, frame.width)))
                                Color.clear
                                    .onAppear { setFraction(fraction, for: family) }
                                    .onChange(of: fraction) { setFraction($0, for: family) }
                                    .onDisappear { setFraction(0, for: family) }
                            }
                        }
                        .tag(family)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .onChange(of: selection) { visibleFractions = [$0: 1] }
                VStack(spacing: 0) {
                    brand
                        .background(heightReader(for: .brand))
                        #if !os(tvOS)
                        .contentShape(Rectangle())
                        .gesture(headerDrag)
                        #endif
                    tabs
                        .background(heightReader(for: .tabs))
                        #if !os(tvOS)
                        .simultaneousGesture(headerDrag)
                        #endif
                }
                .background(GuidelineStyle.canvas)
                .offset(y: -collapse)
            }
            .onPreferenceChange(HeaderSize.self) { sizes in
                header = sizes
                record(depths[selection, default: 0], for: selection)
            }
        }
        .clipped()
    }

    private func heightReader(for part: HeaderPart) -> some View {
        GeometryReader { proxy in Color.clear.preference(key: HeaderSize.self, value: [part: proxy.size.height]) }
    }

    private func setFraction(_ fraction: CGFloat, for family: ComponentFamily) {
        guard visibleFractions[family, default: 0] != fraction else { return }
        visibleFractions[family] = fraction
    }

    #if !os(tvOS)
    private var headerDrag: some Gesture {
        DragGesture(coordinateSpace: .global)
            .onChanged { drag in
                guard abs(drag.translation.height) > abs(drag.translation.width) else { return }
                if headerDragOrigin == nil { headerDragOrigin = depths[selection, default: 0] }
                targets[selection] = max(0, (headerDragOrigin ?? 0) - drag.translation.height)
            }
            .onEnded { _ in headerDragOrigin = nil }
    }

    #endif

    private func record(_ depth: CGFloat, for family: ComponentFamily) {
        guard family == selection, let brandHeight = header[.brand] else { return }
        let depth = max(0, depth)
        depths[family] = depth
        let newCollapse = min(brandHeight, depth)
        guard collapse != newCollapse else { return }
        collapse = newCollapse
        // Inactive pages share the header's collapse, then keep their own reading position below it.
        for other in ComponentFamily.allCases where other != family {
            let target = newCollapse < brandHeight ? newCollapse : max(brandHeight, depths[other, default: 0])
            depths[other] = target
            targets[other] = target
        }
    }
}

private struct PageGeometry: Equatable {
    let depth: CGFloat
    let height: CGFloat
}

private struct ScrollingCards<Cards: View>: View {
    let family: ComponentFamily
    let selected: Bool
    let visibleHeaderHeight: CGFloat
    let collapse: CGFloat
    let readingDepth: CGFloat
    let scrollTarget: CGFloat?
    let cards: Cards
    let onScroll: (CGFloat) -> Void
    @State private var geometry: PageGeometry?

    private var restingDepth: CGFloat { collapse + readingDepth }

    var body: some View {
        GeometryReader { viewport in
            ScrollViewReader { reader in
                ScrollView(.vertical) {
                    let nativeDepth = geometry?.depth ?? 0
                    cards
                        // A neighbouring page can appear before its ScrollView restores its native offset.
                        .offset(y: (selected ? max(0, nativeDepth) : nativeDepth) - readingDepth)
                        .padding(.top, visibleHeaderHeight)
                        // Keep the scrollable distance constant as padding moves out from under the header.
                        .padding(.bottom, collapse)
                        .background {
                            GeometryReader { content in
                                let measured = PageGeometry(depth: -content.frame(in: .named(family)).minY,
                                                            height: content.size.height)
                                Color.clear
                                    .onAppear {
                                        geometry = measured
                                        restore(to: restingDepth, using: reader, geometry: measured, viewport: viewport.size.height)
                                    }
                                    .onChange(of: measured) { next in
                                        let previousDepth = geometry?.depth
                                        geometry = next
                                        if selected && previousDepth != next.depth { onScroll(next.depth) }
                                    }
                            }
                        }
                        .id(family)
                }
                .coordinateSpace(name: family)
                .accessibilityIdentifier(selected ? "catalog.scroll" : "catalog.scroll." + family.rawValue)
                .accessibilityHidden(!selected)
                .onChange(of: selected) { active in
                    if active { restore(to: restingDepth, using: reader, geometry: geometry, viewport: viewport.size.height) }
                }
                .onChange(of: scrollTarget) { target in
                    if let target { restore(to: target, using: reader, geometry: geometry, viewport: viewport.size.height) }
                }
            }
        }
    }

    private func restore(to depth: CGFloat, using reader: ScrollViewProxy, geometry: PageGeometry?, viewport: CGFloat) {
        guard let geometry, abs(depth - max(0, geometry.depth)) > 0.5 else { return }
        let travel = geometry.height - viewport
        guard travel > 0 else { return }
        let anchor = UnitPoint(x: 0, y: min(1, depth / travel))
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { reader.scrollTo(family, anchor: anchor) }
    }
}
#endif

#if os(macOS)
import AppKit
import SwiftUI

struct GuidelineMacPager<Content: View>: NSViewControllerRepresentable {
    @Binding var selection: ComponentFamily
    @Binding var visibleFractions: [ComponentFamily: CGFloat]
    let content: (ComponentFamily) -> Content

    func makeNSViewController(context: Context) -> Controller { Controller(self) }
    func updateNSViewController(_ controller: Controller, context: Context) { controller.update(self) }

    final class Controller: NSViewController {
        private var model: GuidelineMacPager
        private let families = ComponentFamily.allCases
        private let pages: [NSHostingController<Content>]
        private var position: CGFloat = 0
        private var swipeOrigin: ComponentFamily?
        private var pageDirection: CGFloat { view.userInterfaceLayoutDirection == .rightToLeft ? -1 : 1 }

        init(_ model: GuidelineMacPager) {
            self.model = model
            pages = ComponentFamily.allCases.map { NSHostingController(rootView: model.content($0)) }
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override func loadView() {
            view = NSView()
            view.wantsLayer = true
            view.layer?.masksToBounds = true
            for page in pages {
                addChild(page)
                view.addSubview(page.view)
            }
        }

        func update(_ next: GuidelineMacPager) {
            model = next
            for (family, page) in zip(families, pages) { page.rootView = next.content(family) }
            if swipeOrigin != next.selection {
                swipeOrigin = nil
                position = CGFloat(families.firstIndex(of: next.selection)!)
                view.needsLayout = true
            }
        }

        override func viewDidLayout() {
            super.viewDidLayout()
            layoutPages()
        }

        @discardableResult
        private func layoutPages() -> [ComponentFamily: CGFloat] {
            var fractions: [ComponentFamily: CGFloat] = [:]
            for (index, page) in pages.enumerated() {
                let distance = CGFloat(index) - position
                page.view.frame = view.bounds.offsetBy(dx: distance * pageDirection * view.bounds.width, dy: 0)
                page.view.isHidden = abs(distance) >= 1
                page.view.setAccessibilityHidden(families[index] != model.selection)
                if abs(distance) < 1 { fractions[families[index]] = 1 - abs(distance) }
            }
            return fractions
        }

        override func wantsScrollEventsForSwipeTracking(on axis: NSEvent.GestureAxis) -> Bool {
            (axis == .horizontal && NSEvent.isSwipeTrackingFromScrollEventsEnabled)
                || super.wantsScrollEventsForSwipeTracking(on: axis)
        }

        override func swipe(with event: NSEvent) {
            guard event.deltaX != 0 else { return super.swipe(with: event) }
            let next = families.firstIndex(of: model.selection)! + (event.deltaX * pageDirection > 0 ? -1 : 1)
            if families.indices.contains(next) { model.selection = families[next] }
        }

        override func scrollWheel(with event: NSEvent) {
            guard NSEvent.isSwipeTrackingFromScrollEventsEnabled,
                  event.phase == .began || event.phase == .changed,
                  abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) else {
                super.scrollWheel(with: event)
                return
            }
            guard swipeOrigin == nil else { return }
            let origin = model.selection
            let start = families.firstIndex(of: origin)!
            swipeOrigin = origin
            let rtl = pageDirection < 0
            let canSwipeLeft = rtl ? start > 0 : start < pages.count - 1
            let canSwipeRight = rtl ? start < pages.count - 1 : start > 0
            event.trackSwipeEvent(options: .lockDirection, dampenAmountThresholdMin: canSwipeLeft ? -1 : 0,
                                 max: canSwipeRight ? 1 : 0) { [weak self] amount, _, complete, stop in
                guard let self, self.swipeOrigin == origin, self.model.selection == origin else {
                    stop.pointee = true
                    return
                }
                self.position = min(CGFloat(self.pages.count - 1), max(0, CGFloat(start) - amount * self.pageDirection))
                self.model.visibleFractions = self.layoutPages()
                if complete {
                    self.swipeOrigin = nil
                    self.model.selection = self.families[Int(self.position.rounded())]
                }
            }
        }
    }
}
#endif
