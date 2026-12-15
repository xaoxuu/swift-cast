import SwiftUI

/// A reusable button style whose material and colors inherit independently.
///
/// **简体中文** 可复用的按钮样式，材质和配色分别继承。
///
/// **繁體中文** 可重複使用的按鈕樣式，材質與配色分別繼承。
public struct CastButtonStyle: PrimitiveButtonStyle {
    /// The rendering method for a button, independent of its color scheme.
    ///
    /// **简体中文** 独立于配色的按钮绘制方式。
    ///
    /// **繁體中文** 獨立於配色的按鈕繪製方式。
    public enum Material {
        /// A system glass button with a bordered fallback where glass is unavailable.
        ///
        /// **简体中文** 系统玻璃按钮，在不支持玻璃的环境中回退到带边框的按钮。
        ///
        /// **繁體中文** 系統玻璃按鈕，在不支援玻璃的環境中改用有邊框的按鈕。
        case glass

        /// A button drawn with the background and foreground of its color style.
        ///
        /// **简体中文** 使用配色中的背景和前景绘制的纯色按钮。
        ///
        /// **繁體中文** 使用配色中的背景與前景繪製的純色按鈕。
        case solid

        /// A button drawn by the supplied generator using the resolved colors.
        ///
        /// **简体中文** 由指定生成器根据最终配色绘制的按钮。
        ///
        /// **繁體中文** 由指定產生器依最終配色繪製的按鈕。
        case custom(Generator)

        /// Creates a custom material that receives the resolved button colors.
        ///
        /// **简体中文** 创建可读取按钮最终配色的自定义材质。
        ///
        /// **繁體中文** 建立可讀取按鈕最終配色的自訂材質。
        ///
        /// - Parameter render: A builder that receives the button configuration and resolved colors.
        ///   **简** 接收按钮配置和最终配色的视图构建器。
        ///   **繁** 接收按鈕設定與最終配色的檢視建構器。
        /// - Returns: A material that uses the supplied builder.
        ///   **简** 使用指定构建器的材质。
        ///   **繁** 使用指定建構器的材質。
        @MainActor public static func custom<Content: View>(
            @ViewBuilder _ render: @escaping @MainActor (ButtonStyleConfiguration, ColorStyle) -> Content
        ) -> Self {
            .custom(Generator(render))
        }
    }

    /// The button material, or `nil` to inherit it from the enclosing configuration.
    ///
    /// **简体中文** 按钮材质，设为 `nil` 时继承外层配置。
    ///
    /// **繁體中文** 按鈕材質，設為 `nil` 時繼承外層設定。
    public var material: Material?

    /// The color scheme for the selected material, or `nil` to inherit it.
    ///
    /// **简体中文** 选定材质的配色，设为 `nil` 时继承外层配色。
    ///
    /// **繁體中文** 選定材質的配色，設為 `nil` 時繼承外層配色。
    public var colorStyle: ColorStyle?

    /// Creates a button style that inherits each omitted setting.
    ///
    /// **简体中文** 创建按钮样式，未指定的设置逐项继承。
    ///
    /// **繁體中文** 建立按鈕樣式，未指定的設定會逐項繼承。
    ///
    /// - Parameters:
    ///   - material: The material used to draw the button.
    ///     **简** 绘制按钮的材质。
    ///     **繁** 繪製按鈕的材質。
    ///   - colorStyle: The color scheme applied to the material.
    ///     **简** 应用于材质的配色。
    ///     **繁** 套用至材質的配色。
    public init(material: Material? = nil, colorStyle: ColorStyle? = nil) {
        self.material = material
        self.colorStyle = colorStyle
    }

    /// A glass button style that inherits its colors.
    ///
    /// **简体中文** 继承配色的玻璃按钮样式。
    ///
    /// **繁體中文** 繼承配色的玻璃按鈕樣式。
    public static var glass: Self { Self(material: .glass) }

    /// Creates a solid button style with a custom fill and label color.
    ///
    /// **简体中文** 创建可指定填充色和文字颜色的纯色按钮样式。
    ///
    /// **繁體中文** 建立可指定填滿色與文字顏色的純色按鈕樣式。
    ///
    /// - Parameters:
    ///   - color: The background color.
    ///     **简** 背景色。
    ///     **繁** 背景色。
    ///   - foreground: The label color. Defaults to white.
    ///     **简** 文字颜色，默认为白色。
    ///     **繁** 文字顏色，預設為白色。
    /// - Returns: A style that overrides both material and colors.
    ///   **简** 同时覆盖材质和配色的样式。
    ///   **繁** 同時覆寫材質與配色的樣式。
    public static func solid(_ color: Color, foreground: Color = .white) -> Self {
        Self(material: .solid, colorStyle: .filled(color, foreground: foreground))
    }

    /// Uses a reusable generator as the button material.
    ///
    /// **简体中文** 使用可复用的生成器绘制按钮材质。
    ///
    /// **繁體中文** 使用可重複使用的產生器繪製按鈕材質。
    ///
    /// - Parameter generator: The generator that draws the button.
    ///   **简** 绘制按钮的生成器。
    ///   **繁** 繪製按鈕的產生器。
    /// - Returns: A button style backed by the custom renderer.
    ///   **简** 使用自定义渲染器的按钮样式。
    ///   **繁** 使用自訂算繪器的按鈕樣式。
    public static func custom(_ generator: Generator) -> Self { Self(material: .custom(generator)) }

