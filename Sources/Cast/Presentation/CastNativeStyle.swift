import SwiftUI

/// The arrangement of buttons in the built-in action area.
///
/// **简体中文** 内置操作区中按钮的排列方式。
///
/// **繁體中文** 內建操作區中按鈕的排列方式。
public enum CastActionLayout {
    /// An arrangement based on the component, button count, text size, and available width.
    ///
    /// **简体中文** 根据组件类型、按钮数量、字号和可用宽度自动选择排列方式。
    ///
    /// **繁體中文** 依元件種類、按鈕數量、字級與可用寬度自動選擇排列方式。
    case automatic

    /// A single row of buttons in the supplied order.
    ///
    /// **简体中文** 按传入顺序将按钮排成一行。
    ///
    /// **繁體中文** 依傳入順序將按鈕水平排列。
    case horizontal

    /// A single column of buttons in the supplied order.
    ///
    /// **简体中文** 按传入顺序将按钮从上到下排列。
    ///
    /// **繁體中文** 依傳入順序將按鈕由上而下排列。
    case vertical
}

/// The native presentation mode for a sheet.
///
/// **简体中文** 操作面板的原生展示模式。
///
/// **繁體中文** 操作面板的原生呈現模式。
public enum CastSheetLayout {
    /// A native sheet whose placement the system chooses.
    ///
    /// **简体中文** 由系统决定展示位置的原生面板。
    ///
    /// **繁體中文** 由系統決定呈現位置的原生面板。
    case automatic

    /// A legacy placement that now behaves like `.automatic`, without forcing bottom alignment.
    ///
    /// **简体中文** 旧版底部布局。现在与 `.automatic` 行为相同，不再强制底部对齐。
    ///
    /// **繁體中文** 舊版底部佈局。目前與 `.automatic` 行為相同，不再強制靠下對齊。
    @available(*, deprecated, renamed: "automatic", message: "The platform chooses a native sheet's placement.")
    case bottom

    /// A legacy placement that now behaves like `.automatic`, without forcing centered placement.
    ///
    /// **简体中文** 旧版居中布局。现在与 `.automatic` 行为相同，不再强制居中。
    ///
    /// **繁體中文** 舊版置中佈局。目前與 `.automatic` 行為相同，不再強制置中。
    @available(*, deprecated, renamed: "automatic", message: "The platform chooses a native sheet's placement.")
    case center

    /// A native full-screen cover on supported platforms and a native sheet on macOS.
    ///
    /// **简体中文** 在支持的平台上使用原生全屏展示，在 macOS 上使用原生面板。
    ///
    /// **繁體中文** 在支援的平台上使用原生全螢幕呈現，在 macOS 上使用原生面板。
    case fullScreen
}

/// The appearance of a built-in card and its reusable content and action areas.
///
/// **简体中文** 内置卡片及其可复用内容区和操作区的外观设置。
///
/// **繁體中文** 內建卡片及其可重複使用的內容區與操作區的外觀設定。
public struct CastNativeStyle {
    /// The background material of a card or native sheet.
    ///
    /// **简体中文** 卡片或原生面板的背景材质。
    ///
    /// **繁體中文** 卡片或原生面板的背景材質。
    public enum CardMaterial {
        /// The system glass effect, with a blur fallback for cards on systems without glass.
        ///
        /// **简体中文** 系统玻璃效果，不支持玻璃的系统使用模糊背景绘制卡片。
        ///
        /// **繁體中文** 系統玻璃效果，不支援玻璃的系統使用模糊背景繪製卡片。
        case glass

        /// A translucent background using the system's regular material.
        ///
        /// **简体中文** 使用系统常规材质的半透明背景。
        ///
        /// **繁體中文** 使用系統一般材質的半透明背景。
        case blur

        /// A background filled with the supplied color.
        ///
        /// **简体中文** 使用指定颜色填充的背景。
        ///
        /// **繁體中文** 使用指定顏色填滿的背景。
        case solid(Color)

