import Foundation

@MainActor
public final class CastHandle {
    public let token: UUID
    weak var owner: CastPresenter?

    init(_ owner: CastPresenter, token: UUID = UUID()) {
        self.owner = owner
        self.token = token
    }

    @discardableResult
    public func update<Model>(_ model: Model, restartTimeout: Bool = false) -> Result<Void, CastError> {
        owner?.update(token, model, restartTimeout: restartTimeout) ?? .failure(.expiredHandle)
    }

    @discardableResult
    public func update(_ content: CastContent, restartTimeout: Bool = false) -> Result<Void, CastError> {
        owner?.update(token, content, restartTimeout: restartTimeout) ?? .failure(.expiredHandle)
    }

    @discardableResult
    public func update(_ text: String, restartTimeout: Bool = false) -> Result<Void, CastError> {
        update(CastContent(text), restartTimeout: restartTimeout)
    }

    public func model<Model>(as type: Model.Type) -> Model? {
        owner?.entries.first { $0.id == token }?.presentation.model.source.value as? Model
    }

    @discardableResult
    public func modify<Model>(_ type: Model.Type, _ edit: (inout Model) -> Void) -> Result<Void, CastError> {
        guard let owner, let entry = owner.entries.first(where: { $0.id == token }) else { return .failure(.expiredHandle) }
        guard var value = entry.presentation.model.source.value as? Model else { return .failure(.modelTypeMismatch) }
        edit(&value)
        return owner.update(token, value, replacing: false)
    }

    @discardableResult
    public func modify(_ edit: (inout CastContent) -> Void) -> Result<Void, CastError> {
        modify(CastContent.self, edit)
    }

    public func setRemovable(_ value: Bool) {
        owner?.entries.first { $0.id == token }?.presentation.options.isRemovable = value
    }

    public var isVisible: Bool { owner?.entries.first { $0.id == token }?.visible == true }
    public func dismiss() { owner?.remove(token) }

    /// Replaces the progress timer. Completion runs only for the current instance.
    public func countdown(seconds: TimeInterval, completion: @escaping @MainActor () -> Void = {}) {
        owner?.startCountdown(token, seconds: seconds, onTick: nil, completion: completion)
    }

    public func countdown(seconds: TimeInterval, onTick: @escaping @MainActor (TimeInterval) -> Void,
                          completion: @escaping @MainActor () -> Void = {}) {
        owner?.startCountdown(token, seconds: seconds, onTick: onTick, completion: completion)
    }
}
