import SwiftUI

let sampleControlSize: CGFloat = 44

#if os(iOS)
var sampleListMargin: CGFloat {
    if #available(iOS 26, *) { 20 } else { 16 }
}
#endif

extension View {
    @ViewBuilder func sampleRowInsets(hasSourceButton: Bool = false) -> some View {
        #if os(iOS)
        if #available(iOS 26, *) {
            self.listRowInsets(.vertical, 4).listRowInsets(.trailing, hasSourceButton ? 0 : nil)
        } else {
            self.listRowInsets(EdgeInsets(top: 0, leading: sampleListMargin, bottom: 0,
                                          trailing: hasSourceButton ? 0 : sampleListMargin))
        }
        #else
        self
        #endif
    }
}

struct SampleRow: View {
    let title: String
    var subtitle: String?
    var hint = ""
    var value = ""
    let runID: String
    let sourceID: String
    let run: () -> Void
    let viewSource: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: run) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                    if let subtitle {
                        Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: sampleControlSize, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(title)
            .accessibilityHint(hint)
            .accessibilityValue(value)
            .accessibilityIdentifier(runID)

            Button(action: viewSource) {
                #if os(iOS)
                // Let the system chevron size the accessory column at the current text size.
                Image(systemName: "chevron.forward")
                    .font(.body)
                    .hidden()
                    .overlay {
                        Image(systemName: SampleSource.symbol)
                            .font(.body)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .fixedSize()
                    }
                    .frame(width: sampleControlSize, height: sampleControlSize, alignment: .trailing)
                    .padding(.trailing, sampleListMargin)
                    .contentShape(Rectangle())
                #else
                Image(systemName: SampleSource.symbol)
                    .frame(minWidth: sampleControlSize, minHeight: sampleControlSize)
                    .contentShape(Rectangle())
                #endif
            }
            .foregroundStyle(.secondary)
            .accessibilityLabel("查看源码 · \(title)")
            .accessibilityIdentifier(sourceID)
        }
        .buttonStyle(.plain)
    }
}

/// Keep the platform's list-button behavior and use the system label color for example actions.
struct SampleListButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label.foregroundStyle(.primary)
        }
        .buttonStyle(.automatic)
    }
}
