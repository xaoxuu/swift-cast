import SwiftUI

/// The component a presentation request displays.
///
/// **简体中文** 展示请求指定的组件类型。
///
/// **繁體中文** 呈現請求指定的元件種類。
public enum CastKind: Sendable {
    /// A notification banner that allows interaction with the underlying screen.
    ///
    /// **简体中文** 允许用户继续操作页面的通知横幅。
    ///
    /// **繁體中文** 允許使用者繼續操作頁面的通知橫幅。
    case toast

    /// A modal alert that appears above the current content.
    ///
    /// **简体中文** 显示在当前内容上方的模态弹窗。
    ///
    /// **繁體中文** 顯示在目前內容上方的模態對話框。
    case alert

    /// An action panel presented by the system.
    ///
    /// **简体中文** 由系统呈现的操作面板。
    ///
    /// **繁體中文** 由系統呈現的操作面板。
    case sheet

    /// A compact status indicator that can queue behind another at the same position.
    ///
    /// **简体中文** 可在同一位置排队的紧凑状态胶囊。
    ///
    /// **繁體中文** 可在同一位置排隊的精簡狀態膠囊。
    case capsule
}

/// Utilities for deriving a business ID from a call site.
///
/// **简体中文** 根据调用位置生成业务 ID 的工具。
///
/// **繁體中文** 依呼叫位置產生業務 ID 的工具。
public enum CastID {
    /// Returns an identifier based on the caller's source location.
    ///
    /// **简体中文** 根据调用位置生成标识符。
    ///
    /// **繁體中文** 根據呼叫位置產生識別碼。
    ///
    /// - Parameters:
    ///   - file: The source file ID, defaulting to `#fileID`.
    ///     **简** 源文件标识符，默认为 `#fileID`。
    ///     **繁** 原始檔識別碼，預設為 `#fileID`。
    ///   - line: The line number, defaulting to `#line`.
    ///     **简** 调用行号，默认为 `#line`。
    ///     **繁** 呼叫行號，預設為 `#line`。
    /// - Returns: The file ID and line number joined by a colon.
    ///   **简** 用冒号连接的文件标识符和行号。
    ///   **繁** 以冒號連接的檔案識別碼與行號。
    public static func callSite(file: StaticString = #fileID, line: UInt = #line) -> String {
        "\(file):\(line)"
    }
}

/// A capsule's location within its host, with a separate queue at each position.
///
/// **简体中文** 胶囊在宿主中的位置，每个位置独立排队。
///
/// **繁體中文** 膠囊在宿主中的位置，各位置分別排隊。
public enum CastPosition: Sendable {
    /// The top of the host, above any toast banners.
    ///
    /// **简体中文** 宿主顶部，位于通知横幅上方。
    ///
    /// **繁體中文** 宿主頂端，位於通知橫幅上方。
    case top

    /// A position slightly above the center of the host.
    ///
    /// **简体中文** 宿主中心略偏上的位置。
    ///
    /// **繁體中文** 宿主中央略偏上的位置。
    case middle

    /// A position near the bottom of the host.
    ///
    /// **简体中文** 靠近宿主底部的位置。
    ///
    /// **繁體中文** 靠近宿主底部的位置。
    case bottom
}

/// A request that pairs a caller's model with a component and presentation options.
///
/// **简体中文** 将调用方的模型与组件和展示选项组合在一起的请求。
///
/// **繁體中文** 將呼叫端的模型與元件及呈現選項組合在一起的請求。
public struct CastPresentation<Model> {
    /// The component that determines which card rules apply.
    ///
    /// **简体中文** 决定适用卡片规则的组件类型。
    ///
    /// **繁體中文** 決定適用卡片規則的元件種類。
    public let kind: CastKind

    /// The source value the presenter passes to a card builder or conversion.
    ///
    /// **简体中文** 展示器传给卡片生成器或转换规则的原始值。
    ///
    /// **繁體中文** 呈現器傳給卡片產生器或轉換規則的原始值。
    public var model: Model

    /// The settings and callbacks specific to this request.
    ///
    /// **简体中文** 本次请求专用的设置和回调。
    ///
    /// **繁體中文** 本次請求專用的設定與回呼。
    public var options = CastOptions()
    var renderer: CastRenderer<Model>?
    var accessoryBuilder: (@MainActor (CastContext) -> AnyView)?

