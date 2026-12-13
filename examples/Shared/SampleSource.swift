import Foundation

struct SampleSource: Hashable {
    static let symbol = "chevron.left.forwardslash.chevron.right"

    struct Selection: Hashable, Identifiable {
        var id: Self { self }
        let source: SampleSource
        let title: String
    }

    struct File: Hashable {
        let name: String
        let regions: [String]

        func read(full: Bool, callLine: Int?) throws -> String {
            guard let url = Bundle.main.url(forResource: name, withExtension: "swift", subdirectory: "Recipes")
            else { throw CocoaError(.fileNoSuchFile) }
            let contents = try String(contentsOf: url, encoding: .utf8)
            guard !full, !regions.isEmpty else { return contents }
            // Excerpts have explicit boundaries in the compiled file, including any supporting views.
            let lines = contents.components(separatedBy: "\n")
            var parts: [String] = []
            if let callLine, lines.indices.contains(callLine - 1) {
                parts.append(lines[callLine - 1].trimmingCharacters(in: .whitespaces))
            }
            parts += try regions.map { region in
                guard let start = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "// sample: " + region }),
                      let end = lines[(start + 1)...].firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "// end-sample" })
                else { throw CocoaError(.fileReadCorruptFile) }
                let indent = lines[start].prefix(while: { $0 == " " }).count
                return lines[(start + 1)..<end].map { String($0.dropFirst(min(indent, $0.prefix(while: { $0 == " " }).count))) }
                    .joined(separator: "\n")
            }
            return parts.joined(separator: "\n\n")
        }
    }

    let files: [File]
    var callLine: Int?
    var configuration: String?

    init(_ file: String, _ regions: [String] = [], also: [File] = []) {
        files = [File(name: file, regions: regions)] + also
    }
}
