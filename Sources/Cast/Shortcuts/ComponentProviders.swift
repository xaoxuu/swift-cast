import Foundation

@MainActor
private func submit<Model>(_ request: CastPresentation<Model>, id: String?) -> CastResult {
    guard let presenter = AppContext.current else { return .failure(.unavailableHost) }
    return presenter.show(request, id: id)
}

/// Presents a toast on the current host using a registered builder or conversion.
///
/// **简体中文** 通过已注册的生成器或转换规则，在当前宿主展示通知横幅。
///
/// **繁體中文** 透過已註冊的產生器或轉換規則，在目前宿主呈現通知橫幅。
///
/// - Parameters:
///   - model: The original model for the card builder or conversion.
///     **简** 传给卡片生成器或转换规则的原始模型。
///     **繁** 傳給卡片產生器或轉換規則的原始模型。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Toast<Model>(_ model: Model, id: String? = nil) -> CastResult {
    submit(.toast(model), id: id)
}

/// Presents a toast on the current host using `CastContent`.
///
/// **简体中文** 使用 `CastContent` 在当前宿主展示通知横幅。
///
/// **繁體中文** 使用 `CastContent` 在目前宿主呈現通知橫幅。
///
/// - Parameters:
///   - model: The content to display, including its actions and duration.
///     **简** 要展示的内容，包括操作和持续时间。
///     **繁** 要顯示的內容，包含操作與持續時間。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Toast(_ model: CastContent, id: String? = nil) -> CastResult {
    submit(.toast(model), id: id)
}

/// Presents a toast on the current host with a text message.
///
/// **简体中文** 在当前宿主展示文本通知横幅。
///
/// **繁體中文** 在目前宿主呈現文字通知橫幅。
///
/// - Parameters:
///   - model: The text to use as `CastContent.message`.
///     **简** 用作 `CastContent.message` 的文本。
///     **繁** 用作 `CastContent.message` 的文字。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Toast(_ model: String, id: String? = nil) -> CastResult {
    Toast(CastContent(model), id: id)
}

/// Presents an alert on the current host using a registered builder or conversion.
///
/// **简体中文** 通过已注册的生成器或转换规则，在当前宿主展示弹窗。
///
/// **繁體中文** 透過已註冊的產生器或轉換規則，在目前宿主呈現彈窗。
///
/// - Parameters:
///   - model: The original model for the card builder or conversion.
///     **简** 传给卡片生成器或转换规则的原始模型。
///     **繁** 傳給卡片產生器或轉換規則的原始模型。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Alert<Model>(_ model: Model, id: String? = nil) -> CastResult {
    submit(.alert(model), id: id)
}

/// Presents an alert on the current host using `CastContent`.
///
/// **简体中文** 使用 `CastContent` 在当前宿主展示弹窗。
///
/// **繁體中文** 使用 `CastContent` 在目前宿主呈現彈窗。
///
/// - Parameters:
///   - model: The content to display, including its actions and duration.
///     **简** 要展示的内容，包括操作和持续时间。
///     **繁** 要顯示的內容，包含操作與持續時間。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Alert(_ model: CastContent, id: String? = nil) -> CastResult {
    submit(.alert(model), id: id)
}

/// Presents an alert on the current host with a text message.
///
/// **简体中文** 在当前宿主展示文本弹窗。
///
/// **繁體中文** 在目前宿主呈現文字彈窗。
///
/// - Parameters:
///   - model: The text to use as `CastContent.message`.
///     **简** 用作 `CastContent.message` 的文本。
///     **繁** 用作 `CastContent.message` 的文字。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Alert(_ model: String, id: String? = nil) -> CastResult {
    Alert(CastContent(model), id: id)
}

/// Presents a native sheet on the current host using a registered builder or conversion.
///
/// **简体中文** 通过已注册的生成器或转换规则，在当前宿主展示原生操作面板。
///
/// **繁體中文** 透過已註冊的產生器或轉換規則，在目前宿主呈現原生操作面板。
///
/// - Parameters:
///   - model: The original model for the card builder or conversion.
///     **简** 传给卡片生成器或转换规则的原始模型。
///     **繁** 傳給卡片產生器或轉換規則的原始模型。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Sheet<Model>(_ model: Model, id: String? = nil) -> CastResult {
    submit(.sheet(model), id: id)
}