        /// A background drawn with a custom shape style, such as a gradient.
        ///
        /// **简体中文** 使用渐变等自定义形状样式绘制的背景。
        ///
        /// **繁體中文** 使用漸層等自訂形狀樣式繪製的背景。
        case custom(AnyShapeStyle)
    }

    /// The button style used for an action in a built-in card.
    ///
    /// **简体中文** 内置卡片中操作按钮的样式类型。
    ///
    /// **繁體中文** 內建卡片中操作按鈕的樣式型別。
    public typealias ActionAppearance = CastButtonStyle

    /// The background material, inherited when `nil` and defaulting to glass.
    ///
    /// **简体中文** 背景材质。为 `nil` 时继承外层设置，默认使用玻璃。
    ///
    /// **繁體中文** 背景材質。為 `nil` 時繼承外層設定，預設使用玻璃。
    public var material: CardMaterial?

    /// The solid or custom fill, or `nil` for glass and blur.
    ///
    /// Assigning a fill selects `.custom`, and assigning `nil` clears the material override.
    ///
    /// **简体中文** 纯色或自定义背景填充，玻璃和模糊材质返回 `nil`。设置填充会选用 `.custom`，设为 `nil` 会清除材质覆盖。
    ///
    /// **繁體中文** 純色或自訂背景填色，玻璃與模糊材質回傳 `nil`。設定填色會選用 `.custom`，設為 `nil` 會清除覆寫的材質。
    public var background: AnyShapeStyle? {
        get {
            switch material {
            case .custom(let fill): fill
            case .solid(let color): AnyShapeStyle(color)
            default: nil
            }
        }
        set { material = newValue.map(CardMaterial.custom) }
    }

    /// The accent color for the card's controls and progress ring.
    ///
    /// **简体中文** 卡片控件和进度环的强调色。
    ///
    /// **繁體中文** 卡片控制項與進度環的強調色。
    public var tint: Color?

    /// The font for the title and combined capsule text.
    ///
    /// **简体中文** 标题及胶囊合并文本的字体。
    ///
    /// **繁體中文** 標題及膠囊合併文字的字型。
    public var titleFont: Font?

    /// The shared alignment of an alert's icon and text, centered by default.
    ///
    /// Use `nil` to inherit or `.leading` to follow the reading direction.
    /// Set the app default through `CastPresenter.defaultConfiguration[native: .alert]`.
    ///
    /// **简体中文** 弹窗图标和文本的统一对齐方式，默认居中。设为 `nil` 时继承，`.leading` 跟随阅读方向。
    /// 通过 `CastPresenter.defaultConfiguration[native: .alert]` 设置应用默认值。
    ///
    /// **繁體中文** 對話框圖示與文字的共用對齊方式，預設置中。設為 `nil` 時繼承，`.leading` 會跟隨閱讀方向。
    /// 透過 `CastPresenter.defaultConfiguration[native: .alert]` 設定應用程式的預設值。
    public var contentAlignment: TextAlignment?

    /// The font for the subtitle.
    ///
    /// **简体中文** 副标题的字体。
    ///
    /// **繁體中文** 副標題的字型。
    public var subtitleFont: Font?

    /// The font for the message in alerts, sheets, and toasts.
    ///
    /// **简体中文** 弹窗、面板和横幅正文的字体。
    ///
    /// **繁體中文** 對話框、面板與橫幅內文的字型。
    public var messageFont: Font?

    /// The foreground color for the title and combined capsule text.
    ///
    /// **简体中文** 标题及胶囊合并文本的前景色。
    ///
    /// **繁體中文** 標題及膠囊合併文字的前景色。
    public var titleColor: Color?

    /// The foreground color for the subtitle.
    ///
    /// **简体中文** 副标题的前景色。
    ///
    /// **繁體中文** 副標題的前景色。
    public var subtitleColor: Color?

