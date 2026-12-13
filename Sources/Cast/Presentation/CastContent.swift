import SwiftUI

public enum CastDuration: Equatable, Sendable {
    case automatic, seconds(TimeInterval), persistent
}

public struct CastContent {
    public enum Status: Equatable, Sendable { case loading, success, warning, error }
    public var status: Status?
    public var title: String?
    public var message: String?
    public var subtitle: String?
    public var symbol: String?
    public var icon: Image?
    public var iconURL: URL?
    public var isLoading: Bool {
        get { status == .loading }
        set {
            if newValue { status = .loading }
            else if status == .loading { status = nil }
        }
    }
    public var progress: Double?
    public var duration: CastDuration = .automatic
    public var actions: [CastAction] = []
    public init(_ message: String? = nil, title: String? = nil) {
        self.message = message
        self.title = title
    }

    public static func loading(_ text: String) -> Self {
        var content = Self(text)
        content.status = .loading
        content.duration = .persistent
        return content
    }

    public static func warning(_ text: String) -> Self {
        var content = Self(text)
        content.status = .warning
        content.symbol = "exclamationmark.triangle.fill"
        return content
    }

    public static func error(_ text: String) -> Self {
        var content = Self(text)
        content.status = .error
        content.symbol = "xmark.circle.fill"
        return content
    }

    public static func failure(_ text: String) -> Self { error(text) }

    public static func success(_ text: String) -> Self {
        var content = Self(text)
        content.status = .success
        content.symbol = "checkmark.circle.fill"
        content.duration = .seconds(2)
        return content
    }
}