    /// Overrides the entire card for this request.
    ///
    /// **简体中文** 为本次请求自定义整张卡片。
    ///
    /// **繁體中文** 為本次請求自訂整張卡片。
    ///
    /// - Parameter build: A view builder that receives the model and presentation context.
    ///   **简** 接收模型和展示上下文的视图构建器。
    ///   **繁** 接收模型與呈現上下文的檢視建構器。
    /// - Returns: A copy whose card takes precedence over registered generators.
    ///   **简** 优先使用该卡片而跳过已注册生成器的请求副本。
    ///   **繁** 優先使用此卡片並略過已註冊產生器的請求副本。
    public func card<V: View>(@ViewBuilder _ build: @escaping @MainActor (Model, CastContext) -> V) -> Self {
        var result = self
        result.renderer = CastRenderer(build)
        return result
    }

    /// Adds an accessory between the content and actions of a built-in card.
    ///
    /// **简体中文** 在内置卡片的内容区和操作区之间添加附加视图。
    ///
    /// **繁體中文** 在內建卡片的內容區與操作區之間加入附加檢視。
    ///
    /// - Parameter build: A view builder that receives the presentation context.
    ///   **简** 接收展示上下文的视图构建器。
    ///   **繁** 接收呈現上下文的檢視建構器。
    /// - Returns: A copy that also exposes the accessory to custom cards through `CastContext.accessory`.
    ///   **简** 包含附加视图的请求副本。自定义卡片可通过 `CastContext.accessory` 读取该视图。
    ///   **繁** 包含附加檢視的請求副本。自訂卡片可透過 `CastContext.accessory` 讀取該檢視。
    public func accessory<V: View>(@ViewBuilder _ build: @escaping @MainActor (CastContext) -> V) -> Self {
        var result = self
        result.accessoryBuilder = { AnyView(build($0)) }
        return result
    }

    /// Creates a presentation request with default options.
    ///
    /// **简体中文** 使用默认选项创建展示请求。
    ///
    /// **繁體中文** 使用預設選項建立呈現請求。
    ///
    /// - Parameters:
    ///   - kind: The component to present.
    ///     **简** 要展示的组件。
    ///     **繁** 要呈現的元件。
    ///   - model: The model to associate with the request.
    ///     **简** 与请求关联的模型。
    ///     **繁** 與請求關聯的模型。
    public init(_ kind: CastKind, _ model: Model) {
        self.kind = kind
        self.model = model
    }

    func replacingModel<Value>(_ value: Value) -> CastPresentation<Value> {
        var result = CastPresentation<Value>(kind, value)
        result.options = options
        return result
    }

    // The concrete String and CastContent overloads take precedence over arbitrary business values.

    /// Creates a toast request for a model.
    ///
    /// **简体中文** 用模型创建通知横幅请求。
    ///
    /// **繁體中文** 使用模型建立通知橫幅請求。
    ///
    /// - Parameter model: The original model for the card builder or conversion.
    ///   **简** 传给卡片生成器或转换规则的原始模型。
    ///   **繁** 傳給卡片產生器或轉換規則的原始模型。
    /// - Returns: A toast request ready to pass to `show(_:id:)`.
    ///   **简** 可传给 `show(_:id:)` 的通知横幅请求。
    ///   **繁** 可傳給 `show(_:id:)` 的通知橫幅請求。
    @_disfavoredOverload public static func toast(_ model: Model) -> Self { Self(.toast, model) }

    /// Creates an alert request for a model.
    ///
    /// **简体中文** 用模型创建弹窗请求。
    ///
    /// **繁體中文** 使用模型建立彈窗請求。
    ///
    /// - Parameter model: The original model for the card builder or conversion.
    ///   **简** 传给卡片生成器或转换规则的原始模型。
    ///   **繁** 傳給卡片產生器或轉換規則的原始模型。
    /// - Returns: An alert request ready to pass to `show(_:id:)`.
    ///   **简** 可传给 `show(_:id:)` 的弹窗请求。
    ///   **繁** 可傳給 `show(_:id:)` 的彈窗請求。
    @_disfavoredOverload public static func alert(_ model: Model) -> Self { Self(.alert, model) }

