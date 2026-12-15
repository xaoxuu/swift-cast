import Foundation

/// A reference to one presentation that expires when the instance is removed, even if its business ID is reused.
///
/// **简体中文** 指向单个浮层实例的句柄。实例移除后句柄失效，即使后来复用同一业务 ID 也不会恢复。
///
/// **繁體中文** 指向單一浮層實例的控制代碼。實例移除後控制代碼失效，即使之後沿用相同業務 ID 也不會恢復。
@MainActor
public final class CastHandle {
    /// The unique identifier of this instance, independent of its business ID.
    ///
    /// **简体中文** 独立于业务 ID 的实例唯一标识符。
    ///
    /// **繁體中文** 獨立於業務 ID 的實例唯一識別碼。
    public let token: UUID
    weak var owner: CastPresenter?

    init(_ owner: CastPresenter, token: UUID = UUID()) {
        self.owner = owner
        self.token = token
    }

    /// Replaces the model, resolves the card again, and cancels the progress countdown on success.
    ///
    /// **简体中文** 替换模型并重新匹配卡片，成功后取消进度倒计时。
    ///
    /// **繁體中文** 取代模型並重新比對卡片，成功後取消進度倒數計時。
    ///
    /// - Parameters:
    ///   - model: The new source model for this instance.
    ///     **简** 当前实例的新源模型。
    ///     **繁** 目前實例的新來源模型。
    ///   - restartTimeout: Whether to restart the timeout even when the effective duration is unchanged. A duration change always reschedules it.
    ///     **简** 实际时长不变时是否也重新计时。时长变化时会自动重新安排关闭时间。
    ///     **繁** 實際時長不變時是否也重新計時。時長改變時會自動重新安排關閉時間。
    /// - Returns: Success, or a `CastError` if the handle expired or the new model couldn't be rendered.
    ///   **简** 更新成功，或在句柄过期或新模型无法渲染时返回 `CastError`。
    ///   **繁** 更新成功，或在控制代碼失效或新模型無法呈現時回傳 `CastError`。
    @discardableResult
    public func update<Model>(_ model: Model, restartTimeout: Bool = false) -> Result<Void, CastError> {
        owner?.update(token, model, restartTimeout: restartTimeout) ?? .failure(.expiredHandle)
    }

    /// Replaces the entire model with `CastContent` and clears the progress countdown on success.
    ///
    /// **简体中文** 用 `CastContent` 替换整个模型，成功后清除进度倒计时。
    ///
    /// **繁體中文** 以 `CastContent` 取代整個模型，成功後清除進度倒數計時。
    ///
    /// - Parameters:
    ///   - content: The content to display, including its actions and duration.
    ///     **简** 要展示的内容，包括操作和持续时间。
    ///     **繁** 要顯示的內容，包含操作與持續時間。
    ///   - restartTimeout: Whether to restart the timeout even when the effective duration is unchanged. A duration change always reschedules it.
    ///     **简** 实际时长不变时是否也重新计时。时长变化时会自动重新安排关闭时间。
    ///     **繁** 實際時長不變時是否也重新計時。時長改變時會自動重新安排關閉時間。
    /// - Returns: Success, or a `CastError` if the handle expired or the new model couldn't be rendered.
    ///   **简** 更新成功，或在句柄过期或新模型无法渲染时返回 `CastError`。
    ///   **繁** 更新成功，或在控制代碼失效或新模型無法呈現時回傳 `CastError`。
    @discardableResult
    public func update(_ content: CastContent, restartTimeout: Bool = false) -> Result<Void, CastError> {
        owner?.update(token, content, restartTimeout: restartTimeout) ?? .failure(.expiredHandle)
    }

