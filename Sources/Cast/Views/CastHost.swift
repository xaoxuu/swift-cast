import SwiftUI

/// The scope in which a SwiftUI host presents its overlays.
///
/// **简体中文** SwiftUI 宿主展示浮层的范围。
///
/// **繁體中文** SwiftUI 宿主呈現浮層的範圍。
public enum CastHostPlacement: Sendable {
    /// Window-level placement for presenting above navigation in the originating window.
    ///
    /// **简体中文** 在发起窗口的导航界面上方展示浮层。
    ///
    /// **繁體中文** 在發起視窗的導覽介面上方呈現浮層。
    case window

    /// Placement within this host's view, with native sheets presented from the local host.
    ///
    /// **简体中文** 将浮层限制在当前宿主视图内，原生面板由本地宿主发起展示。
    ///
    /// **繁體中文** 將浮層限制在目前宿主檢視內，原生面板由此宿主呈現。
    case local
}

/// A SwiftUI container that supplies a presenter for its lifetime.
///
/// Place it at the window root to share a presenter across destinations.
///
/// **简体中文** 为其内容提供展示器的 SwiftUI 容器。放在窗口根部可让多个页面共用展示器。
///
/// **繁體中文** 為其內容提供呈現器的 SwiftUI 容器。放在視窗根部可讓多個頁面共用呈現器。
@MainActor
public struct CastHost<Content: View>: View {
    @State private var presenter: CastPresenter?
    @StateObject private var localOverlay = CastOverlay()
    @Environment(\.castOverlay) private var enclosingOverlay
    private let placement: CastHostPlacement
    private let content: (CastPresenter) -> Content

    /// Creates a host with window placement and passes its presenter to the content.
    ///
    /// **简体中文** 创建使用窗口级展示的宿主，并将展示器传给内容视图。
    ///
    /// **繁體中文** 建立在視窗層級呈現的宿主，並將呈現器傳給內容檢視。
    ///
    /// - Parameter content: A view builder that receives the host's presenter.
    ///   **简** 接收宿主展示器的视图构建器。
    ///   **繁** 接收宿主呈現器的檢視建構器。
    public init(@ViewBuilder content: @escaping (CastPresenter) -> Content) {
        self.init(placement: .window, content: content)
    }

    /// Creates a host with a specified presentation scope.
    ///
    /// **简体中文** 创建具有指定展示范围的宿主。
    ///
    /// **繁體中文** 建立具有指定呈現範圍的宿主。
    ///
    /// - Parameters:
    ///   - placement: Use `.window` for window placement or `.local` to present from this view.
    ///     **简** 使用 `.window` 在窗口层级展示，或使用 `.local` 从当前视图展示。
    ///     **繁** 使用 `.window` 在視窗層級呈現，或使用 `.local` 從目前檢視呈現。
    ///   - content: A view builder that receives the host's presenter.
    ///     **简** 接收宿主展示器的视图构建器。
    ///     **繁** 接收宿主呈現器的檢視建構器。
    public init(placement: CastHostPlacement, @ViewBuilder content: @escaping (CastPresenter) -> Content) {
        self.placement = placement
        self.content = content
    }

    private var viewOverlay: CastOverlay? {
        if placement == .local { return localOverlay }
        #if os(iOS)
        return nil // The view's UIWindowScene owns the render surface.
        #else
        return enclosingOverlay ?? localOverlay
        #endif
    }

    /// The hosted content that activates its presenter on appearance and dismisses its presentations on disappearance.
    ///
    /// **简体中文** 宿主内容视图，出现时启用展示器，消失时关闭所属浮层。
    ///
    /// **繁體中文** 宿主內容檢視，出現時啟用呈現器，消失時關閉所屬浮層。
    public var body: some View {
        ZStack {
            if let presenter {
                if let overlay = viewOverlay, overlay === localOverlay {
                    CastOverlayRoot(overlay: overlay, content: content(presenter))
                        .environment(\.castOverlay, overlay)
                } else {
                    content(presenter)
                        .transformEnvironment(\.self) { presenter.inheritEnvironment($0) }
                        #if os(iOS)
                        .background { CastSceneAnchor(presenter: presenter) }
                        #endif
                }
            }
        }
        .onAppear {
            let host = presenter ?? CastPresenter()
            AppContext.hosts.add(host)
            viewOverlay?.add(host)
            if presenter == nil { presenter = host }
        }
        .onDisappear {
            guard let presenter else { return }
            presenter.setHostActive(false)
            viewOverlay?.remove(presenter)
            AppContext.hosts.remove(presenter)
            #if !os(iOS)
            if AppContext.workspace === presenter { AppContext.workspace = nil }
            #endif
            // The page keeps its SwiftUI state. Its next onAppear already sees the new session.
            self.presenter = CastPresenter()
        }
    }
}

private struct CastOverlayKey: EnvironmentKey {
    static let defaultValue: CastOverlay? = nil
}

private extension EnvironmentValues {
    var castOverlay: CastOverlay? {
        get { self[CastOverlayKey.self] }
        set { self[CastOverlayKey.self] = newValue }
    }
}

private struct CastOverlayRoot<Content: View>: View {
    @ObservedObject var overlay: CastOverlay
    let content: Content

    var body: some View {
        CastPresentationRoot(overlay: overlay, slot: overlay.sheets) { content }
    }
}
