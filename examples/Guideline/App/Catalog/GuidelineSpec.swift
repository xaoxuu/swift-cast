import Foundation

enum ComponentFamily: String, CaseIterable, Identifiable {
    case capsule = "Capsule", alert = "Alert", sheet = "Sheet", toast = "Toast"
    var id: Self { self }
}

struct GuidelineSpec: Decodable {
    let purpose: Copy
    let cards: [Card]

    struct Copy: Decodable {
        let simplified: String
        let traditional: String
        let english: String
        let arabic: String

        enum CodingKeys: String, CodingKey {
            case simplified = "zh-Hans", traditional = "zh-Hant", english = "en", arabic = "ar"
        }

        var localized: String {
            switch Bundle.main.preferredLocalizations.first {
            case "zh-Hans": simplified
            case "zh-Hant": traditional
            case "ar": arabic
            default: english
            }
        }
    }

    struct Card: Decodable, Identifiable {
        let id: String
        let title: Copy
        let description: Copy
        let group: Copy?
        let options: [Option]?
        let source: String?

        func visibleOptions(_ values: [String: String]) -> [Option] {
            (options ?? []).filter { option in
                guard let condition = option.visibleWhen else { return true }
                return values[condition.key].map(condition.values.contains) == true
            }
        }

        func values(overrides: [String: String]) -> [String: String] {
            Dictionary(uniqueKeysWithValues: (options ?? []).map { ($0.key, overrides[$0.key] ?? $0.initial) })
        }
    }

    struct Option: Decodable, Identifiable {
        let key: String
        let title: Copy
        let values: [Choice]
        let initial: String
        let visibleWhen: Condition?
        var id: String { key }

        enum CodingKeys: String, CodingKey {
            case key, title, values, visibleWhen, initial = "default"
        }

        struct Choice: Decodable, Identifiable {
            let value: String
            let label: Copy
            var id: String { value }
        }
        struct Condition: Decodable {
            let key: String
            let values: [String]
        }
    }

    static let components: [String: Self] = {
        do {
            guard let url = Bundle.main.url(forResource: "GuidelineCatalog", withExtension: "json")
            else { throw CocoaError(.fileNoSuchFile) }
            return try JSONDecoder().decode([String: Self].self, from: Data(contentsOf: url))
        } catch {
            preconditionFailure("Could not load the bundled demo-spec.yaml catalog: \(error)")
        }
    }()
}

extension ComponentFamily {
    var catalog: GuidelineSpec {
        guard let spec = GuidelineSpec.components[rawValue.lowercased()]
        else { preconditionFailure("Missing \(rawValue) in demo-spec.yaml") }
        return spec
    }
}
