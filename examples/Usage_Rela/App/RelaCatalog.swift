import Cast
import SwiftUI

struct RelaCatalog: View {
    @StateObject private var examples: LiveRoomExamples
    @State private var reading: SampleSource.Selection?

    init(presenter: CastPresenter) {
        _examples = StateObject(wrappedValue: LiveRoomExamples(presenter: presenter))
    }

    var body: some View {
        if #available(iOS 16, *) {
            NavigationStack { catalog }
        } else {
            NavigationView { catalog }.navigationViewStyle(.stack)
        }
    }

    private var catalog: some View {
        List {
            ForEach(RelaGroup.allCases, id: \.self) { group in
                Section {
                    ForEach(group.examples) { example in row(example) }
                } header: {
                    Text(group.rawValue).textCase(nil)
                }
            }
        }
        .listStyle(.insetGrouped)
        .accessibilityIdentifier("rela.catalog")
        .navigationTitle("Usage_Rela")
        .sampleSourceDestination($reading)
    }

    private func row(_ example: RelaExample) -> some View {
        let result = examples.results[example]
        return VStack(alignment: .leading, spacing: 0) {
            SampleRow(title: example.title, value: result ?? "",
                      runID: "run." + example.rawValue, sourceID: "source." + example.rawValue) {
                examples.run(example)
            } viewSource: {
                reading = .init(source: example.source, title: example.title)
            }
            Group {
                if let result {
                    Text(result).font(.footnote).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                if example == .queue { queueControls }
                if example == .network, examples.results[.network] != nil {
                    control("模拟列表加载失败", action: examples.showListFailure)
                }
            }
            .padding(.trailing, sampleListMargin)
        }
        .sampleRowInsets(hasSourceButton: true)
    }

    @ViewBuilder private var queueControls: some View {
        switch examples.queue {
        case .open:
            control("申请排麦", action: examples.joinQueue)
        case .waiting:
            control("模拟前一位上麦", action: examples.advanceQueue)
            control("取消排麦", action: examples.cancelQueue)
        case .closed, .called:
            EmptyView()
        }
    }

    private func control(_ title: String, action: @escaping () -> Void) -> some View {
        SwiftUI.Button(action: action) {
            Text(title).font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: sampleControlSize, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