    /// Replaces the model with a text-only message and clears the progress countdown on success.
    ///
    /// **简体中文** 将模型替换为纯文本消息，成功后清除进度倒计时。
    ///
    /// **繁體中文** 將模型換成純文字訊息，成功後清除進度倒數計時。
    ///
    /// - Parameters:
    ///   - text: The message for a new `CastContent` value. Previous fields and actions are discarded.
    ///     **简** 新 `CastContent` 的正文，原有字段和操作会被清除。
    ///     **繁** 新 `CastContent` 的內文，原有欄位與操作會被清除。
    ///   - restartTimeout: Whether to restart the timeout even when the effective duration is unchanged. A duration change always reschedules it.
    ///     **简** 实际时长不变时是否也重新计时。时长变化时会自动重新安排关闭时间。
    ///     **繁** 實際時長不變時是否也重新計時。時長改變時會自動重新安排關閉時間。
    /// - Returns: Success, or a `CastError` if the handle expired or the new model couldn't be rendered.
    ///   **简** 更新成功，或在句柄过期或新模型无法渲染时返回 `CastError`。
    ///   **繁** 更新成功，或在控制代碼失效或新模型無法呈現時回傳 `CastError`。
    @discardableResult
    public func update(_ text: String, restartTimeout: Bool = false) -> Result<Void, CastError> {
        update(CastContent(text), restartTimeout: restartTimeout)
    }

    /// Reads the current source model before any conversion to `CastContent`.
    ///
    /// **简体中文** 读取转换为 `CastContent` 之前的当前源模型。
    ///
    /// **繁體中文** 讀取轉換為 `CastContent` 之前的目前來源模型。
    ///
    /// - Parameter type: The expected model type.
    ///   **简** 预期的模型类型。
    ///   **繁** 預期的模型型別。
    /// - Returns: The model as `Model`, or `nil` if the handle expired or the cast failed.
    ///   **简** 指定类型的模型。句柄过期或类型转换失败时返回 `nil`。
    ///   **繁** 指定型別的模型。控制代碼失效或型別轉換失敗時回傳 `nil`。
    public func model<Model>(as type: Model.Type) -> Model? {
        owner?.entries.first { $0.id == token }?.presentation.model.source.value as? Model
    }

    /// Edits the source model while preserving the progress countdown.
    ///
    /// **简体中文** 修改源模型并保留进度倒计时。
    ///
    /// **繁體中文** 修改來源模型並保留進度倒數計時。
    ///
    /// - Parameters:
    ///   - type: The expected source model type.
    ///     **简** 预期的源模型类型。
    ///     **繁** 預期的來源模型型別。
    ///   - edit: A closure that modifies the model if its type matches.
    ///     **简** 类型匹配时修改模型的闭包。
    ///     **繁** 型別相符時修改模型的閉包。
    /// - Returns: Success, or a `CastError` if the handle expired, the type mismatched, or rendering failed.
    ///   **简** 修改成功，或在句柄过期、类型不匹配或渲染失败时返回 `CastError`。
    ///   **繁** 修改成功，或在控制代碼失效、型別不符或呈現失敗時回傳 `CastError`。
    @discardableResult
    public func modify<Model>(_ type: Model.Type, _ edit: (inout Model) -> Void) -> Result<Void, CastError> {
        guard let owner, let entry = owner.entries.first(where: { $0.id == token }) else { return .failure(.expiredHandle) }
        guard var value = entry.presentation.model.source.value as? Model else { return .failure(.modelTypeMismatch) }
        edit(&value)
        return owner.update(token, value, replacing: false)
    }

    /// Edits an instance whose source model is `CastContent` without resetting its progress countdown.
    ///
    /// **简体中文** 修改源模型为 `CastContent` 的实例，保留进度倒计时。
    ///
    /// **繁體中文** 修改來源模型為 `CastContent` 的實例，保留進度倒數計時。
    ///
    /// - Parameter edit: A closure that edits the original content. It cannot edit the result of a conversion.
    ///   **简** 修改原始内容的闭包，无法直接修改转换规则生成的内容。
    ///   **繁** 修改原始內容的閉包，無法直接修改轉換規則產生的內容。
    /// - Returns: Success, or a `CastError` if the handle expired, the type mismatched, or rendering failed.
    ///   **简** 修改成功，或在句柄过期、类型不匹配或渲染失败时返回 `CastError`。
    ///   **繁** 修改成功，或在控制代碼失效、型別不符或呈現失敗時回傳 `CastError`。
    @discardableResult
    public func modify(_ edit: (inout CastContent) -> Void) -> Result<Void, CastError> {
        modify(CastContent.self, edit)
    }