/// Presents a native sheet on the current host using `CastContent`.
///
/// **简体中文** 使用 `CastContent` 在当前宿主展示原生操作面板。
///
/// **繁體中文** 使用 `CastContent` 在目前宿主呈現原生操作面板。
///
/// - Parameters:
///   - model: The content to display, including its actions and duration.
///     **简** 要展示的内容，包括操作和持续时间。
///     **繁** 要顯示的內容，包含操作與持續時間。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Sheet(_ model: CastContent, id: String? = nil) -> CastResult {
    submit(.sheet(model), id: id)
}

/// Presents a native sheet on the current host with a text message.
///
/// **简体中文** 在当前宿主展示文本原生操作面板。
///
/// **繁體中文** 在目前宿主呈現文字原生操作面板。
///
/// - Parameters:
///   - model: The text to use as `CastContent.message`.
///     **简** 用作 `CastContent.message` 的文本。
///     **繁** 用作 `CastContent.message` 的文字。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Sheet(_ model: String, id: String? = nil) -> CastResult {
    Sheet(CastContent(model), id: id)
}

/// Submits a capsule to the current host using a registered builder or conversion.
///
/// **简体中文** 通过已注册的生成器或转换规则，向当前宿主提交状态胶囊。
///
/// **繁體中文** 透過已註冊的產生器或轉換規則，向目前宿主提交狀態膠囊。
///
/// - Parameters:
///   - model: The original model for the card builder or conversion.
///     **简** 传给卡片生成器或转换规则的原始模型。
///     **繁** 傳給卡片產生器或轉換規則的原始模型。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
///   - position: The capsule's location. Defaults to the top.
///     **简** 胶囊的位置，默认为顶部。
///     **繁** 膠囊的位置，預設為頂端。
///   - queued: Whether a new capsule waits its turn. By default it replaces the visible capsule at that position.
///     **简** 新胶囊是否排队等候。默认替换该位置可见的胶囊。
///     **繁** 新膠囊是否排隊等候。預設會取代該位置可見的膠囊。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Capsule<Model>(_ model: Model, id: String? = nil, position: CastPosition = .top, queued: Bool = false) -> CastResult {
    submit(.capsule(model, position: position, queued: queued), id: id)
}

/// Submits a capsule to the current host using `CastContent`.
///
/// **简体中文** 使用 `CastContent` 向当前宿主提交状态胶囊。
///
/// **繁體中文** 使用 `CastContent` 向目前宿主提交狀態膠囊。
///
/// - Parameters:
///   - model: The content to display, including its actions and duration.
///     **简** 要展示的内容，包括操作和持续时间。
///     **繁** 要顯示的內容，包含操作與持續時間。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
///   - position: The capsule's location. Defaults to the top.
///     **简** 胶囊的位置，默认为顶部。
///     **繁** 膠囊的位置，預設為頂端。
///   - queued: Whether a new capsule waits its turn. By default it replaces the visible capsule at that position.
///     **简** 新胶囊是否排队等候。默认替换该位置可见的胶囊。
///     **繁** 新膠囊是否排隊等候。預設會取代該位置可見的膠囊。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Capsule(_ model: CastContent, id: String? = nil, position: CastPosition = .top, queued: Bool = false) -> CastResult {
    submit(.capsule(model, position: position, queued: queued), id: id)
}

/// Submits a capsule to the current host with a text message.
///
/// **简体中文** 向当前宿主提交文本状态胶囊。
///
/// **繁體中文** 向目前宿主提交文字狀態膠囊。
///
/// - Parameters:
///   - model: The text to use as `CastContent.message`.
///     **简** 用作 `CastContent.message` 的文本。
///     **繁** 用作 `CastContent.message` 的文字。
///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
///   - position: The capsule's location. Defaults to the top.
///     **简** 胶囊的位置，默认为顶部。
///     **繁** 膠囊的位置，預設為頂端。
///   - queued: Whether a new capsule waits its turn. By default it replaces the visible capsule at that position.
///     **简** 新胶囊是否排队等候。默认替换该位置可见的胶囊。
///     **繁** 新膠囊是否排隊等候。預設會取代該位置可見的膠囊。
/// - Returns: A handle on success, or a `CastError` explaining why the request failed.
///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
@MainActor @discardableResult
public func Capsule(_ model: String, id: String? = nil, position: CastPosition = .top, queued: Bool = false) -> CastResult {
    Capsule(CastContent(model), id: id, position: position, queued: queued)
}
