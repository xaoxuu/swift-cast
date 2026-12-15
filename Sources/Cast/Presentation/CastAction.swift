import SwiftUI

/// A button action that can update or dismiss its presentation.
///
/// **简体中文** 可以更新或关闭所属浮层的按钮操作。
///
/// **繁體中文** 可以更新或關閉所屬浮層的按鈕操作。
public struct CastAction: Identifiable {
    /// The UUID created with this action, used for button identity when `identifier` is absent.
    ///
    /// **简体中文** 创建操作时生成的 UUID。未提供 `identifier` 时用于识别按钮。
    ///
    /// **繁體中文** 建立操作時產生的 UUID。未提供 `identifier` 時用來識別按鈕。
    public let id = UUID()

    /// A caller-supplied ID for matching buttons across updates and selecting per-button styles.
    ///
    /// **简体中文** 调用方提供的标识符，用于在更新前后识别同一按钮并选择专属样式。
    ///
    /// **繁體中文** 呼叫端提供的識別碼，用於在更新前後識別同一按鈕並選擇專屬樣式。
    public let identifier: String?
    var identity: AnyHashable { identifier.map(AnyHashable.init) ?? AnyHashable(id) }

    /// Whether the user can invoke the action.
    ///
    /// **简体中文** 用户能否执行此操作。
    ///
    /// **繁體中文** 使用者能否執行此操作。
    public var isEnabled: Bool

    /// The text displayed on the action button.
    ///
    /// **简体中文** 操作按钮上显示的文字。
    ///
    /// **繁體中文** 操作按鈕上顯示的文字。
    public var title: String

    /// The button's semantic role, used for styling and automatic alert button ordering.
    ///
    /// **简体中文** 按钮的语义角色，用于选择样式和自动排列弹窗按钮。
    ///
    /// **繁體中文** 按鈕的語意角色，用於選擇樣式與自動排列對話框按鈕。
    public let role: ButtonRole?
    let handler: @MainActor (CastHandle) -> Void

    /// Creates an action that dismisses its presentation by default.
    ///
    /// **简体中文** 创建一个默认会关闭浮层的操作。
    ///
    /// **繁體中文** 建立一個預設會關閉浮層的操作。
    ///
    /// - Parameters:
    ///   - title: The button label.
    ///     **简** 按钮标题。
    ///     **繁** 按鈕標題。
    ///   - role: The button's semantic role, such as `.cancel`.
    ///     **简** 按钮的语义角色，例如 `.cancel`。
    ///     **繁** 按鈕的語意角色，例如 `.cancel`。
    ///   - id: A stable identifier for matching buttons across updates and applying per-button styles.
    ///     **简** 用于在更新前后识别同一按钮并单独设置样式的稳定标识符。
    ///     **繁** 用於在更新前後識別同一按鈕並個別設定樣式的固定識別碼。
    ///   - isEnabled: Whether the action is available. Defaults to `true`.
    ///     **简** 是否允许执行操作，默认为 `true`。
    ///     **繁** 是否允許執行操作，預設為 `true`。
    ///   - perform: The handler that receives the handle. A custom handler decides when to dismiss the presentation.
    ///     **简** 接收浮层句柄的回调。自定义回调自行决定何时关闭浮层。
    ///     **繁** 接收浮層控制代碼的回呼。自訂回呼自行決定何時關閉浮層。
    public init(_ title: String, role: ButtonRole? = nil, id: String? = nil,
                isEnabled: Bool = true,
                perform: @escaping @MainActor (CastHandle) -> Void = { $0.dismiss() }) {
        self.title = title
        self.identifier = id
        self.isEnabled = isEnabled
        self.role = role
        self.handler = perform
    }
}