    /// The foreground color for the message in alerts, sheets, and toasts.
    ///
    /// **简体中文** 弹窗、面板和横幅正文的前景色。
    ///
    /// **繁體中文** 對話框、面板與橫幅內文的前景色。
    public var messageColor: Color?

    /// The requested corner radius of the card or native sheet, in points.
    ///
    /// **简体中文** 卡片或原生面板的期望圆角半径，单位为点。
    ///
    /// **繁體中文** 卡片或原生面板的期望圓角半徑，單位為點。
    public var cornerRadius: CGFloat?

    /// The requested minimum width of the card or sheet content, in points.
    ///
    /// **简体中文** 卡片或面板内容的期望最小宽度，单位为点。
    ///
    /// **繁體中文** 卡片或面板內容的期望最小寬度，單位為點。
    public var minWidth: CGFloat?

    /// The requested maximum width of the card or sheet content, in points.
    ///
    /// **简体中文** 卡片或面板内容的期望最大宽度，单位为点。
    ///
    /// **繁體中文** 卡片或面板內容的期望最大寬度，單位為點。
    public var maxWidth: CGFloat?

    /// The requested minimum height of the card or sheet content, in points.
    ///
    /// **简体中文** 卡片或面板内容的期望最小高度，单位为点。
    ///
    /// **繁體中文** 卡片或面板內容的期望最小高度，單位為點。
    public var minHeight: CGFloat?

    /// The requested maximum height of the card or sheet content, in points.
    ///
    /// **简体中文** 卡片或面板内容的期望最大高度，单位为点。
    ///
    /// **繁體中文** 卡片或面板內容的期望最大高度，單位為點。
    public var maxHeight: CGFloat?

    /// The side length of the icon area in points, defaulting to 20 for capsules and 44 for other cards.
    ///
    /// **简体中文** 图标区域的边长，胶囊默认 20 点，其他卡片默认 44 点。
    ///
    /// **繁體中文** 圖示區域的邊長，膠囊預設為 20 點，其他卡片預設為 44 點。
    public var iconSize: CGFloat?

    /// The maximum number of lines for the combined title and message in a capsule.
    ///
    /// **简体中文** 胶囊标题和正文合并显示时的最大行数。
    ///
    /// **繁體中文** 膠囊標題與內文合併顯示時的最大行數。
    public var lineLimit: Int?

    /// The padding between the card edges and the built-in content, including actions.
    ///
    /// **简体中文** 卡片边缘与内置内容之间的内边距，适用于整个内容区和操作区。
    ///
    /// **繁體中文** 卡片邊緣與內建內容之間的內距，適用於整個內容區與操作區。
    public var contentInsets: EdgeInsets?

    /// Additional padding around the alert's information area or the text in a sheet or toast.
    ///
    /// **简体中文** 弹窗信息区或面板、横幅文本区的额外内边距。
    ///
    /// **繁體中文** 對話框資訊區或面板、橫幅文字區的額外內距。
    public var textInsets: EdgeInsets?

    /// The vertical spacing between card sections and between an alert's icon and text, in points.
    ///
    /// **简体中文** 卡片各区域之间以及弹窗图标与文本之间的垂直间距，单位为点。
    ///
    /// **繁體中文** 卡片各區域之間以及對話框圖示與文字之間的垂直間距，單位為點。
    public var spacing: CGFloat?

    /// The vertical spacing between headings and message text, in points.
    ///
    /// **简体中文** 标题、副标题和正文之间的垂直间距，单位为点。
    ///
    /// **繁體中文** 標題、副標題與內文之間的垂直間距，單位為點。
    public var textSpacing: CGFloat?

    /// The radius in points of the extra shadow outside the card.
    ///
    /// The default of zero preserves only the material's own effects.
    ///
    /// **简体中文** 卡片外部附加阴影的半径，单位为点。默认值零仅保留材质自带的效果。
    ///
    /// **繁體中文** 卡片外部額外陰影的半徑，單位為點。預設值零僅保留材質本身的效果。
    public var shadowRadius: CGFloat?