    /// Creates a native sheet request for a model.
    ///
    /// **简体中文** 用模型创建原生操作面板请求。
    ///
    /// **繁體中文** 使用模型建立原生操作面板請求。
    ///
    /// - Parameter model: The original model for the card builder or conversion.
    ///   **简** 传给卡片生成器或转换规则的原始模型。
    ///   **繁** 傳給卡片產生器或轉換規則的原始模型。
    /// - Returns: A native sheet request ready to pass to `show(_:id:)`.
    ///   **简** 可传给 `show(_:id:)` 的原生操作面板请求。
    ///   **繁** 可傳給 `show(_:id:)` 的原生操作面板請求。
    @_disfavoredOverload public static func sheet(_ model: Model) -> Self { Self(.sheet, model) }

    /// Creates a capsule request for a model.
    ///
    /// **简体中文** 用模型创建状态胶囊请求。
    ///
    /// **繁體中文** 使用模型建立狀態膠囊請求。
    ///
    /// - Parameters:
    ///   - model: The original model for the card builder or conversion.
    ///     **简** 传给卡片生成器或转换规则的原始模型。
    ///     **繁** 傳給卡片產生器或轉換規則的原始模型。
    ///   - position: The capsule's location. Defaults to the top.
    ///     **简** 胶囊的位置，默认为顶部。
    ///     **繁** 膠囊的位置，預設為頂端。
    ///   - queued: Whether a new capsule waits its turn. By default it replaces the visible capsule at that position.
    ///     **简** 新胶囊是否排队等候。默认替换该位置可见的胶囊。
    ///     **繁** 新膠囊是否排隊等候。預設會取代該位置可見的膠囊。
    /// - Returns: A capsule request ready to pass to `show(_:id:)`.
    ///   **简** 可传给 `show(_:id:)` 的状态胶囊请求。
    ///   **繁** 可傳給 `show(_:id:)` 的狀態膠囊請求。
    @_disfavoredOverload public static func capsule(_ model: Model, position: CastPosition = .top, queued: Bool = false) -> Self {
        var request = Self(.capsule, model)
        request.options.position = position
        request.options.queued = queued
        return request
    }
}

/// Convenience requests for text and standard Cast content.
///
/// **简体中文** 使用文本和标准 Cast 内容创建请求的便捷入口。
///
/// **繁體中文** 使用文字與標準 Cast 內容建立請求的便利入口。
public extension CastPresentation where Model == CastContent {
    /// Creates a toast request with a text message.
    ///
    /// **简体中文** 用文本创建通知横幅请求。
    ///
    /// **繁體中文** 使用文字建立通知橫幅請求。
    ///
    /// - Parameter text: The message to display.
    ///   **简** 要显示的消息。
    ///   **繁** 要顯示的訊息。
    /// - Returns: A toast request with `text` stored in `CastContent.message`.
    ///   **简** 将 `text` 作为 `CastContent.message` 的通知横幅请求。
    ///   **繁** 將 `text` 作為 `CastContent.message` 的通知橫幅請求。
    static func toast(_ text: String) -> Self { .toast(CastContent(text)) }

    /// Creates an alert request with a text message.
    ///
    /// **简体中文** 用文本创建弹窗请求。
    ///
    /// **繁體中文** 使用文字建立彈窗請求。
    ///
    /// - Parameter text: The message to display.
    ///   **简** 要显示的消息。
    ///   **繁** 要顯示的訊息。
    /// - Returns: An alert request with `text` stored in `CastContent.message`.
    ///   **简** 将 `text` 作为 `CastContent.message` 的弹窗请求。
    ///   **繁** 將 `text` 作為 `CastContent.message` 的彈窗請求。
    static func alert(_ text: String) -> Self { .alert(CastContent(text)) }

    /// Creates a native sheet request with a text message.
    ///
    /// **简体中文** 用文本创建原生操作面板请求。
    ///
    /// **繁體中文** 使用文字建立原生操作面板請求。
    ///
    /// - Parameter text: The message to display.
    ///   **简** 要显示的消息。
    ///   **繁** 要顯示的訊息。
    /// - Returns: A native sheet request with `text` stored in `CastContent.message`.
    ///   **简** 将 `text` 作为 `CastContent.message` 的原生操作面板请求。
    ///   **繁** 將 `text` 作為 `CastContent.message` 的原生操作面板請求。
    static func sheet(_ text: String) -> Self { .sheet(CastContent(text)) }

