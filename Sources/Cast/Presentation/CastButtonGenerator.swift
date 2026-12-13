import SwiftUI

extension CastButtonStyle {
    public struct Generator: ButtonStyle {
        private let render: @MainActor (Configuration, ColorStyle) -> AnyView
        private var colors: ColorStyle = .gray

        public init<Content: View>(
            @ViewBuilder _ render: @escaping @MainActor (Configuration, ColorStyle) -> Content
        ) {
            self.render = { AnyView(render($0, $1)) }
        }

        public init<Content: View>(@ViewBuilder _ render: @escaping @MainActor (Configuration) -> Content) {
            self.render = { configuration, _ in AnyView(render(configuration)) }
        }

        func applying(_ colors: ColorStyle) -> Self {
            var generator = self
            generator.colors = colors
            return generator
        }

        public func makeBody(configuration: Configuration) -> some View { render(configuration, colors) }
    }
}
