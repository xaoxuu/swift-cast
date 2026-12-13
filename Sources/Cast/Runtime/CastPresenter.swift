import Combine
import SwiftUI

@MainActor
public final class CastPresenter: ObservableObject {
    weak var presentationOverlay: CastOverlay?
    private(set) var viewEnvironment: CastHostEnvironment?
    typealias Sleep = @Sendable (TimeInterval) async throws -> Void
    typealias LoadImage = @Sendable (URL) async throws -> Data
    private(set) var entries: [CastEntry] = []
    @Published private(set) var visibleEntries: [CastEntry] = []
    public static var defaultConfiguration = CastConfiguration()
    public static var diagnostics: (@MainActor (String) -> Void)?
    @Published public var configuration = CastConfiguration()
    /// Existing entries can still finish while new presentations are suspended.
    public var allowsNewPresentations = true
    private var isHostActive = true
    var canCreateEntries: Bool { isHostActive && allowsNewPresentations }
    private let now: @MainActor () -> TimeInterval
    private let sleep: Sleep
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

    @discardableResult
    public func show<Model, Card: View>(_ request: CastPresentation<Model>, id: String? = nil,
                                        @ViewBuilder card: @escaping @MainActor (Model, CastContext) -> Card) -> CastResult {
        show(request.card(card), id: id)
    }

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

    /// Runs the builder only when this host opens a new sheet with the given id.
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

    public func find(id: String, kind: CastKind) -> CastHandle? { entry(id: id, kind: kind)?.handle }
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

    public func dismissAll() {
        finish(entries)
    }
}
