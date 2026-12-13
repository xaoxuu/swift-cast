import Cast
import SwiftUI

struct GuidelineCatalog: View {
    let presenter: CastPresenter
    @State private var selection = ComponentFamily.capsule
    @State private var visibleFractions: [ComponentFamily: CGFloat] = [.capsule: 1]
    @State private var choices: [String: [String: String]] = [:]
    @State private var reading: SampleSource.Selection?
    #if os(macOS) || os(watchOS)
    @State private var pageHeights: [ComponentFamily: CGFloat] = [:]
    #endif

    var body: some View {
        GeometryReader { viewport in
            #if os(macOS) || os(watchOS)
            catalog(viewport: viewport.size)
                .clipped()
            #else
            GuidelinePager(selection: $selection, visibleFractions: $visibleFractions,
                           brand: brandHeader(compact: viewport.size.height < 400),
                           tabs: tabs(width: viewport.size.width)) { family in
                page(family)
                    #if os(iOS)
                    .padding(.bottom, viewport.safeAreaInsets.bottom)
                    #endif
            }
            #if os(iOS)
            .ignoresSafeArea(.container, edges: .bottom)
            #endif
            #endif
        }
        .background(GuidelineStyle.canvas.ignoresSafeArea())
        .sheet(item: $reading) { selection in
            sourceSheet(selection)
                #if os(macOS)
                .frame(minWidth: 480, minHeight: 400)
                #endif
        }
    }

    #if os(macOS) || os(watchOS)
    private func catalog(viewport: CGSize) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                brandHeader(compact: viewport.height < 400)
                LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                    Section {
                        platformPages
                            .frame(height: pageHeights[selection] ?? viewport.height, alignment: .top)
                            .clipped()
                            .accessibilityIdentifier("catalog.pages")
                    } header: {
                        tabs(width: viewport.width)
                    }
                }
            }
        }
        .accessibilityIdentifier("catalog.scroll")
    }
    #endif

    @ViewBuilder private func sourceSheet(_ selection: SampleSource.Selection) -> some View {
        let page = SampleSourcePage(selection: selection)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    SwiftUI.Button("Done") { reading = nil }
                }
            }
        if #available(iOS 16, macOS 13, tvOS 16, watchOS 9, *) {
            NavigationStack { page }
        } else {
            NavigationView { page }
                #if os(iOS) || os(watchOS) || os(tvOS)
                .navigationViewStyle(.stack)
                #endif
        }
    }

    #if os(macOS) || os(watchOS)
    @ViewBuilder private var platformPages: some View {
        #if os(macOS)
        GuidelineMacPager(selection: $selection, visibleFractions: $visibleFractions, content: measuredPage)
            .onChange(of: selection) { visibleFractions = [$0: 1] }
        #else
        GeometryReader { viewport in
            let bounds = viewport.frame(in: .global)
            TabView(selection: $selection) {
                ForEach(ComponentFamily.allCases) { family in
                    measuredPage(family)
                        .background {
                            GeometryReader { page in
                                let frame = page.frame(in: .global)
                                let width = max(1, bounds.width)
                                let fraction = min(1, bounds.intersection(frame).width / width)
                                Color.clear.onChange(of: fraction) { fraction in
                                    visibleFractions[family] = fraction
                                }
                            }
                        }
                        .tag(family)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: selection) { visibleFractions = [$0: 1] }
        }
        #endif
    }

    private func measuredPage(_ family: ComponentFamily) -> some View {
        page(family)
            .background {
                GeometryReader { geometry in
                    Color.clear.preference(key: PageHeight.self, value: geometry.size.height)
                }
            }
            .onPreferenceChange(PageHeight.self) { height in
                if height > 0 { pageHeights[family] = height }
            }
            .frame(maxHeight: .infinity, alignment: .top)
    }
    #endif

    private func page(_ family: ComponentFamily) -> some View {
        let cards = family.catalog.cards
        return VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                if let group = card.group?.localized, index == 0 || group != cards[index - 1].group?.localized {
                    Text(group).font(.headline).accessibilityAddTraits(.isHeader)
                }
                cardView(card, family: family)
            }
        }
        .padding(16)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func cardView(_ card: GuidelineSpec.Card, family: ComponentFamily) -> some View {
        let id = family.rawValue + "." + card.id
        let overrides = Binding { choices[id] ?? [:] } set: { choices[id] = $0 }
        return GuidelineCard(card: card, id: id, overrides: overrides) { example in
            reading = SampleSource.Selection(source: example.source, title: card.title.localized)
        } run: { example in
            example.run(presenter)
        }
    }

    private func brandHeader(compact: Bool) -> some View {
        VStack(spacing: compact ? 2 : 8) {
            Text(verbatim: "CAST")
                .font(.custom("FascinateInline-Regular", fixedSize: compact ? 24 : 64))
                .foregroundStyle(.primary)
                .accessibilityAddTraits(.isImage)
                .accessibilityRemoveTraits(.isStaticText)
                .accessibilityIdentifier("catalog.wordmark")
            HStack(spacing: 8) {
                ForEach(["iphone", "ipad", "macbook", "applewatch", "tv", "vision.pro"], id: \.self) {
                    Image(systemName: $0)
                }
            }
            .symbolRenderingMode(.monochrome)
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .frame(height: 14)
            .accessibilityLabel("iPhone, iPad, Mac, Apple Watch, Apple TV, Apple Vision Pro")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 0 : 8)
        .padding(.top, compact ? 0 : 8)
        .padding(.bottom, compact ? 0 : 16)
    }

    private func tabs(width: CGFloat) -> some View {
        GuidelineTabStrip(selection: $selection, visibleFractions: $visibleFractions, width: width)
    }

}

#if os(macOS) || os(watchOS)
private enum PageHeight: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
#endif
