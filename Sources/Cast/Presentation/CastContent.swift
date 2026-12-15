import SwiftUI

/// The policy for dismissing a presentation automatically.
///
/// **简体中文** 浮层的自动关闭策略。
///
/// **繁體中文** 浮層的自動關閉策略。
public enum CastDuration: Equatable, Sendable {
    /// The inherited timeout, defaulting to 10 seconds for toasts, 3 for capsules, and no timeout for alerts or sheets.
    ///
    /// **简体中文** 继承自动关闭设置。默认横幅显示 10 秒，胶囊显示 3 秒，弹窗和面板不自动关闭。
    ///
    /// **繁體中文** 繼承自動關閉設定。預設橫幅顯示 10 秒，膠囊顯示 3 秒，對話框與面板不會自動關閉。
    case automatic

    /// A timeout in seconds that starts when the presentation becomes visible.
    ///
    /// **简体中文** 从浮层可见时开始计算的自动关闭时长，单位为秒。
    ///
    /// **繁體中文** 從浮層可見時開始計算的自動關閉時長，單位為秒。
    case seconds(TimeInterval)

    /// A presentation with no automatic timeout.
    ///
    /// **简体中文** 不设置自动关闭时间。
    ///
    /// **繁體中文** 不設定自動關閉時間。
    case persistent
}

/// The text, imagery, status, and actions shared by Cast's built-in cards.
///
/// **简体中文** Cast 内置卡片共用的文本、图像、状态和操作。
///
/// **繁體中文** Cast 內建卡片共用的文字、影像、狀態與操作。
public struct CastContent {
    /// The state an operation communicates to the user.
    ///
    /// **简体中文** 向用户传达的操作状态。
    ///
    /// **繁體中文** 向使用者傳達的操作狀態。
    public enum Status: Equatable, Sendable {
        /// An operation in progress.
        ///
        /// **简体中文** 操作正在进行。
        ///
        /// **繁體中文** 操作正在進行。
        case loading

        /// An operation that completed successfully.
        ///
        /// **简体中文** 操作已成功完成。
        ///
        /// **繁體中文** 操作已成功完成。
        case success

        /// A condition that needs the user's attention.
        ///
        /// **简体中文** 需要用户注意的情况。
        ///
        /// **繁體中文** 需要使用者留意的情況。
        case warning

        /// A problem that prevented the operation from succeeding.
        ///
        /// **简体中文** 导致操作失败的问题。
        ///
        /// **繁體中文** 導致操作失敗的問題。
        case error
    }

    /// The operation's current state, or `nil` for a neutral message.
    ///
    /// **简体中文** 操作的当前状态。普通消息使用 `nil`。
    ///
    /// **繁體中文** 操作的目前狀態。一般訊息使用 `nil`。
    public var status: Status?

    /// The primary heading, which a built-in capsule combines with the message.
    ///
    /// **简体中文** 主标题。内置胶囊将它与正文合并显示。
    ///
    /// **繁體中文** 主標題。內建膠囊會將它與內文合併顯示。
    public var title: String?

    /// The body text of the presentation.
    ///
    /// **简体中文** 浮层的正文。
    ///
    /// **繁體中文** 浮層的內文。
    public var message: String?

    /// An optional secondary heading for an alert, sheet, or toast.
    ///
    /// **简体中文** 弹窗、面板或通知横幅的可选副标题。
    ///
    /// **繁體中文** 對話框、面板或通知橫幅的選用副標題。
    public var subtitle: String?

    /// The system symbol name to use when no image or loading indicator takes precedence.
    ///
    /// **简体中文** 没有优先显示的图像或加载指示器时使用的系统符号名称。
    ///
    /// **繁體中文** 沒有優先顯示的影像或載入指示器時使用的系統符號名稱。
    public var symbol: String?

    /// A local image to display until a remote icon loads successfully.
    ///
    /// **简体中文** 远程图标加载成功前显示的本地图像。
    ///
    /// **繁體中文** 遠端圖示載入成功前顯示的本機影像。
    public var icon: Image?

    /// The URL the presenter loads for the icon.
    ///
    /// A successfully decoded image takes precedence over `icon`.
    ///
    /// **简体中文** 展示器加载图标的 URL。解码成功的图像优先于 `icon`。
    ///
    /// **繁體中文** 呈現器載入圖示的 URL。解碼成功的影像優先於 `icon`。
    public var iconURL: URL?

    /// Whether `status` is `.loading`.
    ///
    /// Setting this to `false` clears only the loading state.
    ///
    /// **简体中文** `status` 是否为 `.loading`。设为 `false` 只会清除加载状态。
    ///
    /// **繁體中文** `status` 是否為 `.loading`。設為 `false` 只會清除載入狀態。
    public var isLoading: Bool {
        get { status == .loading }
        set {
            if newValue { status = .loading }
            else if status == .loading { status = nil }
        }
    }

