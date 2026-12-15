import Foundation

/// Host selection and cross-window lookup for Cast shortcuts.
///
/// **简体中文** 用于为 Cast 快捷调用选择宿主并跨窗口查找浮层的入口。
///
/// **繁體中文** 用於為 Cast 快捷呼叫選擇宿主並跨視窗查找浮層的入口。
@MainActor
public enum AppContext {
    static let hosts = NSHashTable<CastPresenter>.weakObjects()

    /// Finds matching presentations across all registered hosts.
    ///
    /// **简体中文** 在所有已注册的宿主中查找匹配的浮层。
    ///
    /// **繁體中文** 在所有已註冊的宿主中查找符合條件的浮層。
    ///
    /// - Parameters:
    ///   - id: The business ID to match.
    ///     **简** 要查找的业务 ID。
    ///     **繁** 要查找的業務 ID。
    ///   - kind: The component kind to match.
    ///     **简** 要查找的组件类型。
    ///     **繁** 要查找的元件種類。
    ///   - perform: An optional operation that runs once per match with its host selected for shortcuts.
    ///     **简** 可选回调，对每个匹配项执行一次。回调中的快捷调用使用该项所属的宿主。
    ///     **繁** 選用回呼，對每個符合的項目執行一次。回呼中的快捷呼叫使用該項目所屬的宿主。
    /// - Returns: The matching handles, including queued capsules, in unspecified order.
    ///   **简** 所有匹配的句柄，包含排队中的胶囊，顺序不固定。
    ///   **繁** 所有符合條件的控制代碼，包含排隊中的膠囊，順序不固定。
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

    /// Selects the presenter for shortcuts in an operation and its child tasks.
    ///
    /// **简体中文** 为操作及其子任务中的快捷调用指定展示器。
    ///
    /// **繁體中文** 為操作及其子任務中的快捷呼叫指定呈現器。
    ///
    /// - Parameters:
    ///   - presenter: The presenter to use within this scope.
    ///     **简** 此作用域内使用的展示器。
    ///     **繁** 此範圍內使用的呈現器。
    ///   - perform: The operation to run with the selected presenter.
    ///     **简** 使用指定展示器执行的操作。
    ///     **繁** 使用指定呈現器執行的操作。
    /// - Returns: The value returned by `perform`.
    ///   **简** `perform` 的返回值。
    ///   **繁** `perform` 的回傳值。
    /// - Throws: Any error thrown by `perform`.
    ///   **简** `perform` 抛出的错误。
    ///   **繁** `perform` 擲出的錯誤。
    @discardableResult
    public static func withPresenter<T>(_ presenter: CastPresenter, perform: () throws -> T) rethrows -> T {
        try $scopedPresenter.withValue(presenter, operation: perform)
    }

    #if !os(iOS)
    /// A weak reference to the registered presenter for shortcuts.
    ///
    /// When neither a scope nor a workspace is set, shortcuts require exactly one registered host.
    ///
    /// **简体中文** 快捷调用使用的已注册展示器的弱引用。未设置作用域和工作区时，快捷调用要求只有一个已注册宿主。
    ///
    /// **繁體中文** 快捷呼叫使用的已註冊呈現器的弱參照。未設定範圍與工作區時，快捷呼叫需要恰好一個已註冊的宿主。
    public static weak var workspace: CastPresenter?

    static var current: CastPresenter? {
        if let scopedPresenter { return scopedPresenter }
        if let workspace { return hosts.contains(workspace) ? workspace : nil }
        let active = hosts.allObjects
        return active.count == 1 ? active.first : nil
    }
    #endif
}
