import SwiftUI

struct GuidelineOptions: View {
    let options: [GuidelineSpec.Option]
    let values: [String: String]
    let cardID: String
    let select: (String, String) -> Void

    @State private var width: CGFloat = 0
    @State private var widths: [String: CGFloat] = [:]
    @State private var picking: GuidelineSpec.Option?
    @ScaledMetric(relativeTo: .subheadline) private var fontSize = 14.0
    @ScaledMetric(relativeTo: .caption) private var indicatorSize = 12.0

    var body: some View {
        layout
        #if os(watchOS) || os(tvOS)
        .sheet(item: $picking) { option in
            List(option.values) { choice in
                SwiftUI.Button(choice.label.localized) {
                    select(option.key, choice.value)
                    picking = nil
                }
            }
        }
        #endif
    }

    @ViewBuilder private var layout: some View {
        if #available(iOS 16, macOS 13, tvOS 16, watchOS 9, *) {
            OptionFlow {
                ForEach(options) { option in optionButton(option) }
            }
        } else {
            measuredRows
        }
    }

    private func optionButton(_ option: GuidelineSpec.Option) -> some View {
        control(option)
            .accessibilityLabel(option.title.localized)
            .accessibilityValue(valueLabel(option))
            .accessibilityIdentifier("option." + cardID + "." + option.key)
    }

    private var measuredRows: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 8) {
                    ForEach(row) { option in optionButton(option) }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            GeometryReader { geometry in
                Color.clear.preference(key: AvailableWidth.self, value: geometry.size.width)
            }
        }
        .background {
            HStack(spacing: 0) {
                ForEach(options) { option in
                    label(option).background {
                        GeometryReader { geometry in
                            Color.clear.preference(key: LabelWidths.self, value: [option.key: geometry.size.width])
                        }
                    }
                }
            }
            .fixedSize()
            .hidden()
            .accessibilityHidden(true)
        }
        .onPreferenceChange(AvailableWidth.self) { width = $0 }
        .onPreferenceChange(LabelWidths.self) { widths = $0 }
    }

    private var rows: [[GuidelineSpec.Option]] {
        var result: [[GuidelineSpec.Option]] = []
        var used: CGFloat = 0
        for option in options {
            let size = widths[option.key] ?? width
            if result.isEmpty || used + 8 + size > width {
                result.append([option])
                used = size
            } else {
                result[result.count - 1].append(option)
                used += 8 + size
            }
        }
        return result
    }

    @ViewBuilder private func control(_ option: GuidelineSpec.Option) -> some View {
        #if os(watchOS) || os(tvOS)
        SwiftUI.Button { picking = option } label: { label(option) }
            .buttonStyle(.plain)
        #else
        Menu {
            Picker(option.title.localized, selection: Binding {
                values[option.key] ?? option.initial
            } set: { value in
                select(option.key, value)
            }) {
                ForEach(option.values) { choice in Text(choice.label.localized).tag(choice.value) }
            }
        } label: {
            label(option)
        }
        #if os(macOS)
        .menuStyle(.borderlessButton)
        #endif
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        #endif
    }

    private func valueLabel(_ option: GuidelineSpec.Option) -> String {
        option.values.first { $0.value == values[option.key] }?.label.localized ?? ""
    }

    private func label(_ option: GuidelineSpec.Option) -> some View {
        HStack(spacing: 4) {
            Text("\(option.title.localized): \(valueLabel(option))")
                .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: indicatorSize, weight: .medium, design: .rounded))
                .foregroundStyle(Color.primary.opacity(0.5))
        }
        .foregroundStyle(.primary)
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .padding(.vertical, 4)
        .frame(minHeight: 32)
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color(white: 136 / 255), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
        }
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }

    private enum AvailableWidth: PreferenceKey {
        static let defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
    }

    private enum LabelWidths: PreferenceKey {
        static let defaultValue: [String: CGFloat] = [:]
        static func reduce(value: inout [String: CGFloat], nextValue: () -> [String: CGFloat]) {
            value.merge(nextValue(), uniquingKeysWith: { _, new in new })
        }
    }
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
private struct OptionFlow: Layout {
    private let spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frames = frames(for: subviews, width: proposal.width)
        let idealWidth = frames.map(\.maxX).max() ?? 0
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? idealWidth
        return CGSize(width: width, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, frames(for: subviews, width: bounds.width)) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          anchor: .topLeading, proposal: ProposedViewSize(frame.size))
        }
    }

    private func frames(for subviews: Subviews, width: CGFloat?) -> [CGRect] {
        let limit = width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        return subviews.map { subview in
            var size = subview.sizeThatFits(.unspecified)
            if size.width > limit {
                size = subview.sizeThatFits(ProposedViewSize(width: limit, height: nil))
            }
            if x > 0, x + size.width > limit {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            let frame = CGRect(origin: CGPoint(x: x, y: y), size: size)
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            return frame
        }
    }
}
