#if os(iOS)
import SwiftUI
import UIKit

/// Bind the SwiftUI host to the scene containing its view, including during window moves.
struct CastSceneAnchor: UIViewRepresentable {
    let presenter: CastPresenter

    func makeUIView(context: Context) -> Anchor {
        let anchor = Anchor()
        anchor.isUserInteractionEnabled = false
        anchor.accessibilityElementsHidden = true
        return anchor
    }

    func updateUIView(_ anchor: Anchor, context: Context) {
        anchor.setPresenter(presenter)
    }

    static func dismantleUIView(_ anchor: Anchor, coordinator: ()) {
        anchor.setPresenter(nil)
    }

    final class Anchor: UIView {
        private weak var requestedPresenter: CastPresenter?
        private weak var presenter: CastPresenter?
        private weak var overlay: CastOverlay?
        private var updatePending = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            updateAfterLayout()
        }

        func setPresenter(_ presenter: CastPresenter?) {
            requestedPresenter = presenter
            updateAfterLayout()
        }

        private func updateAfterLayout() {
            guard !updatePending else { return }
            updatePending = true
            // Reparenting can temporarily detach the view. Resolve the final scene after SwiftUI
            // finishes the update, before publishing any pending cards to its overlay.
            Task { @MainActor in
                updatePending = false
                bind()
            }
        }

        private func bind() {
            let next = requestedPresenter
            let destination = next == nil ? nil : window?.windowScene.flatMap { AppContext.overlay(in: $0) }
            guard destination !== overlay || next !== presenter else { return }
            if let presenter { overlay?.remove(presenter) }
            presenter = next
            overlay = destination
            if let next { destination?.add(next) }
        }
    }
}
#endif
