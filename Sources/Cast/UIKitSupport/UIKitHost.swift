#if os(iOS)
import Combine
import SwiftUI
import UIKit

public protocol Workspace {}
extension UIWindowScene: Workspace {}
extension UIView: Workspace {}
extension UIViewController: Workspace {}

extension AppContext {
    private static weak var selectedScene: UIWindowScene?
    private static var windows: [ObjectIdentifier: CastSceneWindow] = [:]

    /// Choose the scene for component shortcuts. A single foreground scene is selected automatically.
    public static var workspace: Workspace? {
        get { selectedScene ?? foregroundScene }
        set {
            switch newValue {
            case let scene as UIWindowScene: selectedScene = scene
            case let window as UIWindow: selectedScene = window.windowScene
            case let view as UIView: selectedScene = view.window?.windowScene
            case let controller as UIViewController: selectedScene = controller.viewIfLoaded?.window?.windowScene
            default: selectedScene = nil
            }
        }
    }

    private static var foregroundScene: UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
        return scenes.count == 1 ? scenes.first : nil
    }

    static var current: CastPresenter? {
        if let scopedPresenter { return scopedPresenter }
        return (selectedScene ?? foregroundScene).map { presenter(in: $0) }
    }

    /// Use the presenter's handle for updates, including callbacks that outlive the initiating event.
    public static func presenter(in scene: UIWindowScene) -> CastPresenter {
        if let window = overlayWindow(in: scene) { return window.presenter }
        let inactive = CastPresenter()
        inactive.setHostActive(false)
        return inactive
    }

    static func overlay(in scene: UIWindowScene) -> CastOverlay? {
        overlayWindow(in: scene)?.overlay
    }

    private static func overlayWindow(in scene: UIWindowScene) -> CastSceneWindow? {
        let key = ObjectIdentifier(scene)
        if let window = windows[key] { return window }
        guard scene.activationState != .unattached else { return nil }
        let window = CastSceneWindow(windowScene: scene)
        windows[key] = window
        hosts.add(window.presenter)
        return window
    }

    fileprivate static func disconnect(_ scene: UIWindowScene) {
        let key = ObjectIdentifier(scene)
        guard let window = windows[key] else { return }
        window.overlay.disconnect()
        hosts.remove(window.presenter)
        windows.removeValue(forKey: key)
        if selectedScene === scene { selectedScene = nil }
    }
}

/// Nonmodal cards report their actual bounds so empty space reaches the application window.
struct CastHitRegions: PreferenceKey {
    static var defaultValue: [UUID: CGRect] { [:] }
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

private struct SceneLayer: View {
    let overlay: CastOverlay
    let updateRegions: ([UUID: CGRect]) -> Void

    var body: some View {
        CastPresentationRoot(overlay: overlay, slot: overlay.sheets) { Color.clear }
            .onPreferenceChange(CastHitRegions.self, perform: updateRegions)
    }
}

private final class CastSceneWindow: UIWindow {
    let presenter = CastPresenter()
    let overlay: CastOverlay
    private var regions: [UUID: CGRect] = [:]
    private var observation: AnyCancellable?
    private var sheetObservation: AnyCancellable?
    private weak var previousKeyWindow: UIWindow?
    private var modal = false
    override var canBecomeKey: Bool { modal }

    override init(windowScene: UIWindowScene) {
        overlay = CastOverlay(presenter)
        super.init(windowScene: windowScene)
        windowLevel = .normal + 1
        backgroundColor = .clear
        let controller = UIHostingController(rootView: SceneLayer(overlay: overlay) { [weak self] in
            self?.regions = $0
        })
        controller.view.backgroundColor = .clear
        rootViewController = controller
        observation = overlay.$entries.sink { [weak self] in self?.updateWindow(for: $0) }
        sheetObservation = overlay.sheets.$presented.sink { [weak self] session in
            guard let self else { return }
            updateWindow(for: overlay.entries, nativePresented: session != nil)
        }
        // Mount the empty, pass-through overlay as soon as its scene asks for a presenter.
        // Its first item can then enter the same laid-out host as every subsequent item.
        isHidden = false
        NotificationCenter.default.addObserver(self, selector: #selector(disconnected),
                                               name: UIScene.didDisconnectNotification, object: windowScene)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    @objc private func disconnected(_ notification: Notification) {
        if let scene = notification.object as? UIWindowScene { AppContext.disconnect(scene) }
    }

    private func updateWindow(for entries: [CastEntry], nativePresented: Bool? = nil) {
        let needsKey = (nativePresented ?? (overlay.sheets.presented != nil)) ||
            entries.contains { $0.presentation.kind == .alert || $0.presentation.kind == .sheet }
        let wasModal = modal
        modal = needsKey
        if needsKey && !wasModal {
            previousKeyWindow = windowScene?.windows.first(where: { $0.isKeyWindow })
            makeKeyAndVisible()
        } else if wasModal && !needsKey {
            if isKeyWindow { previousKeyWindow?.makeKey() }
            previousKeyWindow = nil
        }
        rootViewController?.view.accessibilityViewIsModal = needsKey
        rootViewController?.view.accessibilityElementsHidden = entries.isEmpty && !needsKey
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard super.point(inside: point, with: event) else { return false }
        if overlay.sheets.presented != nil { return true }
        return overlay.entries.contains { entry in
            switch entry.presentation.kind {
            case .alert, .sheet: return true
            case .toast, .capsule: return entry.acceptsCardTouches && regions[entry.id]?.contains(point) == true
            }
        }
    }
}
#endif