    /// Creates a capsule request with a text message.
    ///
    /// **简体中文** 用文本创建状态胶囊请求。
    ///
    /// **繁體中文** 使用文字建立狀態膠囊請求。
    ///
    /// - Parameters:
    ///   - text: The message to display.
    ///     **简** 要显示的消息。
    ///     **繁** 要顯示的訊息。
    ///   - position: The capsule's location. Defaults to the top.
    ///     **简** 胶囊的位置，默认为顶部。
    ///     **繁** 膠囊的位置，預設為頂端。
    ///   - queued: Whether a new capsule waits its turn. By default it replaces the visible capsule at that position.
    ///     **简** 新胶囊是否排队等候。默认替换该位置可见的胶囊。
    ///     **繁** 新膠囊是否排隊等候。預設會取代該位置可見的膠囊。
    /// - Returns: A capsule request with `text` stored in `CastContent.message`.
    ///   **简** 将 `text` 作为 `CastContent.message` 的状态胶囊请求。
    ///   **繁** 將 `text` 作為 `CastContent.message` 的狀態膠囊請求。
    static func capsule(_ text: String, position: CastPosition = .top, queued: Bool = false) -> Self {
        .capsule(CastContent(text), position: position, queued: queued)
    }

    // Supply a concrete contextual type for shorthand such as .toast(.success("Saved")).

    /// Creates a toast request from `CastContent`.
    ///
    /// **简体中文** 用 `CastContent` 创建通知横幅请求。
    ///
    /// **繁體中文** 使用 `CastContent` 建立通知橫幅請求。
    ///
    /// - Parameter content: The content to display, including its actions and duration.
    ///   **简** 要展示的内容，包括操作和持续时间。
    ///   **繁** 要顯示的內容，包含操作與持續時間。
    /// - Returns: A toast request ready to pass to `show(_:id:)`.
    ///   **简** 可传给 `show(_:id:)` 的通知横幅请求。
    ///   **繁** 可傳給 `show(_:id:)` 的通知橫幅請求。
    static func toast(_ content: CastContent) -> Self { Self(.toast, content) }

    /// Creates an alert request from `CastContent`.
    ///
    /// **简体中文** 用 `CastContent` 创建弹窗请求。
    ///
    /// **繁體中文** 使用 `CastContent` 建立彈窗請求。
    ///
    /// - Parameter content: The content to display, including its actions and duration.
    ///   **简** 要展示的内容，包括操作和持续时间。
    ///   **繁** 要顯示的內容，包含操作與持續時間。
    /// - Returns: An alert request ready to pass to `show(_:id:)`.
    ///   **简** 可传给 `show(_:id:)` 的弹窗请求。
    ///   **繁** 可傳給 `show(_:id:)` 的彈窗請求。
    static func alert(_ content: CastContent) -> Self { Self(.alert, content) }

    /// Creates a native sheet request from `CastContent`.
    ///
    /// **简体中文** 用 `CastContent` 创建原生操作面板请求。
    ///
    /// **繁體中文** 使用 `CastContent` 建立原生操作面板請求。
    ///
    /// - Parameter content: The content to display, including its actions and duration.
    ///   **简** 要展示的内容，包括操作和持续时间。
    ///   **繁** 要顯示的內容，包含操作與持續時間。
    /// - Returns: A native sheet request ready to pass to `show(_:id:)`.
    ///   **简** 可传给 `show(_:id:)` 的原生操作面板请求。
    ///   **繁** 可傳給 `show(_:id:)` 的原生操作面板請求。
    static func sheet(_ content: CastContent) -> Self { Self(.sheet, content) }

    /// Creates a capsule request from `CastContent`.
    ///
    /// **简体中文** 用 `CastContent` 创建状态胶囊请求。
    ///
    /// **繁體中文** 使用 `CastContent` 建立狀態膠囊請求。
    ///
    /// - Parameters:
    ///   - content: The content to display, including its actions and duration.
    ///     **简** 要展示的内容，包括操作和持续时间。
    ///     **繁** 要顯示的內容，包含操作與持續時間。
    ///   - position: The capsule's location. Defaults to the top.
    ///     **简** 胶囊的位置，默认为顶部。
    ///     **繁** 膠囊的位置，預設為頂端。
    ///   - queued: Whether a new capsule waits its turn. By default it replaces the visible capsule at that position.
    ///     **简** 新胶囊是否排队等候。默认替换该位置可见的胶囊。
    ///     **繁** 新膠囊是否排隊等候。預設會取代該位置可見的膠囊。
    /// - Returns: A capsule request ready to pass to `show(_:id:)`.
    ///   **简** 可传给 `show(_:id:)` 的状态胶囊请求。
    ///   **繁** 可傳給 `show(_:id:)` 的狀態膠囊請求。
    static func capsule(_ content: CastContent, position: CastPosition = .top, queued: Bool = false) -> Self {
        var request = Self(.capsule, content)
        request.options.position = position
        request.options.queued = queued
        return request
    }
}

