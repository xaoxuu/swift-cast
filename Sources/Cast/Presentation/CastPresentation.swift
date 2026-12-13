import SwiftUI

public enum CastKind: Sendable { case toast, alert, sheet, capsule }
public enum CastID {
    public static func callSite(file: StaticString = #fileID, line: UInt = #line) -> String {
        "\(file):\(line)"
    }
}

public enum CastPosition: Sendable { case top, middle, bottom }

/// The model belongs to the caller. These options belong to this presentation.
public struct CastPresentation<Model> {
    public let kind: CastKind
    public var model: Model
    public var options = CastOptions()
    var renderer: CastRenderer<Model>?
    var accessoryBuilder: (@MainActor (CastContext) -> AnyView)?

    public func card<V: View>(@ViewBuilder _ build: @escaping @MainActor (Model, CastContext) -> V) -> Self {
        var result = self
        result.renderer = CastRenderer(build)
        return result
    }

    public func accessory<V: View>(@ViewBuilder _ build: @escaping @MainActor (CastContext) -> V) -> Self {
        var result = self
        result.accessoryBuilder = { AnyView(build($0)) }
        return result
    }

    public init(_ kind: CastKind, _ model: Model) {
        self.kind = kind
        self.model = model
    }

    func replacingModel<Value>(_ value: Value) -> CastPresentation<Value> {
        var result = CastPresentation<Value>(kind, value)
        result.options = options
        return result
    }

    // The concrete String and CastContent overloads take precedence over arbitrary business values.
    @_disfavoredOverload public static func toast(_ model: Model) -> Self { Self(.toast, model) }
    @_disfavoredOverload public static func alert(_ model: Model) -> Self { Self(.alert, model) }
    @_disfavoredOverload public static func sheet(_ model: Model) -> Self { Self(.sheet, model) }
    @_disfavoredOverload public static func capsule(_ model: Model, position: CastPosition = .top, queued: Bool = false) -> Self {
        var request = Self(.capsule, model)
        request.options.position = position
        request.options.queued = queued
        return request
    }
}

public extension CastPresentation where Model == CastContent {
    static func toast(_ text: String) -> Self { .toast(CastContent(text)) }
    static func alert(_ text: String) -> Self { .alert(CastContent(text)) }
    static func sheet(_ text: String) -> Self { .sheet(CastContent(text)) }
    static func capsule(_ text: String, position: CastPosition = .top, queued: Bool = false) -> Self {
        .capsule(CastContent(text), position: position, queued: queued)
    }

    // Supply a concrete contextual type for shorthand such as .toast(.success("Saved")).
    static func toast(_ content: CastContent) -> Self { Self(.toast, content) }
    static func alert(_ content: CastContent) -> Self { Self(.alert, content) }
    static func sheet(_ content: CastContent) -> Self { Self(.sheet, content) }
    static func capsule(_ content: CastContent, position: CastPosition = .top, queued: Bool = false) -> Self {
        var request = Self(.capsule, content)
        request.options.position = position
        request.options.queued = queued
        return request
    }
}

public struct CastOptions {
    public var position: CastPosition = .top
    public var queued = false
    public var isRemovable = true
    public var duration: CastDuration = .automatic
    public var nativeStyle = CastNativeStyle()
    public var layout = CastLayout()
    public var onTap: (@MainActor (CastHandle) -> Void)?
    /// Custom overlay backdrop taps. Native sheets use the system's dismissal behavior instead.
    public var onBackgroundTap: (@MainActor (CastHandle) -> Void)?
    public var onDismiss: (@MainActor () -> Void)?
    public init() {}
}
