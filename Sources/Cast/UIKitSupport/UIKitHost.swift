#if os(iOS)
import Combine
import SwiftUI
import UIKit

/// A UIKit scene, view, or view controller that identifies the window scene for Cast shortcuts.
///
/// Assign a `UIWindowScene` directly to `AppContext.workspace`, or pass a `UIView` attached to a window.
/// For a `UIViewController`, Cast uses the window of its loaded view without forcing the view to load.
///
/// **简体中文** 用于确定 Cast 快捷调用所属窗口场景的 UIKit 场景、视图或视图控制器。
/// 可将 `UIWindowScene` 或已加入窗口的 `UIView` 赋给 `AppContext.workspace`。
/// 传入 `UIViewController` 时，Cast 通过已加载视图所在的窗口确定场景，不会触发视图加载。
///
/// **繁體中文** 用於判定 Cast 快捷呼叫所屬視窗場景的 UIKit 場景、檢視或檢視控制器。
/// 可將 `UIWindowScene` 或已加入視窗的 `UIView` 指派給 `AppContext.workspace`。
/// 傳入 `UIViewController` 時，Cast 透過已載入檢視所在的視窗判定場景，不會觸發檢視載入。
public protocol Workspace {}

/// A window scene that Cast can select directly for shortcuts.
///
/// **简体中文** Cast 快捷调用可直接选择的窗口场景。
///
/// **繁體中文** Cast 快捷呼叫可直接選擇的視窗場景。
extension UIWindowScene: Workspace {}

/// A view whose window identifies the scene for Cast shortcuts.
///
/// **简体中文** 通过所属窗口为 Cast 快捷调用指定场景的视图。
///
/// **繁體中文** 透過所屬視窗為 Cast 快捷呼叫指定場景的檢視。
extension UIView: Workspace {}

/// A controller whose loaded view identifies the scene for Cast shortcuts.
///
/// **简体中文** 通过已加载视图所在的窗口为 Cast 快捷调用指定场景的控制器。
///
/// **繁體中文** 透過已載入檢視所在的視窗為 Cast 快捷呼叫指定場景的控制器。
extension UIViewController: Workspace {}

/// Scene selection and presenter lookup for UIKit windows.
///
/// **简体中文** 用于选择 UIKit 窗口场景和查找展示器的接口。
///
/// **繁體中文** 用於選擇 UIKit 視窗場景與查找呈現器的介面。
extension AppContext {
    private static weak var selectedScene: UIWindowScene?
    private static var windows: [ObjectIdentifier: CastSceneWindow] = [:]

    /// The scene for shortcuts outside a presenter scope.
    ///
    /// Assign a scene, view, or controller, or use `nil` to select the sole active foreground scene automatically.
    ///
    /// **简体中文** 未指定展示器时快捷调用使用的场景。可传入场景、视图或控制器，设为 `nil` 时自动选择唯一的活跃前台场景。
    ///
    /// **繁體中文** 未指定呈現器時快捷呼叫使用的場景。可傳入場景、檢視或控制器，設為 `nil` 時自動選擇唯一的作用中前景場景。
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

    /// Returns the overlay presenter for a window scene.
    ///
    /// **简体中文** 获取窗口场景对应的浮层展示器。
    ///
    /// **繁體中文** 取得視窗場景對應的浮層呈現器。
    ///
    /// - Parameter scene: The scene that initiated the presentation.
    ///   **简** 发起展示的场景。
    ///   **繁** 發起呈現的場景。
    /// - Returns: The scene's shared presenter, or an inactive presenter if the scene is unattached.
    ///   **简** 该场景共享的展示器。场景尚未连接时返回未激活的展示器。
    ///   **繁** 該場景共用的呈現器。場景尚未連接時回傳未啟用的呈現器。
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
