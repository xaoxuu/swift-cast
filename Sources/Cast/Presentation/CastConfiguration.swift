import SwiftUI

/// A failure to present, update, or edit a Cast instance.
///
/// **简体中文** 展示、更新或修改浮层实例时发生的错误。
///
/// **繁體中文** 呈現、更新或修改浮層實例時發生的錯誤。
public enum CastError: Error, Equatable {
    /// No host could be selected, or the selected host is no longer active.
    ///
    /// **简体中文** 无法确定宿主，或选定的宿主已失效。
    ///
    /// **繁體中文** 無法判定宿主，或選定的宿主已失效。
    case unavailableHost

    /// The presenter has suspended the creation of new instances.
    ///
    /// **简体中文** 展示器已暂停创建新实例。
    ///
    /// **繁體中文** 呈現器已暫停建立新實例。
    case presentationsDisabled

    /// The handle's instance or its presenter no longer exists.
    ///
    /// **简体中文** 句柄对应的实例或展示器已不存在。
    ///
    /// **繁體中文** 控制代碼對應的實例或呈現器已不存在。
    case expiredHandle

    /// The model type is incompatible with the requested edit or custom card builder.
    ///
    /// **简体中文** 模型类型与修改操作或自定义卡片生成器不匹配。
    ///
    /// **繁體中文** 模型型別與修改操作或自訂卡片產生器不相符。
    case modelTypeMismatch

    /// No generator matched the supplied component kind and model type name.
    ///
    /// **简体中文** 找不到与指定组件类型和模型类型名称对应的生成器。
    ///
    /// **繁體中文** 找不到與指定元件種類及模型型別名稱對應的產生器。
    case missingGenerator(CastKind, String)
}

/// The handle of a successful presentation or the error that prevented it.
///
/// **简体中文** 展示成功时的句柄或导致展示失败的错误。
///
/// **繁體中文** 呈現成功時的控制代碼或導致呈現失敗的錯誤。
public typealias CastResult = Result<CastHandle, CastError>

/// Card builders, conversions, and style overrides for the app or a single host.
///
/// Host rules take priority over app rules.
///
/// **简体中文** 应用或单个宿主的卡片生成器、转换规则和样式设置。宿主规则优先于应用规则。
///
/// **繁體中文** 應用程式或單一宿主的卡片產生器、轉換規則與樣式設定。宿主規則優先於應用程式規則。
@MainActor
public struct CastConfiguration {
    private var nativeStyles: [CastKind: CastNativeStyle] = [:]
    private var layouts: [CastKind: CastLayout] = [:]
    private var rules: [Key: Rules] = [:]

    /// Creates a configuration without overrides or registered rules.
    ///
    /// **简体中文** 创建没有覆盖项或注册规则的配置。
    ///
    /// **繁體中文** 建立沒有覆寫項目或註冊規則的設定。
    public init() {}

    /// Accesses the built-in card style overrides for a component.
    ///
    /// **简体中文** 读写指定组件的内置卡片样式。
    ///
    /// **繁體中文** 讀寫指定元件的內建卡片樣式。
    ///
    /// - Parameter kind: The component to style.
    ///   **简** 要设置样式的组件。
    ///   **繁** 要設定樣式的元件。
    /// - Returns: The stored style, or a style with no overrides if none is set.
    ///   **简** 已保存的样式。未设置时返回没有覆盖项的样式。
    ///   **繁** 已儲存的樣式。未設定時回傳沒有覆寫項目的樣式。
    public subscript(native kind: CastKind) -> CastNativeStyle {
        get { nativeStyles[kind] ?? CastNativeStyle() }
        set { nativeStyles[kind] = newValue }
    }

    /// Accesses the layout and timing overrides for a component.
    ///
    /// **简体中文** 读写指定组件的布局和计时设置。
    ///
    /// **繁體中文** 讀寫指定元件的佈局與計時設定。
    ///
    /// - Parameter kind: The component to configure.
    ///   **简** 要配置的组件。
    ///   **繁** 要設定的元件。
    /// - Returns: The stored layout, or a layout with no overrides if none is set.
    ///   **简** 已保存的布局。未设置时返回没有覆盖项的布局。
    ///   **繁** 已儲存的佈局。未設定時回傳沒有覆寫項目的佈局。
    public subscript(layout kind: CastKind) -> CastLayout {
        get { layouts[kind] ?? CastLayout() }
        set { layouts[kind] = newValue }
    }

    /// Registers a card builder for a component and model type.
    ///
    /// **简体中文** 为指定组件和模型类型注册卡片生成器。
    ///
    /// **繁體中文** 為指定元件與模型型別註冊卡片產生器。
    ///
    /// - Parameters:
    ///   - kind: The component to present.
    ///     **简** 要展示的组件。
    ///     **繁** 要呈現的元件。
    ///   - type: The model type to match.
    ///     **简** 要匹配的模型类型。
    ///     **繁** 要比對的模型型別。
    ///   - matches: An optional test of the model and business ID. Omitting it replaces the fallback rule.
    ///     **简** 根据模型和业务 ID 判断规则是否适用。省略时替换默认规则。
    ///     **繁** 依模型與業務 ID 判斷規則是否適用。省略時會取代預設規則。
    ///   - card: The builder for the model and context. The most recent matching conditional rule takes priority in this configuration.
    ///     **简** 根据模型和上下文构建卡片。在当前配置中，最近注册且匹配的条件规则优先。
    ///     **繁** 依模型與上下文建構卡片。在目前設定中，最近註冊且符合條件的規則優先。
    public mutating func register<Model, Card: View>(
        _ kind: CastKind, for type: Model.Type,
        when matches: ((Model, String?) -> Bool)? = nil,
        @ViewBuilder card: @escaping @MainActor (Model, CastContext) -> Card
    ) {
        let renderer = CastRenderer(card)
        add(kind, type, matches) { model in .card(renderer.bind(model)) }
    }

    /// Registers a conversion to `CastContent` while preserving the original model on the handle.
    ///
    /// **简体中文** 注册到 `CastContent` 的转换规则，仍可通过句柄读取原始模型。
    ///
    /// **繁體中文** 註冊轉換為 `CastContent` 的規則，仍可透過控制代碼讀取原始模型。
    ///
    /// - Parameters:
    ///   - kind: The component to present.
    ///     **简** 要展示的组件。
    ///     **繁** 要呈現的元件。
    ///   - type: The model type to match.
    ///     **简** 要匹配的模型类型。
    ///     **繁** 要比對的模型型別。
    ///   - matches: An optional test of the model and business ID. Omitting it replaces the fallback rule.
    ///     **简** 根据模型和业务 ID 判断规则是否适用。省略时替换默认规则。
    ///     **繁** 依模型與業務 ID 判斷規則是否適用。省略時會取代預設規則。
    ///   - toContent: A conversion whose output goes through the usual `CastContent` generator lookup.
    ///     **简** 将模型转换为普通内容，再按 `CastContent` 的规则查找生成器。
    ///     **繁** 將模型轉為一般內容，再依 `CastContent` 的規則查找產生器。
    /// - Precondition: The source type must differ from `CastContent`.
    ///   **简** 源类型不能是 `CastContent`。
    ///   **繁** 來源型別不可為 `CastContent`。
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
