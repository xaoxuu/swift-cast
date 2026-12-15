import Combine
import SwiftUI

/// The owner of a host's presentations, business IDs, queues, and timers.
///
/// **简体中文** 管理单个宿主的浮层实例、业务 ID、队列和计时器的展示器。
///
/// **繁體中文** 管理單一宿主的浮層實例、業務 ID、佇列與計時器的呈現器。
@MainActor
public final class CastPresenter: ObservableObject {
    weak var presentationOverlay: CastOverlay?
    private(set) var viewEnvironment: CastHostEnvironment?
    typealias Sleep = @Sendable (TimeInterval) async throws -> Void
    typealias LoadImage = @Sendable (URL) async throws -> Data
    private(set) var entries: [CastEntry] = []
    @Published private(set) var visibleEntries: [CastEntry] = []

    /// Application-wide defaults for all hosts.
    ///
    /// Register shared cards and styles here at startup.
    ///
    /// **简体中文** 所有宿主共用的应用级默认配置。可在启动时注册通用卡片并设置样式。
    ///
    /// **繁體中文** 所有宿主共用的應用程式預設設定。可在啟動時註冊共用卡片並設定樣式。
    public static var defaultConfiguration = CastConfiguration()

    /// An optional application-wide callback for messages about instance creation and dismissal.
    ///
    /// **简体中文** 接收浮层实例创建和关闭消息的可选全局回调。
    ///
    /// **繁體中文** 接收浮層實例建立與關閉訊息的選用全域回呼。
    public static var diagnostics: (@MainActor (String) -> Void)?

    /// The host's card rules and style settings, which take precedence over application defaults.
    ///
    /// **简体中文** 当前宿主的卡片规则和样式设置，优先于应用默认配置。
    ///
    /// **繁體中文** 目前宿主的卡片規則與樣式設定，優先於應用程式的預設設定。
    @Published public var configuration = CastConfiguration()

    /// Whether the host accepts new instances.
    ///
    /// Existing instances can still update and finish when this is `false`.
    ///
    /// **简体中文** 宿主是否接受新实例。设为 `false` 时，已有实例仍可更新和关闭。
    ///
    /// **繁體中文** 宿主是否接受新實例。設為 `false` 時，現有實例仍可更新與關閉。
    public var allowsNewPresentations = true
    private var isHostActive = true
    var canCreateEntries: Bool { isHostActive && allowsNewPresentations }
    private let now: @MainActor () -> TimeInterval
    private let sleep: Sleep

    /// The asynchronous loader for remote icon data.
    ///
    /// A failed load leaves the card's local fallback in place.
    ///
    /// **简体中文** 异步加载远程图标数据的闭包。加载失败时卡片继续使用本地备用内容。
    ///
    /// **繁體中文** 非同步載入遠端圖示資料的閉包。載入失敗時卡片繼續使用本機備用內容。
    public var imageLoader: @Sendable (URL) async throws -> Data
    convenience init() {
        self.init(now: { ProcessInfo.processInfo.systemUptime })
    }

    nonisolated static func sleepUntilTimeout(_ seconds: TimeInterval) async throws {
        try await Task.sleep(nanoseconds: UInt64(min(seconds, 9_000_000_000) * 1_000_000_000))
    }

