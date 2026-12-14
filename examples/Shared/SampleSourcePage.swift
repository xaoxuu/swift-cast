import SwiftUI

struct SampleSourcePage: View {
    let selection: SampleSource.Selection
    @State private var full = false
    @State private var code = ""

    var body: some View {
        codeScroll
            .environment(\.layoutDirection, .leftToRight)
            .safeAreaInset(edge: .top, spacing: 0) { scopePicker }
            .navigationTitle(selection.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .task(id: full) {
                let source = selection.source
                do {
                    code = try source.files.enumerated().map { offset, file in
                        "// \(file.name).swift\n\n" + (try file.read(full: full, callLine: offset == 0 ? source.callLine : nil))
                    }.joined(separator: "\n\n")
                    if !full, let configuration = source.configuration {
                        code = configuration + "\n\n" + code
                    }
                } catch {
                    code = String(localized: "无法读取示例源码") + " · " + error.localizedDescription
                }
            }
    }

    private var scopePicker: some View {
        Picker("显示范围", selection: $full) {
            Text("仅此示例").tag(false)
            Text("完整文件").tag(true)
        }
        #if os(iOS) || os(macOS) || os(visionOS)
        .pickerStyle(.segmented)
        #endif
        .padding(.horizontal)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        #if os(watchOS) || os(tvOS)
        .background(.background)
        #else
        .background(.bar)
        #endif
    }

    @ViewBuilder private var codeScroll: some View {
        if #available(iOS 17, macOS 14, tvOS 17, watchOS 10, *) {
            ScrollView([.horizontal, .vertical]) { sourceText }
                .defaultScrollAnchor(.topLeading)
                .contentMargins(16, for: .scrollContent)
        } else {
            ScrollView([.horizontal, .vertical]) { sourceText.padding(16) }
        }
    }

    private var sourceText: some View {
        Text(verbatim: code)
            .font(.system(.footnote, design: .monospaced))
            .accessibilityIdentifier("sourceCode")
            #if os(iOS) || os(macOS) || os(visionOS)
            .textSelection(.enabled)
            #endif
    }
}