    /// Controls interactive dismissal for a toast or native sheet.
    ///
    /// **简体中文** 控制通知横幅或原生面板能否通过交互关闭。
    ///
    /// **繁體中文** 控制通知橫幅或原生面板能否透過互動關閉。
    ///
    /// - Parameter value: Whether to allow dismissal gestures. Timeouts and `dismiss()` remain active.
    ///   **简** 是否允许手势关闭。自动关闭和 `dismiss()` 仍然有效。
    ///   **繁** 是否允許手勢關閉。自動關閉與 `dismiss()` 仍然有效。
    public func setRemovable(_ value: Bool) {
        owner?.entries.first { $0.id == token }?.presentation.options.isRemovable = value
    }

    /// Whether the presenter considers this instance visible.
    ///
    /// Queued capsules and removed instances return `false`.
    ///
    /// **简体中文** 展示器是否将此实例标记为可见。排队中的胶囊和已移除的实例返回 `false`。
    ///
    /// **繁體中文** 呈現器是否將此實例標記為可見。排隊中的膠囊與已移除的實例回傳 `false`。
    public var isVisible: Bool { owner?.entries.first { $0.id == token }?.visible == true }

    /// Dismisses this instance and any descendant sheets, leaving later instances with the same ID untouched.
    ///
    /// **简体中文** 关闭当前实例及其子面板，不影响之后用相同 ID 创建的实例。
    ///
    /// **繁體中文** 關閉目前實例與其子面板，不影響之後以相同 ID 建立的實例。
    public func dismiss() { owner?.remove(token) }

    /// Starts or replaces a progress countdown for a visible instance.
    ///
    /// **简体中文** 为可见实例启动或替换进度倒计时。
    ///
    /// **繁體中文** 為可見實例啟動或取代進度倒數計時。
    ///
    /// - Parameters:
    ///   - seconds: The duration in seconds. A nonpositive or nonfinite value clears the countdown.
    ///     **简** 倒计时秒数。非正数或非有限值会清除倒计时。
    ///     **繁** 倒數秒數。非正數或非有限值會清除倒數計時。
    ///   - completion: A callback that runs only if the countdown reaches zero. By default the presentation stays open at zero.
    ///     **简** 仅在倒计时归零时执行的回调。默认不会因归零而关闭浮层。
    ///     **繁** 僅在倒數歸零時執行的回呼。預設不會因歸零而關閉浮層。
    public func countdown(seconds: TimeInterval, completion: @escaping @MainActor () -> Void = {}) {
        owner?.startCountdown(token, seconds: seconds, onTick: nil, completion: completion)
    }

    /// Starts or replaces a visible instance's countdown and reports the remaining time.
    ///
    /// **简体中文** 为可见实例启动或替换倒计时，并报告剩余时间。
    ///
    /// **繁體中文** 為可見實例啟動或取代倒數計時，並回報剩餘時間。
    ///
    /// - Parameters:
    ///   - seconds: The duration in seconds. A nonpositive or nonfinite value clears the countdown.
    ///     **简** 倒计时秒数。非正数或非有限值会清除倒计时。
    ///     **繁** 倒數秒數。非正數或非有限值會清除倒數計時。
    ///   - onTick: A callback that receives the remaining seconds on each tick, including zero.
    ///     **简** 每次计时更新时接收剩余秒数的回调，包括零。
    ///     **繁** 每次計時更新時接收剩餘秒數的回呼，包含零。
    ///   - completion: A callback that runs only if the countdown reaches zero. By default the presentation stays open at zero.
    ///     **简** 仅在倒计时归零时执行的回调。默认不会因归零而关闭浮层。
    ///     **繁** 僅在倒數歸零時執行的回呼。預設不會因歸零而關閉浮層。
    public func countdown(seconds: TimeInterval, onTick: @escaping @MainActor (TimeInterval) -> Void,
                          completion: @escaping @MainActor () -> Void = {}) {
        owner?.startCountdown(token, seconds: seconds, onTick: onTick, completion: completion)
    }
}
