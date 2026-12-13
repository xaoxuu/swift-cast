import SwiftUI

struct CastActions: View {
    @ObservedObject var entry: CastEntry
    let actions: [CastAction]
    let style: CastValues<CastNativeStyle>
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var available: CGFloat = 0
    @State private var idealRowWidth: CGFloat = 0

    private var isAlert: Bool { entry.presentation.kind == .alert }
    private var arrangement: CastActionArrangement {
        CastActionArrangement(kind: entry.presentation.kind, layout: style[\.actionLayout] ?? .automatic,
                              accessibilitySize: typeSize.isAccessibilitySize)
    }

    var body: some View {
        if #available(iOS 16, macOS 13, tvOS 16, watchOS 9, *) {
            CastActionStackLayout(arrangement: arrangement) {
                ForEach(actions, id: \.identity) { action in
                    button(action).layoutValue(key: CastCancelAction.self, value: action.role == .cancel)
                }
            }
                .frame(maxWidth: .infinity)
        } else {
            let vertical = arrangement.isVertical(count: actions.count, available: available, idealRowWidth: idealRowWidth)
            let ordered = arrangement.indices(cancel: actions.map { $0.role == .cancel }, vertical: vertical).map { actions[$0] }
            Group {
                let buttons = ForEach(ordered, id: \.identity) { button($0) }
                if vertical { VStack(spacing: 8) { buttons } }
                else { HStack(spacing: 8) { buttons } }
            }
            .frame(maxWidth: .infinity)
            .background {
                GeometryReader { geometry in
                    Color.clear.onAppear { available = geometry.size.width }
                        .onChange(of: geometry.size.width) { available = $0 }
                }
            }
            .background {
                // Only labels participate in this fallback measurement, including for generated button styles.
                Group {
                    if isAlert { ZStack { measurementLabels } }
                    else { HStack(spacing: 8) { measurementLabels } }
                }
                .fixedSize()
                .background {
                    GeometryReader { geometry in
                        let width = isAlert ? arrangement.equalColumnWidth(geometry.size.width, count: actions.count) : geometry.size.width
                        Color.clear.onAppear { idealRowWidth = width }.onChange(of: width) { idealRowWidth = $0 }
                    }
                }
                .hidden().accessibilityHidden(true)
            }
        }
    }

    private var measurementLabels: some View {
        ForEach(actions, id: \.identity) { action in
            Text(action.title).font(.body).padding(.horizontal, 16)
        }
    }

    @ViewBuilder private func button(_ action: CastAction) -> some View {
        let appearance = style.appearance(for: action, default: defaultStyle(for: action))
        let button = SwiftUI.Button(role: action.role) { entry.perform(action.handler) } label: {
            if isAlert {
                Text(action.title).font(.body)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minWidth: 0, maxWidth: .infinity)
            } else { Text(action.title) }
        }
        .buttonStyle(appearance)
        .disabled(!action.isEnabled)
        if isAlert { button.controlSize(.large) }
        else { button }
    }

    private func defaultStyle(for action: CastAction) -> CastButtonStyle {
        guard isAlert else { return .glass }
        let foreground: Color = action.role == .destructive ? .red : style[\.tint] ?? .primary
        return .solid(.primary.opacity(0.09), foreground: foreground)
    }
}