/// Settings and event handlers for a single presentation.
///
/// **简体中文** 单个浮层的设置和事件处理回调。
///
/// **繁體中文** 單一浮層的設定與事件處理回呼。
public struct CastOptions {
    /// The capsule's position, which defaults to the top.
    ///
    /// **简体中文** 胶囊的展示位置，默认为顶部。
    ///
    /// **繁體中文** 膠囊的呈現位置，預設為頂端。
    public var position: CastPosition = .top

    /// Whether a new capsule waits behind others at its position.
    ///
    /// By default it replaces the visible capsule.
    ///
    /// **简体中文** 新胶囊是否在指定位置排队，默认替换该位置可见的胶囊。
    ///
    /// **繁體中文** 新膠囊是否在指定位置排隊，預設會取代該位置可見的膠囊。
    public var queued = false

    /// Whether users can dismiss a toast or sheet interactively.
    ///
    /// Defaults to `true` and leaves programmatic dismissal available.
    ///
    /// **简体中文** 是否允许用户交互关闭横幅或面板。默认为 `true`，不影响通过代码关闭。
    ///
    /// **繁體中文** 是否允許使用者互動關閉橫幅或面板。預設為 `true`，不影響透過程式碼關閉。
    public var isRemovable = true

    /// The timeout override for this request.
    ///
    /// Use `.automatic` to defer to the content and layout.
    ///
    /// **简体中文** 本次请求的自动关闭时长。使用 `.automatic` 时依次采用内容和布局的设置。
    ///
    /// **繁體中文** 本次請求的自動關閉時長。使用 `.automatic` 時依序採用內容與佈局的設定。
    public var duration: CastDuration = .automatic

    /// Appearance overrides that take precedence over host and application styles.
    ///
    /// **简体中文** 优先于宿主和应用设置的内置卡片样式。
    ///
    /// **繁體中文** 優先於宿主與應用程式設定的內建卡片樣式。
    public var nativeStyle = CastNativeStyle()

    /// Layout and timing overrides for this presentation.
    ///
    /// **简体中文** 仅对本次展示生效的布局和计时设置。
    ///
    /// **繁體中文** 僅對本次呈現生效的佈局與計時設定。
    public var layout = CastLayout()

    /// A handler that receives the handle when the user taps a capsule, alert, or toast card.
    ///
    /// **简体中文** 用户轻点胶囊、弹窗或通知横幅时接收对应句柄的回调。
    ///
    /// **繁體中文** 使用者點一下膠囊、對話框或通知橫幅時接收對應控制代碼的回呼。
    public var onTap: (@MainActor (CastHandle) -> Void)?

    /// A handler for taps on the backdrop of the frontmost alert.
    ///
    /// Native sheets use system dismissal behavior.
    ///
    /// **简体中文** 轻点最上层弹窗遮罩时的回调。原生面板遵循系统的关闭行为。
    ///
    /// **繁體中文** 點一下最上層對話框背景遮罩時的回呼。原生面板遵循系統的關閉行為。
    public var onBackgroundTap: (@MainActor (CastHandle) -> Void)?

    /// A callback that runs when the presenter removes the instance, without waiting for its exit animation.
    ///
    /// **简体中文** 展示器移除实例时执行的回调，无需等待退场动画结束。
    ///
    /// **繁體中文** 呈現器移除實例時執行的回呼，無須等待退場動畫結束。
    public var onDismiss: (@MainActor () -> Void)?

    /// Creates options with automatic timing, interactive dismissal, and no capsule queueing.
    ///
    /// **简体中文** 创建默认选项，自动确定时长、允许交互关闭，胶囊默认不排队。
    ///
    /// **繁體中文** 建立預設選項，自動決定時長、允許互動關閉，膠囊預設不排隊。
    public init() {}
}