    /// Creates a custom button style that supplies its own colors.
    ///
    /// **简体中文** 创建自行配色的自定义按钮样式。
    ///
    /// **繁體中文** 建立自行配色的自訂按鈕樣式。
    ///
    /// - Parameter render: A builder that receives only the SwiftUI button configuration.
    ///   **简** 仅接收 SwiftUI 按钮配置的视图构建器。
    ///   **繁** 僅接收 SwiftUI 按鈕設定的檢視建構器。
    /// - Returns: A button style backed by the custom renderer.
    ///   **简** 使用自定义渲染器的按钮样式。
    ///   **繁** 使用自訂算繪器的按鈕樣式。
    public static func custom<Content: View>(
        @ViewBuilder _ render: @escaping @MainActor (ButtonStyleConfiguration) -> Content
    ) -> Self {
        Self(material: .custom(Generator(render)))
    }

    /// Creates a custom button style that receives the resolved colors.
    ///
    /// **简体中文** 创建可读取最终配色的自定义按钮样式。
    ///
    /// **繁體中文** 建立可讀取最終配色的自訂按鈕樣式。
    ///
    /// - Parameter render: A builder that receives the button configuration and resolved colors.
    ///   **简** 接收按钮配置和最终配色的视图构建器。
    ///   **繁** 接收按鈕設定與最終配色的檢視建構器。
    /// - Returns: A button style backed by the custom renderer.
    ///   **简** 使用自定义渲染器的按钮样式。
    ///   **繁** 使用自訂算繪器的按鈕樣式。
    public static func custom<Content: View>(
        @ViewBuilder _ render: @escaping @MainActor (ButtonStyleConfiguration, ColorStyle) -> Content
    ) -> Self {
        Self(material: .custom(Generator(render)))
    }

    /// A style that uses the environment tint and inherits the material.
    ///
    /// **简体中文** 使用环境强调色并继承材质的样式。
    ///
    /// **繁體中文** 使用環境強調色並繼承材質的樣式。
    public static var tinted: Self { Self(colorStyle: .tinted) }

    /// A neutral gray style that inherits the material.
    ///
    /// **简体中文** 继承材质的中性灰色样式。
    ///
    /// **繁體中文** 繼承材質的中性灰色樣式。
    public static var gray: Self { Self(colorStyle: .gray) }

    /// A red style that inherits the material and leaves the button role unchanged.
    ///
    /// **简体中文** 继承材质的红色样式，不会改变按钮的语义角色。
    ///
    /// **繁體中文** 繼承材質的紅色樣式，不會改變按鈕的語意角色。
    public static var destructive: Self { Self(colorStyle: .destructive) }

    /// Pairs a filled background with a white label.
    ///
    /// **简体中文** 为填充背景搭配白色文字。
    ///
    /// **繁體中文** 為填滿的背景搭配白色文字。
    ///
    /// - Parameter color: The background color.
    ///   **简** 背景色。
    ///   **繁** 背景色。
    /// - Returns: A button style that inherits its material.
    ///   **简** 继承现有材质的按钮样式。
    ///   **繁** 沿用現有材質的按鈕樣式。
    public static func filled(_ color: Color) -> Self { Self(colorStyle: .filled(color)) }

    /// Pairs a colored label with a lighter background.
    ///
    /// **简体中文** 为彩色文字搭配同色系的浅色背景。
    ///
    /// **繁體中文** 為彩色文字搭配同色系的淺色背景。
    ///
    /// - Parameter color: The base color for the label and background.
    ///   **简** 文字和背景的基色。
    ///   **繁** 文字與背景的基色。
    /// - Returns: A button style that inherits its material.
    ///   **简** 继承现有材质的按钮样式。
    ///   **繁** 沿用現有材質的按鈕樣式。
    public static func light(_ color: Color) -> Self { Self(colorStyle: .light(color)) }

    /// Places a colored label on a clear background.
    ///
    /// **简体中文** 在透明背景上显示彩色文字。
    ///
    /// **繁體中文** 在透明背景上顯示彩色文字。
    ///
    /// - Parameter color: The label color.
    ///   **简** 文字颜色。
    ///   **繁** 文字顏色。
    /// - Returns: A button style that inherits its material.
    ///   **简** 继承现有材质的按钮样式。
    ///   **繁** 沿用現有材質的按鈕樣式。
    public static func plain(_ color: Color) -> Self { Self(colorStyle: .plain(color)) }

    func inheriting(_ defaults: Self) -> Self {
        Self(material: material ?? defaults.material, colorStyle: colorStyle ?? defaults.colorStyle)
    }

    /// Builds the button with the selected material and colors.
    ///
    /// **简体中文** 使用选定的材质和配色构建按钮。
    ///
    /// **繁體中文** 使用選定的材質與配色建構按鈕。
    ///
    /// - Parameter configuration: The configuration SwiftUI supplies for this button.
    ///   **简** SwiftUI 为按钮提供的配置。
    ///   **繁** SwiftUI 為按鈕提供的設定。
    /// - Returns: A styled button that defaults to gray glass for unspecified settings.
    ///   **简** 应用样式的按钮，未指定的材质和配色分别默认为玻璃和灰色。
    ///   **繁** 套用樣式的按鈕，未指定的材質與配色分別預設為玻璃與灰色。
    @ViewBuilder public func makeBody(configuration: Configuration) -> some View {
        let button = SwiftUI.Button(configuration)
        let colors = colorStyle ?? .gray
        switch material ?? .glass {
        case .solid:
            button.buttonStyle(SolidCastButtonStyle(colors: colors))
        case .glass:
            button.buttonStyle(GlassCastButtonStyle(colors: colors))
        case .custom(let generator):
            button.buttonStyle(generator.applying(colors))
        }
    }
}
