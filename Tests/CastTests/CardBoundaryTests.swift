#if os(iOS)
import SwiftUI
import XCTest
@testable import Cast

@MainActor
final class CardBoundaryTests: XCTestCase {
    func testNativeCardsClipOverflowAtTheirSurfaceInsteadOfTheirContentInsets() async throws {
        for kind in [CastKind.capsule, .toast, .alert] {
            let presenter = CastPresenter()
            let controller = UIHostingController(rootView: CastLayer(overlay: CastOverlay(presenter)).background(Color.black))
            let window = mountedCastWindow(controller)
            defer { window.isHidden = true }

            // The accessory paints beyond its layout bounds, like a system glass button's edge.
            // Insets reserve layout space; only the assembled card should clip that painting.
            var request = CastPresentation(kind, CastContent())
            request.model.duration = .persistent
            request.options.nativeStyle.material = .solid(.red)
            request.options.nativeStyle.cornerRadius = 0
            request.options.nativeStyle.contentInsets = EdgeInsets(top: 32, leading: 32, bottom: 32, trailing: 32)
            request.options.layout.entranceDuration = 0
            request.options.layout.updateDuration = 0
            for paintedHeight: CGFloat in [80, 140] {
                _ = try presenter.show(request, id: "overflow", accessory: { _ in
                    Color.green.frame(width: 40, height: paintedHeight).frame(height: 24)
                }).get()
                try await Task.sleep(for: .milliseconds(250))
                let pixels = try CardPixels(window: window, at: .middle, heightLimit: Int(window.bounds.height))
                let surface = try XCTUnwrap(pixels.surface)
                let ink = try XCTUnwrap(pixels.ink)
                XCTAssertEqual(surface.height, 88, accuracy: 1, "\(kind)")
                XCTAssertEqual(ink.height, min(paintedHeight, surface.height), accuracy: 1,
                               "\(kind): content should remain visible through the padding, up to the container edge")
                XCTAssertFalse(pixels.escapingText, "\(kind): overflow must stop at the container edge")
            }
        }
    }

    // Native sheet bounds, full-screen safe areas and nesting are covered by NativeSheetTests.
}
#endif