    /// The arrangement of the action buttons, which defaults to `.automatic`.
    ///
    /// **简体中文** 操作按钮的排列方式，默认为 `.automatic`。
    ///
    /// **繁體中文** 操作按鈕的排列方式，預設為 `.automatic`。
    public var actionLayout: CastActionLayout?

    /// The default button style at this scope.
    ///
    /// Material and color settings inherit independently.
    ///
    /// **简体中文** 当前作用域内的默认按钮样式，材质和配色分别继承。
    ///
    /// **繁體中文** 目前範圍內的預設按鈕樣式，材質與配色分別繼承。
    public var actionAppearance: ActionAppearance?

    /// Button styles keyed by `CastAction.identifier` that override individual fields of `actionAppearance` at this scope.
    ///
    /// **简体中文** 以 `CastAction.identifier` 为键的按钮样式，逐项覆盖当前作用域的 `actionAppearance`。
    ///
    /// **繁體中文** 以 `CastAction.identifier` 為鍵的按鈕樣式，逐項覆寫目前範圍的 `actionAppearance`。
    public var actionAppearances: [String: ActionAppearance] = [:]

    /// Creates a card style that inherits all appearance settings.
    ///
    /// **简体中文** 创建继承全部外观设置的卡片样式。
    ///
    /// **繁體中文** 建立繼承所有外觀設定的卡片樣式。
    public init() {}
}

/// Placement, animation, and timing settings.
///
/// Native sheets manage their own backdrop, margins, stacking, and transitions.
///
/// **简体中文** 浮层的位置、动画和计时设置。原生面板自行管理遮罩、边距、堆叠和转场。
///
/// **繁體中文** 浮層的位置、動畫與計時設定。原生面板自行管理遮罩、邊距、堆疊與轉場。
public struct CastLayout {
    /// The color of the shared backdrop behind an alert stack, taken from the frontmost alert.
    ///
    /// **简体中文** 弹窗堆叠时共用的遮罩颜色，由最上层弹窗决定。
    ///
    /// **繁體中文** 對話框堆疊時共用的遮罩顏色，由最上層對話框決定。
    public var backdrop: Color?

    /// The outer margin in points on all sides of an alert or on both sides of a toast or capsule.
    ///
    /// **简体中文** 弹窗四周或横幅、胶囊左右两侧的外边距，单位为点。
    ///
    /// **繁體中文** 對話框四周或橫幅、膠囊左右兩側的外距，單位為點。
    public var edgeMargin: CGFloat?

    /// The space above each toast in the stack, in points.
    ///
    /// Defaults to 8.
    ///
    /// **简体中文** 堆叠时每条通知横幅上方的间距，默认为 8 点。
    ///
    /// **繁體中文** 堆疊時每則通知橫幅上方的間距，預設為 8 點。
    public var itemSpacing: CGFloat?

    /// The base upward offset in points for stacked alerts.
    ///
    /// At depth `d`, the offset is `d × stackDepth × 0.85ᵈ`.
    ///
    /// **简体中文** 弹窗堆叠时向上偏移的基准距离，单位为点。深度为 `d` 时偏移量为 `d × stackDepth × 0.85ᵈ`。
    ///
    /// **繁體中文** 對話框堆疊時向上偏移的基準距離，單位為點。深度為 `d` 時偏移量為 `d × stackDepth × 0.85ᵈ`。
    public var stackDepth: CGFloat?

    /// The scale factor applied once per level behind the frontmost alert, defaulting to `0.9`.
    ///
    /// **简体中文** 最上层弹窗之后每深入一层应用一次的缩放系数，默认为 `0.9`。
    ///
    /// **繁體中文** 最上層對話框之後每深入一層套用一次的縮放係數，預設為 `0.9`。
    public var stackScale: CGFloat?

    /// The presentation mode chosen when opening a native sheet.
    ///
    /// **简体中文** 打开原生面板时使用的展示模式。
    ///
    /// **繁體中文** 開啟原生面板時使用的呈現模式。
    public var sheetLayout: CastSheetLayout?

