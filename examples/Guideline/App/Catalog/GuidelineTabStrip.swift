import SwiftUI

struct GuidelineTabStrip: View {
    @Binding var selection: ComponentFamily
    @Binding var visibleFractions: [ComponentFamily: CGFloat]
    let width: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ComponentFamily.allCases) { family in
                        let fraction = visibleFractions[family, default: 0]
                        let inkOpacity = 0.5 + 0.5 * fraction
                        SwiftUI.Button {
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                                selection = family
                            }
                        } label: {
                            Text(verbatim: family.rawValue)
                                .foregroundStyle(.primary)
                                .overlay(alignment: .leading) {
                                    Text(verbatim: String(family.rawValue.prefix(1)))
                                        .foregroundStyle(GuidelineStyle.accent)
                                        // After the whole word is dimmed, the accent's contribution is exactly the visible fraction.
                                        .opacity(fraction / inkOpacity)
                                        .accessibilityHidden(true)
                                }
                                .font(.custom("Fascinate-Regular", size: 20, relativeTo: .body))
                                // The initial belongs to the Latin component name in every interface language.
                                .environment(\.layoutDirection, .leftToRight)
                                .fixedSize()
                                .compositingGroup()
                                .opacity(inkOpacity)
                                .padding(8)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(family.rawValue)
                        .accessibilityHint(family.catalog.purpose.localized)
                        .accessibilityAddTraits(family == selection ? .isSelected : [])
                        .accessibilityIdentifier("tab." + family.rawValue)
                        .id(family)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minWidth: width)
            }
            .onChange(of: selection) { reader.scrollTo($0) }
        }
        .background(GuidelineStyle.canvas)
    }
}