    /// The fraction shown in the progress ring, clamped to `0...1` by built-in cards unless a countdown takes precedence.
    ///
    /// **简体中文** 进度环显示的比例。内置卡片将其限制在 `0...1`，倒计时进度优先。
    ///
    /// **繁體中文** 進度環顯示的比例。內建卡片會將其限制在 `0...1`，倒數計時進度優先。
    public var progress: Double?

    /// The content's timeout when the request uses `.automatic` timing.
    ///
    /// **简体中文** 请求使用 `.automatic` 时采用的内容时长。
    ///
    /// **繁體中文** 請求使用 `.automatic` 時採用的內容時長。
    public var duration: CastDuration = .automatic

    /// The actions the card offers as buttons.
    ///
    /// **简体中文** 卡片以按钮形式提供的操作。
    ///
    /// **繁體中文** 卡片以按鈕形式提供的操作。
    public var actions: [CastAction] = []

    /// Creates content with an optional message and title.
    ///
    /// **简体中文** 创建可包含正文和标题的内容。
    ///
    /// **繁體中文** 建立可包含內文與標題的內容。
    ///
    /// - Parameters:
    ///   - message: The message body.
    ///     **简** 消息正文。
    ///     **繁** 訊息內文。
    ///   - title: The heading above the message.
    ///     **简** 正文上方的标题。
    ///     **繁** 內文上方的標題。
    public init(_ message: String? = nil, title: String? = nil) {
        self.message = message
        self.title = title
    }

    /// Creates a loading message with no automatic timeout.
    ///
    /// **简体中文** 创建默认不会自动关闭的加载提示。
    ///
    /// **繁體中文** 建立預設不會自動關閉的載入提示。
    ///
    /// - Parameter text: The message to display.
    ///   **简** 要显示的消息。
    ///   **繁** 要顯示的訊息。
    /// - Returns: Content with `.loading` status and `.persistent` duration.
    ///   **简** 状态为 `.loading`、时长为 `.persistent` 的内容。
    ///   **繁** 狀態為 `.loading`、時長為 `.persistent` 的內容。
    public static func loading(_ text: String) -> Self {
        var content = Self(text)
        content.status = .loading
        content.duration = .persistent
        return content
    }

    /// Creates a warning message with a triangular warning symbol.
    ///
    /// **简体中文** 创建带三角警告图标的警告提示。
    ///
    /// **繁體中文** 建立帶有三角警告圖示的警告提示。
    ///
    /// - Parameter text: The message to display.
    ///   **简** 要显示的消息。
    ///   **繁** 要顯示的訊息。
    /// - Returns: Content with `.warning` status and automatic timing.
    ///   **简** 状态为 `.warning`、时长自动确定的内容。
    ///   **繁** 狀態為 `.warning`、時長自動決定的內容。
    public static func warning(_ text: String) -> Self {
        var content = Self(text)
        content.status = .warning
        content.symbol = "exclamationmark.triangle.fill"
        return content
    }

    /// Creates an error message with a circled X.
    ///
    /// **简体中文** 创建带圆形叉号的错误提示。
    ///
    /// **繁體中文** 建立帶有圓形叉號的錯誤提示。
    ///
    /// - Parameter text: The message to display.
    ///   **简** 要显示的消息。
    ///   **繁** 要顯示的訊息。
    /// - Returns: Content with `.error` status and automatic timing.
    ///   **简** 状态为 `.error`、时长自动确定的内容。
    ///   **繁** 狀態為 `.error`、時長自動決定的內容。
    public static func error(_ text: String) -> Self {
        var content = Self(text)
        content.status = .error
        content.symbol = "xmark.circle.fill"
        return content
    }

    /// Describes a failed operation with an error message.
    ///
    /// **简体中文** 用错误提示说明操作失败。
    ///
    /// **繁體中文** 用錯誤提示說明操作失敗。
    ///
    /// - Parameter text: The message to display.
    ///   **简** 要显示的消息。
    ///   **繁** 要顯示的訊息。
    /// - Returns: The same content as `error(_:)`.
    ///   **简** 与 `error(_:)` 相同的内容。
    ///   **繁** 與 `error(_:)` 相同的內容。
    public static func failure(_ text: String) -> Self { error(text) }

    /// Creates a success message with a circled checkmark.
    ///
    /// **简体中文** 创建带圆形对勾的成功提示。
    ///
    /// **繁體中文** 建立帶有圓形勾號的成功提示。
    ///
    /// - Parameter text: The message to display.
    ///   **简** 要显示的消息。
    ///   **繁** 要顯示的訊息。
    /// - Returns: Content with `.success` status and a two-second duration.
    ///   **简** 状态为 `.success`、时长为两秒的内容。
    ///   **繁** 狀態為 `.success`、時長為兩秒的內容。
    public static func success(_ text: String) -> Self {
        var content = Self(text)
        content.status = .success
        content.symbol = "checkmark.circle.fill"
        content.duration = .seconds(2)
        return content
    }
}