    /// The height stops for a native sheet on supported platforms.
    ///
    /// Use `nil` to inherit or an empty set to fit the content even when a parent specifies detents.
    ///
    /// **简体中文** 支持的平台上原生面板的高度档位。`nil` 表示继承，空集合会覆盖上层设置并按内容适配高度。
    ///
    /// **繁體中文** 支援的平台上原生面板的高度檔位。`nil` 表示繼承，空集合會覆寫上層設定並依內容調整高度。
    public var sheetDetents: Set<PresentationDetent>?

    /// A legacy setting that native sheets ignore.
    ///
    /// Adjust the safe area inside the sheet content instead.
    ///
    /// **简体中文** 原生面板忽略此旧设置。请在面板内容中调整安全区。
    ///
    /// **繁體中文** 原生面板會忽略此舊設定。請在面板內容中調整安全區域。
    @available(*, deprecated, message: "Native sheets manage safe areas. Customize safe areas inside your content instead.")
    public var sheetIgnoresBottomSafeArea: Bool?

    /// A custom insertion and removal transition for capsules, alerts, and toasts.
    ///
    /// **简体中文** 胶囊、弹窗和通知横幅的自定义进退场转场。
    ///
    /// **繁體中文** 膠囊、對話框與通知橫幅的自訂進退場轉場。
    public var transition: AnyTransition?

    /// The entrance timing in seconds for a capsule, alert, or toast.
    ///
    /// Zero disables the entrance animation.
    ///
    /// **简体中文** 胶囊、弹窗或通知横幅的进场时长，单位为秒。设为零可关闭进场动画。
    ///
    /// **繁體中文** 膠囊、對話框或通知橫幅的進場時長，單位為秒。設為零可關閉進場動畫。
    public var entranceDuration: Double?

    /// The exit timing in seconds for a capsule, alert, or toast.
    ///
    /// Zero disables the exit animation.
    ///
    /// **简体中文** 胶囊、弹窗或通知横幅的退场时长，单位为秒。设为零可关闭退场动画。
    ///
    /// **繁體中文** 膠囊、對話框或通知橫幅的退場時長，單位為秒。設為零可關閉退場動畫。
    public var exitDuration: Double?

    /// The duration in seconds for card updates, also used for a toast's rebound after a drag.
    ///
    /// **简体中文** 卡片更新动画的时长，单位为秒，也用于横幅拖动后的回弹。
    ///
    /// **繁體中文** 卡片更新動畫的時長，單位為秒，也用於橫幅拖曳後的回彈。
    public var updateDuration: Double?

    /// The timeout policy used when both the request and the content defer to automatic timing.
    ///
    /// **简体中文** 请求和内容都使用自动计时时采用的默认关闭策略。
    ///
    /// **繁體中文** 請求與內容皆使用自動計時時採用的預設關閉策略。
    public var defaultDuration: CastDuration?

    /// Creates a layout that inherits placement, transitions, and timing.
    ///
    /// **简体中文** 创建继承位置、转场和计时设置的布局。
    ///
    /// **繁體中文** 建立繼承位置、轉場與計時設定的佈局。
    public init() {}
}

struct CastValues<Style> {
    let instance: Style
    let host: Style
    let application: Style

    subscript<T>(_ key: KeyPath<Style, T?>) -> T? {
        instance[keyPath: key] ?? host[keyPath: key] ?? application[keyPath: key]
    }
}

extension CastValues where Style == CastNativeStyle {
    @MainActor func appearance(for action: CastAction, default fallback: CastButtonStyle) -> CastButtonStyle {
        var appearance = fallback
        for style in [application, host, instance] {
            if let value = style.actionAppearance { appearance = value.inheriting(appearance) }
            if let id = action.identifier, let value = style.actionAppearances[id] {
                appearance = value.inheriting(appearance)
            }
        }
        return appearance
    }
}
