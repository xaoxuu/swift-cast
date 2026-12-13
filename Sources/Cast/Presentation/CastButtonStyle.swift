import SwiftUI

/// A reusable button appearance. Each nil field inherits from the enclosing Cast configuration.
public struct CastButtonStyle: PrimitiveButtonStyle {
    public enum Material {
        case glass, solid, custom(Generator)

        @MainActor public static func custom<Content: View>(
            @ViewBuilder _ render: @escaping @MainActor (ButtonStyleConfiguration, ColorStyle) -> Content
        ) -> Self {
            .custom(Generator(render))
        }
    }

    public var material: Material?
    public var colorStyle: ColorStyle?

    public init(material: Material? = nil, colorStyle: ColorStyle? = nil) {
        self.material = material
        self.colorStyle = colorStyle
    }

    public static var glass: Self { Self(material: .glass) }
    public static func solid(_ color: Color, foreground: Color = .white) -> Self {
        Self(material: .solid, colorStyle: .filled(color, foreground: foreground))
    }

    public static func custom(_ generator: Generator) -> Self { Self(material: .custom(generator)) }

    public static func custom<Content: View>(
        @ViewBuilder _ render: @escaping @MainActor (ButtonStyleConfiguration) -> Content
    ) -> Self {
        Self(material: .custom(Generator(render)))
    }

    public static func custom<Content: View>(
        @ViewBuilder _ render: @escaping @MainActor (ButtonStyleConfiguration, ColorStyle) -> Content
    ) -> Self {
        Self(material: .custom(Generator(render)))
    }

    /// Color-only shorthands retain the inherited material.
    public static var tinted: Self { Self(colorStyle: .tinted) }
    public static var gray: Self { Self(colorStyle: .gray) }
    public static var destructive: Self { Self(colorStyle: .destructive) }
    public static func filled(_ color: Color) -> Self { Self(colorStyle: .filled(color)) }
    public static func light(_ color: Color) -> Self { Self(colorStyle: .light(color)) }
    public static func plain(_ color: Color) -> Self { Self(colorStyle: .plain(color)) }

    func inheriting(_ defaults: Self) -> Self {
        Self(material: material ?? defaults.material, colorStyle: colorStyle ?? defaults.colorStyle)
    }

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
