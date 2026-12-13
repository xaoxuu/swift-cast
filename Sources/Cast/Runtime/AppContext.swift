import Foundation

/// Select a host explicitly when several windows display Cast content.
@MainActor
public enum AppContext {
    static let hosts = NSHashTable<CastPresenter>.weakObjects()

    @discardableResult
    public static func findAll(id: String, kind: CastKind, perform: ((CastHandle) -> Void)? = nil) -> [CastHandle] {
        let handles = hosts.allObjects.compactMap { $0.find(id: id, kind: kind) }
        if let perform {
            for handle in handles {
                if let host = handle.owner { withPresenter(host) { perform(handle) } }
            }
        }
        return handles
    }

    @TaskLocal static var scopedPresenter: CastPresenter?

    /// Shortcuts inside this operation and its child tasks use the initiating host.
    @discardableResult
    public static func withPresenter<T>(_ presenter: CastPresenter, perform: () throws -> T) rethrows -> T {
        try $scopedPresenter.withValue(presenter, operation: perform)
    }

    #if !os(iOS)
    public static weak var workspace: CastPresenter?

    static var current: CastPresenter? {
        if let scopedPresenter { return scopedPresenter }
        if let workspace { return hosts.contains(workspace) ? workspace : nil }
        let active = hosts.allObjects
        return active.count == 1 ? active.first : nil
    }
    #endif
}
