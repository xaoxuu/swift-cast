import Foundation

@MainActor
private func submit<Model>(_ request: CastPresentation<Model>, id: String?) -> CastResult {
    guard let presenter = AppContext.current else { return .failure(.unavailableHost) }
    return presenter.show(request, id: id)
}

@MainActor @discardableResult
public func Toast<Model>(_ model: Model, id: String? = nil) -> CastResult {
    submit(.toast(model), id: id)
}

@MainActor @discardableResult
public func Toast(_ model: CastContent, id: String? = nil) -> CastResult {
    submit(.toast(model), id: id)
}

@MainActor @discardableResult
public func Toast(_ model: String, id: String? = nil) -> CastResult {
    Toast(CastContent(model), id: id)
}

@MainActor @discardableResult
public func Alert<Model>(_ model: Model, id: String? = nil) -> CastResult {
    submit(.alert(model), id: id)
}

@MainActor @discardableResult
public func Alert(_ model: CastContent, id: String? = nil) -> CastResult {
    submit(.alert(model), id: id)
}

@MainActor @discardableResult
public func Alert(_ model: String, id: String? = nil) -> CastResult {
    Alert(CastContent(model), id: id)
}

@MainActor @discardableResult
public func Sheet<Model>(_ model: Model, id: String? = nil) -> CastResult {
    submit(.sheet(model), id: id)
}

@MainActor @discardableResult
public func Sheet(_ model: CastContent, id: String? = nil) -> CastResult {
    submit(.sheet(model), id: id)
}

@MainActor @discardableResult
public func Sheet(_ model: String, id: String? = nil) -> CastResult {
    Sheet(CastContent(model), id: id)
}

@MainActor @discardableResult
public func Capsule<Model>(_ model: Model, id: String? = nil, position: CastPosition = .top, queued: Bool = false) -> CastResult {
    submit(.capsule(model, position: position, queued: queued), id: id)
}

@MainActor @discardableResult
public func Capsule(_ model: CastContent, id: String? = nil, position: CastPosition = .top, queued: Bool = false) -> CastResult {
    submit(.capsule(model, position: position, queued: queued), id: id)
}

@MainActor @discardableResult
public func Capsule(_ model: String, id: String? = nil, position: CastPosition = .top, queued: Bool = false) -> CastResult {
    Capsule(CastContent(model), id: id, position: position, queued: queued)
}
