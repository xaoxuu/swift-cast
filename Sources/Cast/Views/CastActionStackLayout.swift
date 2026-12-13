import SwiftUI

struct CastActionArrangement {
    let kind: CastKind
    let layout: CastActionLayout
    let accessibilitySize: Bool
    func equalColumnWidth(_ widest: CGFloat, count: Int) -> CGFloat {
        CGFloat(count) * widest + CGFloat(max(0, count - 1)) * 8
    }

    func isVertical(count: Int, available: CGFloat, idealRowWidth: CGFloat) -> Bool {
        switch layout {
        case .horizontal: false
        case .vertical: true
        case .automatic:
            kind == .sheet || (kind == .alert && (count > 2 || accessibilitySize)) ||
                (available > 0 && idealRowWidth > available)
        }
    }

    func indices(cancel: [Bool], vertical: Bool) -> [Int] {
        let indices = Array(cancel.indices)
        guard kind == .alert, layout == .automatic, cancel.contains(true) else { return indices }
        return indices.filter { cancel[$0] != vertical } + indices.filter { cancel[$0] == vertical }
    }
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
enum CastCancelAction: LayoutValueKey {
    static let defaultValue = false
}

/// Choose the stack from the real buttons' ideal widths. The same controls survive axis changes.
@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
struct CastActionStackLayout: Layout {
    let arrangement: CastActionArrangement

    private func stack(width: CGFloat?, subviews: Subviews) -> (AnyLayout, Subviews) {
        let widths = subviews.map { $0.sizeThatFits(.unspecified).width }
        let ideal = arrangement.kind == .alert ? arrangement.equalColumnWidth(widths.max() ?? 0, count: widths.count) :
            widths.reduce(0, +) + CGFloat(max(0, widths.count - 1)) * 8
        let vertical = arrangement.isVertical(count: subviews.count, available: width ?? .infinity, idealRowWidth: ideal)
        let layout = vertical ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        let order = arrangement.indices(cancel: subviews.map { $0[CastCancelAction.self] }, vertical: vertical)
        return (layout, subviews[order.map { subviews.startIndex + $0 }])
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let (layout, ordered) = stack(width: proposal.width, subviews: subviews)
        var cache = layout.makeCache(subviews: ordered)
        return layout.sizeThatFits(proposal: proposal, subviews: ordered, cache: &cache)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (layout, ordered) = stack(width: proposal.width, subviews: subviews)
        var cache = layout.makeCache(subviews: ordered)
        layout.placeSubviews(in: bounds, proposal: proposal, subviews: ordered, cache: &cache)
    }
}
