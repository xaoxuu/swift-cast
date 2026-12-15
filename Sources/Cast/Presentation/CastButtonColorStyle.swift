import SwiftUI

/// Color choices shared by Cast button materials.
///
/// **简体中文** Cast 按钮材质共用的配色选项。
///
/// **繁體中文** Cast 按鈕材質共用的配色選項。
extension CastButtonStyle {
    /// A button color scheme interpreted by the selected material.
    ///
    /// **简体中文** 由所选材质决定具体显示效果的按钮配色。
    ///
    /// **繁體中文** 由所選材質決定實際顯示效果的按鈕配色。
    public enum ColorStyle: Equatable, Sendable {
        /// A prominent button that follows the SwiftUI tint.
        ///
        /// **简体中文** 使用 SwiftUI 强调色的醒目按钮配色。
        ///
        /// **繁體中文** 使用 SwiftUI 強調色的醒目按鈕配色。
        case tinted

        /// A neutral appearance for a secondary action.
        ///
        /// **简体中文** 适用于次要操作的中性灰色配色。
        ///
        /// **繁體中文** 適用於次要操作的中性灰色配色。
        case gray

        /// A red appearance for a destructive action.
        ///
        /// **简体中文** 用于破坏性操作的红色配色。
        ///
        /// **繁體中文** 用於破壞性操作的紅色配色。
        case destructive

        /// A custom fill with a foreground color that defaults to white.
        ///
        /// **简体中文** 自定义填充色和前景色，前景色默认为白色。
        ///
        /// **繁體中文** 自訂填滿色與前景色，前景色預設為白色。
        case filled(Color, foreground: Color = .white)

        /// A colored label with a lighter background of the same hue.
        ///
        /// **简体中文** 彩色文字搭配同色系浅色背景。
        ///
        /// **繁體中文** 彩色文字搭配同色系淺色背景。
        case light(Color)

        /// A colored label on a transparent background.
        ///
        /// **简体中文** 透明背景上的彩色文字。
        ///
        /// **繁體中文** 透明背景上的彩色文字。
        case plain(Color)

        /// The fill for solid and custom buttons.
        ///
        /// The tinted style follows the SwiftUI environment.
        ///
        /// **简体中文** 纯色按钮和自定义按钮的背景填充。`.tinted` 跟随 SwiftUI 环境的强调色。
        ///
        /// **繁體中文** 純色按鈕與自訂按鈕的背景填色。`.tinted` 會跟隨 SwiftUI 環境的強調色。
        public var background: AnyShapeStyle {
            switch self {
            case .tinted: AnyShapeStyle(.tint)
            case .gray: AnyShapeStyle(Color.primary.opacity(0.09))
            case .destructive: AnyShapeStyle(Color.red)
            case .filled(let color, _): AnyShapeStyle(color)
            case .light(let color): AnyShapeStyle(color.opacity(0.12))
            case .plain: AnyShapeStyle(Color.clear)
            }
        }

        /// The label color for solid and custom buttons.
        ///
        /// **简体中文** 纯色按钮和自定义按钮的文字颜色。
        ///
        /// **繁體中文** 純色按鈕與自訂按鈕的文字顏色。
        public var foreground: Color {
            switch self {
            case .tinted, .destructive: .white
            case .gray: .primary
            case .filled(_, let foreground): foreground
            case .light(let color), .plain(let color): color
            }
        }
    }
}
