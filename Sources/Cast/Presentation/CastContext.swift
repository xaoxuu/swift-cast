import SwiftUI

/// The presentation state and built-in views available to a card builder.
///
/// **简体中文** 卡片生成器可用的展示状态和内置视图。
///
/// **繁體中文** 卡片產生器可用的呈現狀態與內建檢視。
@MainActor
public struct CastContext {
    let entry: CastEntry
    let style: CastValues<CastNativeStyle>

    /// The handle for updating or dismissing this instance.
    ///
    /// **简体中文** 用于更新或关闭当前实例的句柄。
    ///
    /// **繁體中文** 用於更新或關閉目前實例的控制代碼。
    public var handle: CastHandle { entry.handle }

    /// The business ID supplied by the caller, if any.
    ///
    /// **简体中文** 调用方提供的业务 ID，未指定时为 `nil`。
    ///
    /// **繁體中文** 呼叫端提供的業務 ID，未指定時為 `nil`。
    public var id: String? { entry.businessID }

    /// The component being rendered.
    ///
    /// **简体中文** 正在渲染的组件类型。
    ///
    /// **繁體中文** 正在算繪的元件種類。
    public var kind: CastKind { entry.presentation.kind }

    /// The decoded remote icon, or `nil` if no image has loaded.
    ///
    /// **简体中文** 已解码的远程图标，尚未加载成功时为 `nil`。
    ///
    /// **繁體中文** 已解碼的遠端圖示，尚未載入成功時為 `nil`。
    public var image: Image? { entry.image }

    /// The remaining countdown fraction, falling back to the content's progress when no countdown value is set.
    ///
    /// **简体中文** 倒计时剩余比例。没有倒计时数值时使用内容的进度。
    ///
    /// **繁體中文** 倒數計時剩餘比例。沒有倒數計時數值時使用內容的進度。
    public var progress: Double? { entry.countdownProgress ?? entry.content?.progress }

    /// Dismisses the presentation that owns this card.
    ///
    /// **简体中文** 关闭当前卡片所属的浮层。
    ///
    /// **繁體中文** 關閉目前卡片所屬的浮層。
    public func dismiss() { handle.dismiss() }

    /// Runs an enabled action in this card's host while the card is visible.
    ///
    /// **简体中文** 在卡片可见时，通过所属宿主执行已启用的操作。
    ///
    /// **繁體中文** 在卡片可見時，透過所屬宿主執行已啟用的操作。
    ///
    /// - Parameter action: The action to invoke with this card's handle.
    ///   **简** 接收当前卡片句柄的操作。
    ///   **繁** 接收目前卡片控制代碼的操作。
    public func perform(_ action: CastAction) {
        guard action.isEnabled else { return }
        entry.perform(action.handler)
    }

    /// Builds the standard information area for a custom card.
    ///
    /// **简体中文** 为自定义卡片构建标准信息区。
    ///
    /// **繁體中文** 為自訂卡片建構標準資訊區。
    ///
    /// - Parameter content: The text, icon, and status to display.
    ///   **简** 要显示的文字、图标和状态。
    ///   **繁** 要顯示的文字、圖示與狀態。
    /// - Returns: The styled content area without accessories or buttons.
    ///   **简** 应用当前样式的内容区，不含附加视图和按钮。
    ///   **繁** 套用目前樣式的內容區，不含附加檢視與按鈕。
    public func nativeContent(_ content: CastContent) -> some View {
        CastNativeContent(entry: entry, content: content, style: style)
    }

    /// Builds the standard action area for a custom card.
    ///
    /// **简体中文** 为自定义卡片构建标准操作区。
    ///
    /// **繁體中文** 為自訂卡片建構標準操作區。
    ///
    /// - Parameter actions: The actions to present as buttons.
    ///   **简** 要以按钮显示的操作。
    ///   **繁** 要以按鈕顯示的操作。
    /// - Returns: A button group using the card's layout and styles.
    ///   **简** 沿用卡片布局和样式的按钮组。
    ///   **繁** 沿用卡片佈局與樣式的按鈕群組。
    public func nativeActions(_ actions: [CastAction]) -> some View {
        CastActions(entry: entry, actions: actions, style: style)
    }

    /// The accessory view supplied with the request, or an empty view if omitted.
    ///
    /// **简体中文** 请求提供的附加视图，省略时为空视图。
    ///
    /// **繁體中文** 請求提供的附加檢視，省略時為空白檢視。
    @ViewBuilder public var accessory: some View {
        if let build = entry.presentation.model.accessory { build(self) }
    }
}
