import SwiftUI

extension CastButtonStyle {
    /// Colors are interpreted within the selected button material.
    public enum ColorStyle: Equatable, Sendable {
        case tinted, gray, destructive
        case filled(Color, foreground: Color = .white)
        case light(Color), plain(Color)

        /// The fill for a solid or custom material. Tint follows the SwiftUI environment.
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