    nonisolated static func fetchImage(_ url: URL) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        return data
    }

    init(now: @escaping @MainActor () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         sleep: @escaping Sleep = CastPresenter.sleepUntilTimeout,
         loadImage: @escaping LoadImage = CastPresenter.fetchImage) {
        self.now = now
        self.sleep = sleep
        self.imageLoader = loadImage
    }

    /// Presents a request or updates an existing instance on this host.
    ///
    /// **简体中文** 在当前宿主展示新浮层或更新已有实例。
    ///
    /// **繁體中文** 在目前宿主呈現新浮層或更新現有實例。
    ///
    /// - Parameters:
    ///   - request: The component, model, and options to present.
    ///     **简** 要展示的组件、模型和选项。
    ///     **繁** 要呈現的元件、模型與選項。
    ///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
    ///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
    ///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
    /// - Returns: The new or reused handle, or a `CastError` if the host, presentation policy, or generator prevents presentation.
    ///   **简** 新建或复用的句柄。宿主不可用、禁止新建或缺少生成器时返回 `CastError`。
    ///   **繁** 新建或沿用的控制代碼。宿主無法使用、禁止新增或缺少產生器時回傳 `CastError`。
    @discardableResult
    public func show<Model>(_ request: CastPresentation<Model>, id: String? = nil) -> CastResult {
        guard isHostActive else { return .failure(.unavailableHost) }
        let existing = id.flatMap { entry(id: $0, kind: request.kind) }
        guard allowsNewPresentations || existing != nil else { return .failure(.presentationsDisabled) }
        let inline = request.renderer.map { renderer in
            { @MainActor (source: CastModelValue) -> CastBoundCard? in
                guard let model = source.value as? Model else { return nil }
                return renderer.bind(model)
            }
        }
        let source = CastModelValue(request.model)
        return resolve(source, kind: request.kind, id: id, inline: inline, accessory: request.accessoryBuilder).flatMap { rendering in
            // Matching and projection run application code, which can close the originating host.
            guard isHostActive else { return .failure(.unavailableHost) }
            guard allowsNewPresentations || id.flatMap({ entry(id: $0, kind: request.kind) }) != nil else {
                return .failure(.presentationsDisabled)
            }
            return .success(present(request.replacingModel(rendering), id: id))
        }
    }

    /// Presents a request using a custom card in place of registered generators.
    ///
    /// **简体中文** 使用本次指定的整张卡片展示浮层，跳过已注册的生成器。
    ///
    /// **繁體中文** 使用本次指定的整張卡片呈現浮層，略過已註冊的產生器。
    ///
    /// - Parameters:
    ///   - request: The component, model, and options to present.
    ///     **简** 要展示的组件、模型和选项。
    ///     **繁** 要呈現的元件、模型與選項。
    ///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
    ///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
    ///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
    ///   - card: A builder for the entire card that receives the model and context.
    ///     **简** 根据模型和上下文构建整张卡片的闭包。
    ///     **繁** 依模型與上下文建構整張卡片的閉包。
    /// - Returns: A handle on success, or a `CastError` explaining why the request failed.
    ///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
    ///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
    @discardableResult
    public func show<Model, Card: View>(_ request: CastPresentation<Model>, id: String? = nil,
                                        @ViewBuilder card: @escaping @MainActor (Model, CastContext) -> Card) -> CastResult {
        show(request.card(card), id: id)
    }

    /// Presents a request with an accessory while retaining the card builder.
    ///
    /// **简体中文** 展示带附加视图的浮层，保留原有卡片生成器。
    ///
    /// **繁體中文** 呈現帶有附加檢視的浮層，保留原有卡片產生器。
    ///
    /// - Parameters:
    ///   - request: The component, model, and options to present.
    ///     **简** 要展示的组件、模型和选项。
    ///     **繁** 要呈現的元件、模型與選項。
    ///   - id: A business ID for updating a presentation of the same kind on this host. Pass `nil` to create a new instance.
    ///     **简** 用于更新本宿主内同类浮层的业务 ID。传入 `nil` 会新建实例。
    ///     **繁** 用於更新此宿主內同類浮層的業務 ID。傳入 `nil` 會建立新實例。
    ///   - accessory: A builder for the view that built-in cards place between content and actions.
    ///     **简** 构建附加视图的闭包。内置卡片将该视图放在内容区和操作区之间。
    ///     **繁** 建構附加檢視的閉包。內建卡片將此檢視放在內容區與操作區之間。
    /// - Returns: A handle on success, or a `CastError` explaining why the request failed.
    ///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
    ///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
    @discardableResult
    public func show<Model, Accessory: View>(_ request: CastPresentation<Model>, id: String? = nil,
                                             @ViewBuilder accessory: @escaping @MainActor (CastContext) -> Accessory) -> CastResult {
        show(request.accessory(accessory), id: id)
    }

    private func resolve(_ source: CastModelValue, kind: CastKind, id: String?,
                         inline: (@MainActor (CastModelValue) -> CastBoundCard?)?,
                         accessory: (@MainActor (CastContext) -> AnyView)?) -> Result<CastRendering, CastError> {
        func match(_ value: CastModelValue) -> CastConfiguration.Match? {
            configuration.match(kind, value, id: id)
                ?? Self.defaultConfiguration.match(kind, value, id: id)
                ?? CastConfiguration.builtIn.match(kind, value, id: id)
        }
        var content = source.value as? CastContent
        let card: CastBoundCard
        if let inline {
            guard let bound = inline(source) else { return .failure(.modelTypeMismatch) }
            card = bound
        } else {
            switch match(source) {
            case .card(let generated): card = generated
            case .content(let projected):
                content = projected
                guard case .card(let generated) = match(CastModelValue(projected)) else {
                    return .failure(.missingGenerator(kind, String(reflecting: CastContent.self)))
                }
                card = generated
            case nil: return .failure(.missingGenerator(kind, source.name))
            }
        }
        return .success(CastRendering(source: source, content: content, card: card, inline: inline, accessory: accessory))
    }

    private func present(_ presentation: CastPresentation<CastRendering>, id: String?) -> CastHandle {
        if let id, let existing = entry(id: id, kind: presentation.kind) {
            let moved = existing.presentation.kind == .capsule && existing.presentation.options.position != presentation.options.position
            let oldPosition = existing.presentation.options.position
            let oldURL = existing.content?.iconURL
            existing.countdown?.cancel()
            existing.countdownProgress = nil
            let onDismiss = presentation.options.onDismiss ?? existing.presentation.options.onDismiss
            existing.presentation = presentation
            existing.presentation.options.onDismiss = onDismiss
            if moved {
                existing.visible = false
                promote(at: oldPosition)
                placeCapsule(existing)
            }
            if moved {
                startWork(existing)
            } else if existing.visible {
                scheduleTimeout(existing)
                if oldURL != presentation.model.content?.iconURL { loadIcon(existing) }
            }
            publishVisibleEntries()
            return existing.handle
        }
        let item = CastEntry(presentation, id: id, owner: self)
        item.visible = false
        if presentation.kind == .sheet {
            item.sheetParent = entries.last { $0.presentation.kind == .sheet }
        }
        entries.append(item)
        if presentation.kind == .capsule {
            placeCapsule(item)
        } else {
            item.visible = true
        }
        startWork(item)
        publishVisibleEntries()
        Self.diagnostics?("Show " + String(describing: presentation.kind))
        return item.handle
    }

    /// Opens a sheet only if this host has no sheet with the given ID.
    ///
    /// **简体中文** 仅当当前宿主没有同 ID 的操作面板时才打开新面板。
    ///
    /// **繁體中文** 僅當目前宿主沒有相同 ID 的操作面板時才開啟新面板。
    ///
    /// - Parameters:
    ///   - id: The business ID of the sheet.
    ///     **简** 操作面板的业务 ID。
    ///     **繁** 操作面板的業務 ID。
    ///   - onExists: An optional callback that receives the existing handle without rebuilding the sheet.
    ///     **简** 面板已存在时接收原句柄的可选回调，此时不会重建面板。
    ///     **繁** 面板已存在時接收原控制代碼的選用回呼，此時不會重建面板。
    ///   - content: A request builder called only when the host can open a new sheet.
    ///     **简** 仅在宿主可打开新面板时调用的请求构建器。
    ///     **繁** 僅在宿主可開啟新面板時呼叫的請求建構器。
    /// - Returns: A handle on success, or a `CastError` explaining why the request failed.
    ///   **简** 成功时返回句柄，失败时返回说明原因的 `CastError`。
    ///   **繁** 成功時回傳控制代碼，失敗時回傳說明原因的 `CastError`。
    /// - Precondition: `content` must return a request of kind `.sheet`.
    ///   **简** `content` 必须返回 `.sheet` 类型的请求。
    ///   **繁** `content` 必須回傳 `.sheet` 類型的請求。
    @discardableResult
    public func openSheet<Model>(id: String, onExists: ((CastHandle) -> Void)? = nil,
                                 content: () -> CastPresentation<Model>) -> CastResult {
        if let existing = find(id: id, kind: .sheet) {
            AppContext.withPresenter(self) { onExists?(existing) }
            return .success(existing)
        }
        guard isHostActive else { return .failure(.unavailableHost) }
        guard allowsNewPresentations else { return .failure(.presentationsDisabled) }
        let request = AppContext.withPresenter(self, perform: content)
        precondition(request.kind == .sheet, "openSheet requires a sheet presentation")
        return show(request, id: id)
    }

    /// Lists capsules at a position in presentation order.
    ///
    /// **简体中文** 按展示顺序列出指定位置的胶囊。
    ///
    /// **繁體中文** 依呈現順序列出指定位置的膠囊。
    ///
    /// - Parameter position: The position to inspect.
    ///   **简** 要查询的位置。
    ///   **繁** 要查詢的位置。
    /// - Returns: The visible capsule's handle, if any, followed by the queued handles.
    ///   **简** 可见胶囊的句柄排在最前，其后是排队中的句柄。
    ///   **繁** 可見膠囊的控制代碼排在最前，其後是排隊中的控制代碼。
    public func capsules(at position: CastPosition) -> [CastHandle] {
        let items = entries.filter { $0.presentation.kind == .capsule && $0.presentation.options.position == position }
        return (items.filter(\.visible) + items.filter { !$0.visible }).map(\.handle)
    }

    func layout(for entry: CastEntry) -> CastValues<CastLayout> {
        let kind = entry.presentation.kind
        return CastValues(instance: entry.presentation.options.layout, host: configuration[layout: kind],
                          application: Self.defaultConfiguration[layout: kind])
    }

    func nativeStyle(for entry: CastEntry) -> CastValues<CastNativeStyle> {
        let kind = entry.presentation.kind
        return CastValues(instance: entry.presentation.options.nativeStyle, host: configuration[native: kind],
                          application: Self.defaultConfiguration[native: kind])
    }

    private func placeCapsule(_ item: CastEntry) {
        let occupied = entries.first { $0 !== item && $0.visible && $0.presentation.kind == .capsule && $0.presentation.options.position == item.presentation.options.position }
        item.visible = occupied == nil || !item.presentation.options.queued
        if item.visible, let occupied {
            item.visualID = occupied.visualID
            remove(occupied.id, promoteNext: false)
        }
    }

    /// Looks up a presentation on this host, including queued capsules.
    ///
    /// **简体中文** 在当前宿主中查找浮层，包括排队中的胶囊。
    ///
    /// **繁體中文** 在目前宿主中查找浮層，包含排隊中的膠囊。
    ///
    /// - Parameters:
    ///   - id: The business ID to match.
    ///     **简** 要查找的业务 ID。
    ///     **繁** 要查找的業務 ID。
    ///   - kind: The component kind to match.
    ///     **简** 要查找的组件类型。
    ///     **繁** 要查找的元件種類。
    /// - Returns: The matching handle, or `nil` if no instance matches.
    ///   **简** 匹配的句柄，找不到时返回 `nil`。
    ///   **繁** 符合條件的控制代碼，找不到時回傳 `nil`。
    public func find(id: String, kind: CastKind) -> CastHandle? { entry(id: id, kind: kind)?.handle }

    /// Dismisses the matching presentation on this host, if one exists.
    ///
    /// **简体中文** 关闭当前宿主中匹配的浮层，找不到时不执行操作。
    ///
    /// **繁體中文** 關閉目前宿主中符合條件的浮層，找不到時不執行操作。
    ///
    /// - Parameters:
    ///   - id: The business ID to match.
    ///     **简** 要查找的业务 ID。
    ///     **繁** 要查找的業務 ID。
    ///   - kind: The component kind to match.
    ///     **简** 要查找的组件类型。
    ///     **繁** 要查找的元件種類。
    public func dismiss(id: String, kind: CastKind) { find(id: id, kind: kind)?.dismiss() }

    func entry(id: String, kind: CastKind) -> CastEntry? {
        entries.first { $0.businessID == id && $0.presentation.kind == kind }
    }

    func update<Model>(_ token: UUID, _ model: Model, restartTimeout: Bool = false,
                       replacing: Bool = true) -> Result<Void, CastError> {
        guard let item = entries.first(where: { $0.id == token }) else { return .failure(.expiredHandle) }
        let previous = item.presentation.model
        let resolved = resolve(CastModelValue(model), kind: item.presentation.kind, id: item.businessID,
                               inline: previous.inline, accessory: previous.accessory)
        return resolved.flatMap { rendering in
            guard entries.contains(where: { $0 === item }) else { return .failure(.expiredHandle) }
            item.presentation.model = rendering
            if replacing {
                item.countdown?.cancel()
                item.countdownProgress = nil
            }
            if item.visible {
                if restartTimeout || duration(for: item, content: rendering.content) != duration(for: item, content: previous.content) {
                    scheduleTimeout(item)
                }
                if rendering.content?.iconURL != previous.content?.iconURL { loadIcon(item) }
            }
            publishVisibleEntries()
            return .success(())
        }
    }

    private func startWork(_ item: CastEntry) {
        item.cancelWork()
        guard item.visible, entries.contains(where: { $0 === item }) else { return }
        scheduleTimeout(item)
        loadIcon(item)
    }

    func drag(_ item: CastEntry, active: Bool, reboundDuration: TimeInterval = 0) {
        guard item.visible, entries.contains(where: { $0 === item }), active != item.dragging else { return }
        item.dragging = active
        scheduleTimeout(item, after: reboundDuration)
    }

    private func duration(for item: CastEntry, content: CastContent?) -> CastDuration {
        let options = item.presentation.options.duration
        if options != .automatic { return options }
        if let duration = content?.duration, duration != .automatic { return duration }
        return layout(for: item)[\.defaultDuration] ?? .automatic
    }

    private func scheduleTimeout(_ item: CastEntry, after delay: TimeInterval = 0) {
        item.timeout?.cancel()
        item.timeout = nil
        guard !item.dragging else { return }
        let seconds: TimeInterval
        switch duration(for: item, content: item.content) {
        case .automatic:
            switch item.presentation.kind {
            case .toast: seconds = 10
            case .capsule: seconds = 3
            case .alert, .sheet: return
            }
        case .seconds(let value): seconds = value
        case .persistent: return
        }
        guard seconds.isFinite else { return }
        let deadline = now() + max(0, seconds) + max(0, delay)
        item.timeout = Task { [weak item, sleep, now] in
            do { try await sleep(max(0, deadline - now())) } catch { return }
            guard !Task.isCancelled else { return }
            item?.handle.dismiss()
        }
    }

    private func loadIcon(_ item: CastEntry) {
        item.imageLoad?.cancel()
        item.image = nil
        guard let url = item.content?.iconURL else { return }
        item.imageLoad = Task { [weak item, imageLoader] in
            guard let data = try? await imageLoader(url), !Task.isCancelled, let item else { return }
            #if os(macOS)
            item.image = NSImage(data: data).map { Image(nsImage: $0) }
            #else
            item.image = UIImage(data: data).map { Image(uiImage: $0) }
            #endif
        }
    }

    func startCountdown(_ token: UUID, seconds: TimeInterval, onTick: (@MainActor (TimeInterval) -> Void)?,
                        completion: @escaping @MainActor () -> Void) {
        guard let item = entries.first(where: { $0.id == token && $0.visible }) else { return }
        item.countdown?.cancel()
        guard seconds.isFinite, seconds > 0 else {
            item.countdownProgress = nil
            return
        }
        item.countdownProgress = 1
        let deadline = now() + seconds
        item.countdown = Task { [weak item, sleep, now] in
            var remaining = seconds
            while remaining > 0 {
                let step = min(0.1, remaining)
                do { try await sleep(step) } catch { return }
                guard !Task.isCancelled, let item else { return }
                remaining = max(0, deadline - now())
                item.countdownProgress = remaining / seconds
                if let host = item.handle.owner { AppContext.withPresenter(host) { onTick?(remaining) } }
                guard !Task.isCancelled else { return }
            }
            if let host = item?.handle.owner { AppContext.withPresenter(host, perform: completion) }
        }
    }

    func remove(_ token: UUID, promoteNext: Bool = true) {
        guard let item = entries.first(where: { $0.id == token }) else { return }
        if item.presentation.kind == .sheet {
            finish([item])
            return
        }
        entries.removeAll { $0 === item }
        item.cancelWork()
        if promoteNext, item.visible, item.presentation.kind == .capsule {
            promote(at: item.presentation.options.position)
        }
        publishVisibleEntries()
        Self.diagnostics?("Dismiss " + String(describing: item.presentation.kind))
        AppContext.withPresenter(self) { item.presentation.options.onDismiss?() }
    }

    private func finish(_ selected: [CastEntry]) {
        guard !selected.isEmpty else { return }
        let candidates = presentationOverlay?.entries ?? entries
        let roots = selected.filter { $0.presentation.kind == .sheet }
        let rootIDs = Set(roots.map(\.id))
        let sheets = candidates.filter { entry in
            entry.presentation.kind == .sheet &&
                (rootIDs.contains(entry.id) || roots.contains(where: { entry.isSheetDescendant(of: $0) }))
        }
        let sheetIDs = Set(sheets.map(\.id))
        let removalOrder = selected.filter { !sheetIDs.contains($0.id) } + sheets.reversed()
        var owners: [CastPresenter] = []
        var removed: [(CastEntry, CastPresenter)] = []
        // Detach the whole subtree before invoking any callbacks, which can open new sheets.
        for item in removalOrder {
            guard let owner = item.handle.owner, let index = owner.entries.firstIndex(where: { $0 === item }) else { continue }
            owner.entries.remove(at: index)
            item.cancelWork()
            removed.append((item, owner))
            if !owners.contains(where: { $0 === owner }) { owners.append(owner) }
        }
        owners.forEach { $0.publishVisibleEntries() }
        for (item, owner) in removed {
            Self.diagnostics?("Dismiss " + String(describing: item.presentation.kind))
            AppContext.withPresenter(owner) { item.presentation.options.onDismiss?() }
        }
    }

    private func promote(at position: CastPosition) {
        let group = entries.filter { $0.presentation.kind == .capsule && $0.presentation.options.position == position }
        guard !group.contains(where: { $0.visible }), let next = group.first else { return }
        let model = next.presentation.model
        // A queued item uses the current host rules when its turn arrives. Keep its last valid
        // registration if the application withdrew the rule after accepting the request.
        if case .success(let current) = resolve(model.source, kind: .capsule, id: next.businessID,
                                                inline: model.inline, accessory: model.accessory) {
            next.presentation.model = current
        }
        guard entries.contains(where: { $0 === next }) else { return }
        next.visible = true
        startWork(next)
    }

    private func publishVisibleEntries() {
        visibleEntries = entries.filter(\.visible)
    }

    func inheritEnvironment(_ values: EnvironmentValues) {
        guard isHostActive else { return }
        let environment = viewEnvironment ?? CastHostEnvironment()
        viewEnvironment = environment
        environment.inherit(values)
    }

    func setHostActive(_ active: Bool) {
        isHostActive = active
        if !active {
            dismissAll()
            viewEnvironment = nil
        }
    }

    func backgroundTapped() {
        let top = entries.last { $0.presentation.kind == .alert }
            ?? entries.last { $0.presentation.kind == .sheet }
        top?.backgroundTapped()
    }

    /// Dismisses all presentations on this host, including queued capsules and descendant sheets.
    ///
    /// **简体中文** 关闭当前宿主的全部浮层，包括排队中的胶囊和嵌套的子面板。
    ///
    /// **繁體中文** 關閉目前宿主的所有浮層，包含排隊中的膠囊與巢狀子面板。
    public func dismissAll() {
        finish(entries)
    }
}
