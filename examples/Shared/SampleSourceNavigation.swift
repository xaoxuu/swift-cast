import SwiftUI

private extension EnvironmentValues {
    @Entry var sampleSourceSelection: Binding<SampleSource.Selection?> = .constant(nil)
}

extension View {
    func sampleSourceDestination(_ selection: Binding<SampleSource.Selection?>) -> some View {
        modifier(SourceDestination(selection: selection))
            .environment(\.sampleSourceSelection, selection)
    }

    func sampleSource(_ source: SampleSource, title: String) -> some View {
        modifier(SourceToolbar(item: .init(source: source, title: title)))
    }
}

private struct SourceDestination: ViewModifier {
    @Binding var selection: SampleSource.Selection?

    func body(content: Content) -> some View {
        let isPresented = Binding { selection != nil } set: { if !$0 { selection = nil } }
        if #available(iOS 16, macOS 13, tvOS 16, watchOS 9, *) {
            content.navigationDestination(isPresented: isPresented) { page }
        } else {
            content.background {
                NavigationLink(isActive: isPresented) { page } label: { EmptyView() }
                    .hidden()
            }
        }
    }

    @ViewBuilder private var page: some View {
        if let selection { SampleSourcePage(selection: selection).id(selection) }
    }
}

private struct SourceToolbar: ViewModifier {
    let item: SampleSource.Selection
    @Environment(\.sampleSourceSelection) private var selection

    func body(content: Content) -> some View {
        content.toolbar {
            Button { selection.wrappedValue = item } label: {
                Label("查看源码", systemImage: SampleSource.symbol).labelStyle(.iconOnly)
            }
            .accessibilityIdentifier("showSource")
        }
    }
}
