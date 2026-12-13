import SwiftUI

public enum CastError: Error, Equatable {
    case unavailableHost
    case presentationsDisabled
    case expiredHandle
    case modelTypeMismatch
    case missingGenerator(CastKind, String)
}

public typealias CastResult = Result<CastHandle, CastError>

/// Install the application's rules at startup. A presenter can also provide local rules.
@MainActor
public struct CastConfiguration {
    private var nativeStyles: [CastKind: CastNativeStyle] = [:]
    private var layouts: [CastKind: CastLayout] = [:]
    private var rules: [Key: Rules] = [:]

    public init() {}

    public subscript(native kind: CastKind) -> CastNativeStyle {
        get { nativeStyles[kind] ?? CastNativeStyle() }
        set { nativeStyles[kind] = newValue }
    }

    public subscript(layout kind: CastKind) -> CastLayout {
        get { layouts[kind] ?? CastLayout() }
        set { layouts[kind] = newValue }
    }

    public mutating func register<Model, Card: View>(
        _ kind: CastKind, for type: Model.Type,
        when matches: ((Model, String?) -> Bool)? = nil,
        @ViewBuilder card: @escaping @MainActor (Model, CastContext) -> Card
    ) {
        let renderer = CastRenderer(card)
        add(kind, type, matches) { model in .card(renderer.bind(model)) }
    }

    public mutating func registerConversion<Model>(
        _ kind: CastKind, for type: Model.Type,
        when matches: ((Model, String?) -> Bool)? = nil,
        toContent: @escaping @MainActor (Model) -> CastContent
    ) {
        precondition(type != CastContent.self, "A conversion must originate from a business model.")
        add(kind, type, matches) { model in .content(toContent(model)) }
    }

    static let builtIn: Self = {
        var configuration = Self()
        for kind: CastKind in [.toast, .alert, .sheet, .capsule] {
            let renderer = CastRenderer<CastContent>(nativeKind: kind) { content, context in
                CastNativeCardLayout(kind: kind, style: context.style).body(for: content, context: context)
            }
            configuration.add(kind, CastContent.self, nil) { .card(renderer.bind($0)) }
        }
        return configuration
    }()

    private struct Key: Hashable {
        let kind: CastKind
        let type: ObjectIdentifier
    }
    private typealias Rule = @MainActor (Any, String?) -> Match?
    private struct Rules {
        var conditional: [Rule] = []
        var fallback: Rule?
    }
    enum Match {
        case card(CastBoundCard)
        case content(CastContent)
    }

    private mutating func add<Model>(_ kind: CastKind, _ type: Model.Type,
                                     _ matches: ((Model, String?) -> Bool)?,
                                     build: @escaping @MainActor (Model) -> Match) {
        let key = Key(kind: kind, type: ObjectIdentifier(type))
        let rule: Rule = { value, id in
            guard let model = value as? Model, matches?(model, id) ?? true else { return nil }
            return build(model)
        }
        if matches == nil { rules[key, default: Rules()].fallback = rule }
        else { rules[key, default: Rules()].conditional.append(rule) }
    }

    func match(_ kind: CastKind, _ model: CastModelValue, id: String?) -> Match? {
        guard let group = rules[Key(kind: kind, type: model.type)] else { return nil }
        for rule in group.conditional.reversed() {
            if let result = rule(model.value, id) { return result }
        }
        return group.fallback?(model.value, id)
    }
}

/// Only the heterogeneous presenter storage erases model and view types.
struct CastModelValue {
    let value: Any
    let type: ObjectIdentifier
    let name: String
    init<Model>(_ model: Model) {
        value = model
        let modelType = Swift.type(of: model as Any)
        type = ObjectIdentifier(modelType)
        name = String(reflecting: modelType)
    }
}

struct CastBoundCard {
    let id: UUID
    let nativeKind: CastKind?
    let build: @MainActor (CastContext) -> AnyView
}

struct CastRenderer<Model> {
    let id = UUID()
    let nativeKind: CastKind?
    let build: @MainActor (Model, CastContext) -> AnyView

    init<Card: View>(nativeKind: CastKind? = nil, _ card: @escaping @MainActor (Model, CastContext) -> Card) {
        self.nativeKind = nativeKind
        build = { AnyView(card($0, $1)) }
    }

    @MainActor func bind(_ model: Model) -> CastBoundCard {
        CastBoundCard(id: id, nativeKind: nativeKind) { build(model, $0) }
    }
}

struct CastRendering {
    var source: CastModelValue
    var content: CastContent?
    let card: CastBoundCard
    var inline: (@MainActor (CastModelValue) -> CastBoundCard?)?
    var accessory: (@MainActor (CastContext) -> AnyView)?
}
