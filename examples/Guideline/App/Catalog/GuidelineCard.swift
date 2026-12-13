import SwiftUI

enum GuidelineStyle {
    static let accent = Color(red: 1, green: 64 / 255, blue: 0)
    static let canvas = Color("GuideCanvas")
    static let surface = Color("CardBackground")
}

struct GuidelineCard: View {
    let card: GuidelineSpec.Card
    let id: String
    @Binding var overrides: [String: String]
    let viewCode: (GuidelineExample) -> Void
    let run: (GuidelineExample) -> Void
    @State private var sequence = 0
    @ScaledMetric(relativeTo: .title3) private var titleSize = 20.0
    @ScaledMetric(relativeTo: .subheadline) private var bodySize = 14.0

    var body: some View {
        let values = card.values(overrides: overrides)
        let options = card.visibleOptions(values)
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text(card.title.localized)
                    .font(.system(size: titleSize, weight: .semibold, design: .rounded))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("title." + id)
                Text(card.description.localized)
                    .font(.system(size: bodySize, design: .rounded))
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(8)

            if !options.isEmpty {
                GuidelineOptions(options: options, values: values, cardID: id) { key, value in
                    overrides[key] = value
                }
                .padding(8)
            }
            Image(decorative: "guide.divider")
                .resizable()
                .frame(height: 16)
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                GuidelineActionButton(action: .code) { viewCode(example(values)) }
                    .accessibilityIdentifier("code." + id)
                GuidelineActionButton(action: .run) {
                    sequence += 1
                    run(example(values))
                }
                .accessibilityIdentifier("run." + id)
            }
            .padding(8)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GuidelineStyle.surface, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.04), radius: 4, y: 4)
    }

    private func example(_ values: [String: String]) -> GuidelineExample {
        GuidelineExample.resolve(card: card, values: values, sequence: max(1, sequence))
    }
}

private struct GuidelineActionButton: View {
    enum Action { case code, run }
    let action: Action
    let perform: () -> Void
    @ScaledMetric(relativeTo: .subheadline) private var codeSize = 14.0
    @ScaledMetric(relativeTo: .body) private var runSize = 16.0

    var body: some View {
        let main = action == .run
        SwiftUI.Button(action: perform) {
            HStack(spacing: 8) {
                Image(systemName: main ? "play.fill" : "chevron.left.forwardslash.chevron.right")
                Text(main ? LocalizedStringKey("Run") : LocalizedStringKey("Code"))
            }
            .font(.system(size: main ? runSize : codeSize, weight: main ? .heavy : .semibold, design: .rounded))
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .frame(minHeight: 40)
            .foregroundStyle(main ? .white : Color.primary)
            .background(main ? GuidelineStyle.accent : Color.primary.opacity(0.05),
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
