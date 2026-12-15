import SwiftUI

/// Custom rendering support for Cast buttons.
///
/// **简体中文** Cast 按钮的自定义渲染支持。
///
/// **繁體中文** Cast 按鈕的自訂算繪支援。
extension CastButtonStyle {
    /// A reusable SwiftUI button style that draws a custom Cast material.
    ///
    /// **简体中文** 用于绘制自定义 Cast 材质的可复用 SwiftUI 按钮样式。
    ///
    /// **繁體中文** 用來繪製自訂 Cast 材質的可重複使用 SwiftUI 按鈕樣式。
    public struct Generator: ButtonStyle {
        private let render: @MainActor (Configuration, ColorStyle) -> AnyView
        private var colors: ColorStyle = .gray

        /// Creates a button renderer that uses Cast's resolved colors.
        ///
        /// **简体中文** 创建使用 Cast 最终配色的按钮渲染器。
        ///
        /// **繁體中文** 建立使用 Cast 最終配色的按鈕算繪器。
        ///
        /// - Parameter render: A builder that receives the button configuration and resolved colors.
        ///   **简** 接收按钮配置和最终配色的视图构建器。
        ///   **繁** 接收按鈕設定與最終配色的檢視建構器。
        public init<Content: View>(
            @ViewBuilder _ render: @escaping @MainActor (Configuration, ColorStyle) -> Content
        ) {
            self.render = { AnyView(render($0, $1)) }
        }

        /// Creates a button renderer that supplies its own colors.
        ///
        /// **简体中文** 创建自行配色的按钮渲染器。
        ///
        /// **繁體中文** 建立自行配色的按鈕算繪器。
        ///
        /// - Parameter render: A builder that receives only the SwiftUI button configuration.
        ///   **简** 仅接收 SwiftUI 按钮配置的视图构建器。
        ///   **繁** 僅接收 SwiftUI 按鈕設定的檢視建構器。
        public init<Content: View>(@ViewBuilder _ render: @escaping @MainActor (Configuration) -> Content) {
            self.render = { configuration, _ in AnyView(render(configuration)) }
        }

        func applying(_ colors: ColorStyle) -> Self {
            var generator = self
            generator.colors = colors
            return generator
        }

        /// Builds the button using the stored renderer.
        ///
        /// **简体中文** 使用保存的渲染器构建按钮。
        ///
        /// **繁體中文** 使用儲存的算繪器建構按鈕。
        ///
        /// - Parameter configuration: The configuration SwiftUI supplies for this button.
        ///   **简** SwiftUI 为按钮提供的配置。
        ///   **繁** SwiftUI 為按鈕提供的設定。
        /// - Returns: The view produced by the renderer.
        ///   **简** 渲染器生成的视图。
        ///   **繁** 算繪器產生的檢視。
        public func makeBody(configuration: Configuration) -> some View { render(configuration, colors) }
    }
}
