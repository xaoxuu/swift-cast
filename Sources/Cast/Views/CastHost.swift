import SwiftUI

public enum CastHostPlacement: Sendable {
    /// Present above navigation in the originating window.
    case window
    /// Draw cards and alerts in this view. A sheet presents natively from the local host.
    case local
}

/// Place at the window root and pass the presenter to destinations that share its lifetime.
@MainActor
public struct CastHost<Content: View>: View {
    @State private var presenter: CastPresenter?
    @StateObject private var localOverlay = CastOverlay()
    @Environment(\.castOverlay) private var enclosingOverlay
    private let placement: CastHostPlacement
    private let content: (CastPresenter) -> Content

    public init(@ViewBuilder content: @escaping (CastPresenter) -> Content) {
        self.init(placement: .window, content: content)
    }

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
