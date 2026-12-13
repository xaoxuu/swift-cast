import SwiftUI

public enum CastActionLayout { case automatic, horizontal, vertical }
public enum CastSheetLayout {
    case automatic
    @available(*, deprecated, renamed: "automatic", message: "The platform chooses a native sheet's placement.")
    case bottom
    @available(*, deprecated, renamed: "automatic", message: "The platform chooses a native sheet's placement.")
    case center
    /// Uses a native full-screen cover where supported; macOS presents a sheet.
    case fullScreen
}

/// Appearance of the built-in card and its reusable parts.
public struct CastNativeStyle {
    public enum CardMaterial {
        case glass, blur, solid(Color), custom(AnyShapeStyle)
    }

    public typealias ActionAppearance = CastButtonStyle

    /// Glass uses the platform's blur fallback on systems without a glass effect.
    public var material: CardMaterial?
    /// An arbitrary shape fill for callers that supply their own background.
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
    public var tint: Color?
    public var titleFont: Font?
    /// Aligns an Alert's icon, title, subtitle, and message together; the built-in default is centered.
    /// Set the application style through `CastPresenter.defaultConfiguration[native: .alert]`.
    /// A nil value inherits the enclosing style. Leading follows the reading direction.
    public var contentAlignment: TextAlignment?
    public var subtitleFont: Font?
    public var messageFont: Font?
    public var titleColor: Color?
    public var subtitleColor: Color?
    public var messageColor: Color?
    public var cornerRadius: CGFloat?
    public var minWidth: CGFloat?
    public var maxWidth: CGFloat?
    public var minHeight: CGFloat?
    public var maxHeight: CGFloat?
    public var iconSize: CGFloat?
    public var lineLimit: Int?
    public var contentInsets: EdgeInsets?
    public var textInsets: EdgeInsets?
    public var spacing: CGFloat?
    public var textSpacing: CGFloat?
    /// Additional shadow outside the card. Defaults to zero; the material supplies its own effects.
    public var shadowRadius: CGFloat?
    public var actionLayout: CastActionLayout?
    /// Material and color style each inherit from the host and application defaults.
    public var actionAppearance: ActionAppearance?
    /// Overrides individual fields for a button ID before this scope's default appearance.
    public var actionAppearances: [String: ActionAppearance] = [:]
    public init() {}
}

/// Presentation options. Native sheets own their backdrop, margins, stacking and transitions.
public struct CastLayout {
    public var backdrop: Color?
    public var edgeMargin: CGFloat?
    public var itemSpacing: CGFloat?
    /// Base upward spacing. Alerts attenuate the total offset by `0.85^depth` as the stack grows.
    public var stackDepth: CGFloat?
    public var stackScale: CGFloat?
    public var sheetLayout: CastSheetLayout?
    /// Native height detents on supported platforms. Nil inherits, defaulting to content fitting.
    /// An empty set requests content fitting even if the host or application specifies detents.
    public var sheetDetents: Set<PresentationDetent>?
    @available(*, deprecated, message: "Native sheets manage safe areas. Customize safe areas inside your content instead.")
    public var sheetIgnoresBottomSafeArea: Bool?
    public var transition: AnyTransition?
    public var entranceDuration: Double?
    public var exitDuration: Double?
    public var updateDuration: Double?
    public var defaultDuration: CastDuration?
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
