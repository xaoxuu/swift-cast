#if os(iOS)
import SwiftUI
import XCTest
@testable import Cast

@MainActor
final class CardLayoutTests: XCTestCase {
    func testOneButtonGeneratorWorksOnAPageAndInDifferentCards() async throws {
        let presenter = CastPresenter()
        var waiting: XCTestExpectation?
        var expectedColors = CastButtonStyle.ColorStyle.light(.orange)
        var style = CastButtonStyle.custom { button, colors in
            button.label.onAppear {
                XCTAssertEqual(button.role, .destructive)
                XCTAssertEqual(colors, expectedColors)
                waiting?.fulfill()
                waiting = nil
            }
        }
        style.colorStyle = expectedColors
        let pageButton = expectation(description: "Ordinary SwiftUI button used the generator")
        waiting = pageButton
        let controller = UIHostingController(rootView: ZStack {
            SwiftUI.Button("Page action", role: .destructive) {}.buttonStyle(style)
            CastLayer(overlay: CastOverlay(presenter))
        })
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }
        await fulfillment(of: [pageButton], timeout: 3)

        for kind in [CastKind.toast, .alert] {
            let rendered = expectation(description: "Generated button in \(kind)")
            waiting = rendered
            var request = CastPresentation(kind, CastContent("Recording"))
            request.model.actions = [CastAction("Delete", role: .destructive, id: "delete")]
            presenter.configuration[native: kind].actionAppearance = style
            request.options.nativeStyle.actionAppearance = .gray
            request.options.nativeStyle.actionAppearances["delete"] = .tinted
            expectedColors = .tinted
            let handle = try presenter.show(request).get()
            await fulfillment(of: [rendered], timeout: 3)
            handle.dismiss()
        }
    }

    func testAlertWidthAndHeadingFollowTheVisibleContentAndHost() async throws {
        let presenter = CastPresenter()
        let overlay = CastOverlay(presenter)
        func page(width: CGFloat, typeSize: DynamicTypeSize) -> some View {
            CastLayer(overlay: overlay).frame(width: width).dynamicTypeSize(typeSize).background(Color.black)
        }
        let controller = UIHostingController(rootView: page(width: 375, typeSize: .large))
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }

        func expectCard(_ description: String, line: UInt = #line, matches: (CGRect, CGRect) -> Bool) async throws {
            let deadline = CACurrentMediaTime() + 3
            var last: CardPixels?
            repeat {
                try await Task.sleep(nanoseconds: 20_000_000)
                // Large text can place the heading outside the central motion-sampling band.
                last = try CardPixels(window: window, at: .middle, heightLimit: Int(window.bounds.height))
                if let surface = last?.surface, let title = last?.ink, matches(surface, title) { return }
            } while CACurrentMediaTime() < deadline
            XCTFail("\(description), surface \(String(describing: last?.surface)), title \(String(describing: last?.ink))", line: line)
        }

        var request = CastPresentation.alert(CastContent(title: "Saved"))
        request.options.nativeStyle.material = .solid(Color(red: 1, green: 0, blue: 0))
        request.options.nativeStyle.titleColor = Color(red: 0, green: 1, blue: 0)
        request.options.layout.entranceDuration = 0
        request.options.layout.updateDuration = 0
        let handle = try presenter.show(request, id: "recording").get()
        try await expectCard("Status fits its title") { surface, title in
            surface.width < 160 && abs(surface.midX - title.midX) < 2
        }
        request.model.actions = [CastAction("Done")]
        presenter.show(request, id: "recording")
        try await expectCard("A single heading is centered in a confirmation") { surface, title in
            abs(surface.width - 320) < 2 && abs(surface.midX - title.midX) < 2
        }
        request.model.message = "The recording is available on your other devices."
        presenter.show(request, id: "recording")
        try await expectCard("Adding detail keeps the heading centered") { surface, title in
            abs(surface.width - 320) < 2 && abs(surface.midX - title.midX) < 2
        }
        controller.rootView = page(width: 375, typeSize: .accessibility3)
        try await expectCard("Accessibility width and default centering") { surface, title in
            abs(surface.width - 339) < 2 && abs(surface.midX - title.midX) < 3
        }
        request.options.nativeStyle.minWidth = 380
        request.options.nativeStyle.maxWidth = 350
        presenter.show(request, id: "recording")
        controller.rootView = page(width: 260, typeSize: .large)
        try await expectCard("A narrow host bounds explicit widths") { surface, _ in abs(surface.width - 224) < 2 }
        XCTAssertTrue(handle.isVisible)
    }

    func testAlertContentUsesGlobalAlignmentAndAllowsOverrides() async throws {
        let original = CastPresenter.defaultConfiguration
        defer { CastPresenter.defaultConfiguration = original }
        let presenter = CastPresenter()
        let overlay = CastOverlay(presenter)
        func page(_ direction: LayoutDirection) -> some View {
            CastLayer(overlay: overlay)
                .frame(width: 375)
                .dynamicTypeSize(.large)
                .environment(\.layoutDirection, direction)
                .background(Color.black)
        }
        let controller = UIHostingController(rootView: page(.leftToRight))
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }

        let square = UIGraphicsImageRenderer(size: CGSize(width: 44, height: 44)).image { context in
            context.cgContext.setFillColor(UIColor.green.cgColor)
            context.fill(CGRect(x: 0, y: 0, width: 44, height: 44))
        }
        var request = CastPresentation.alert(CastContent())
        request.model.icon = Image(uiImage: square.withRenderingMode(.alwaysOriginal))
        request.model.actions = [CastAction("OK")]
        request.options.nativeStyle.material = .solid(.red)
        let ink = Color(red: 0, green: 1, blue: 0)
        request.options.nativeStyle.titleColor = ink
        request.options.nativeStyle.subtitleColor = ink
        request.options.nativeStyle.messageColor = ink
        request.options.layout.entranceDuration = 0
        request.options.layout.updateDuration = 0

        let styles: [(application: TextAlignment?, host: TextAlignment?, instance: TextAlignment?, expected: TextAlignment)] = [
            (nil, nil, nil, .center),
            (.leading, nil, nil, .leading),
            (.leading, .center, nil, .center),
            (.center, nil, .leading, .leading),
            (.leading, .leading, .center, .center),
        ]
        for direction in [LayoutDirection.leftToRight, .rightToLeft] {
            controller.rootView = page(direction)
            let rtl = direction == .rightToLeft
            request.model.title = rtl ? "حفظ التسجيل" : "Save"
            request.model.subtitle = rtl ? "جلسة المساء" : "Evening session"
            request.model.message = rtl ? "تم حفظ علامات التسجيل.\n\nتم." : "Recording markers saved.\n\nDone."
            for style in styles {
                CastPresenter.defaultConfiguration[native: .alert].contentAlignment = style.application
                presenter.configuration[native: .alert].contentAlignment = style.host
                request.options.nativeStyle.contentAlignment = style.instance
                _ = try presenter.show(request, id: "alignment").get()
                let deadline = CACurrentMediaTime() + 3
                var pixels: CardPixels
                var aligned: Bool
                repeat {
                    try await Task.sleep(nanoseconds: 20_000_000)
                    pixels = try CardPixels(window: window, at: .middle, measureInkBands: true)
                    aligned = pixels.surface.map { card in
                        pixels.inkBands.count == 5 && pixels.inkBands.allSatisfy { part in
                            if style.expected == .center { return abs(part.midX - card.midX) < 4 }
                            let inset = rtl ? card.maxX - part.maxX : part.minX - card.minX
                            return abs(inset - 30) < 4
                        }
                    } ?? false
                } while !aligned && CACurrentMediaTime() < deadline
                XCTAssertTrue(aligned, "\(direction), \(style), card \(String(describing: pixels.surface)), icon, title, subtitle and message lines \(pixels.inkBands)")
            }
        }
    }

    func testWindowCardReadsItsPresentingHostsEnvironment() async throws {
        let firstLocale = expectation(description: "Card inherited the host locale")
        let changedLocale = expectation(description: "Visible card followed the locale change")
        var reported = Set<String>()
        func page(locale: String) -> some View {
            CastHost { presenter in
                Text("Page").onAppear {
                    presenter.show(.alert(CastContent()), card: { _, _ in
                        LocaleProbe { identifier in
                            guard reported.insert(identifier).inserted else { return }
                            if identifier == "fr_CA" { firstLocale.fulfill() }
                            if identifier == "it_IT" { changedLocale.fulfill() }
                        }
                    })
                }
            }
            .environment(\.locale, Locale(identifier: locale))
        }
        let controller = UIHostingController(rootView: page(locale: "fr_CA"))
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }
        try XCTSkipIf(window.windowScene == nil, "Requires a UIWindowScene to host the independent window")
        await fulfillment(of: [firstLocale], timeout: 3)
        controller.rootView = page(locale: "it_IT")
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        await fulfillment(of: [changedLocale], timeout: 3)
    }

    func testReplacingTextWithAnIconShrinksTheTappableRegion() async throws {
        let presenter = CastPresenter()
        var request = CastPresentation.capsule(CastContent.loading("正在同步整个录音项目"))
        request.options.onTap = { $0.dismiss() }
        let handle = try presenter.show(request).get()
        let textMeasured = expectation(description: "Text capsule has a tappable region")
        let iconMeasured = expectation(description: "Icon capsule has a smaller tappable region")
        var initialWidth: CGFloat?
        var iconWidth: CGFloat?
        let controller = UIHostingController(rootView: CastLayer(overlay: CastOverlay(presenter))
            .onPreferenceChange(CastHitRegions.self) { regions in
                guard let width = regions[handle.token]?.width, width > 0 else { return }
                if let initialWidth {
                    if iconWidth == nil && width < initialWidth - 20 {
                        iconWidth = width
                        iconMeasured.fulfill()
                    }
                } else {
                    initialWidth = width
                    textMeasured.fulfill()
                }
            })
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }
        await fulfillment(of: [textMeasured], timeout: 3)
        var icon = CastContent()
        icon.symbol = "checkmark"
        icon.duration = .persistent
        handle.update(icon)
        await fulfillment(of: [iconMeasured], timeout: 3)
        XCTAssertTrue(handle.isVisible)
        XCTAssertLessThan(try XCTUnwrap(iconWidth), try XCTUnwrap(initialWidth))
    }

    func testTeamCardOwnsItsSizeAndHitRegionAcrossUpdates() async throws {
        struct Banner { let width: CGFloat }
        let presenter = CastPresenter()
        presenter.configuration[native: .toast].minWidth = 300
        presenter.configuration[native: .toast].contentInsets = EdgeInsets(top: 20, leading: 40, bottom: 24, trailing: 30)
        presenter.configuration.register(.toast, for: Banner.self) { model, _ in
            Color.orange.frame(width: model.width, height: 38)
        }
        let handle = try presenter.show(.toast(Banner(width: 140)), id: "banner").get()
        let initial = expectation(description: "Team view measured at its own width and height")
        let updated = expectation(description: "Hit region follows the smaller team view")
        var first: CGRect?
        var second: CGRect?
        let controller = UIHostingController(rootView: CastLayer(overlay: CastOverlay(presenter))
            .onPreferenceChange(CastHitRegions.self) { regions in
                guard let rect = regions[handle.token], abs(rect.height - 38) < 1 else { return }
                if first == nil, abs(rect.width - 140) < 1 { first = rect; initial.fulfill() }
                if second == nil, abs(rect.width - 70) < 1 { second = rect; updated.fulfill() }
            })
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }
        await fulfillment(of: [initial], timeout: 3)
        try handle.update(Banner(width: 70)).get()
        await fulfillment(of: [updated], timeout: 3)
        let a = try XCTUnwrap(first), b = try XCTUnwrap(second)
        XCTAssertEqual(a.midX, b.midX, accuracy: 1)
        XCTAssertEqual(b.midX, window.bounds.midX, accuracy: 1)
    }

    // Native sheet safe areas and dismissal run in Guideline UI tests with a real app scene.

    func testReturningToPagePreservesViewStateAndUsesAFreshPresenter() async throws {
        let appeared = expectation(description: "Page appeared")
        let left = expectation(description: "Original HUD ended when its page left")
        let returned = expectation(description: "Page returned")
        var sessions: [(UUID, CastPresenter, CastHandle)] = []
        let page = UIHostingController(rootView: CastHost { presenter in
            PageProbe { stateID in
                var item = CastPresentation.toast(.loading("页面状态"))
                if sessions.isEmpty { item.options.onDismiss = { left.fulfill() } }
                guard let handle = try? presenter.show(item, id: "page").get() else { return }
                sessions.append((stateID, presenter, handle))
                if sessions.count == 1 { appeared.fulfill() }
                if sessions.count == 2 { returned.fulfill() }
            }
        })
        let navigation = UINavigationController(rootViewController: page)
        let window = mountedCastWindow(navigation)
        defer { window.isHidden = true }
        await fulfillment(of: [appeared], timeout: 3)
        navigation.pushViewController(UIViewController(), animated: false)
        await fulfillment(of: [left], timeout: 3)
        navigation.popViewController(animated: false)
        await fulfillment(of: [returned], timeout: 3)
        guard sessions.count >= 2 else { return XCTFail("Missing the returning page") }
        let (oldID, original, oldHandle) = sessions[0]
        let (newID, newHost, current) = sessions[1]
        XCTAssertEqual(oldID, newID)
        XCTAssertFalse(original === newHost)
        XCTAssertFalse(oldHandle.isVisible)
        XCTAssertThrowsError(try original.show(.toast("晚到的任务")).get())
        XCTAssertTrue(current.isVisible)
    }

    // Material changes while editing are exercised through the native sheet in Guideline UI tests.

}

@MainActor
func mountedCastWindow(_ controller: UIViewController) -> UIWindow {
    let window: UIWindow
    if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
        window = UIWindow(windowScene: scene)
    } else {
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    }
    window.rootViewController = controller
    window.isHidden = false
    return window
}

private struct PageProbe: View {
    @State private var stateID = UUID()
    let arrived: (UUID) -> Void
    var body: some View { Text("业务页面").onAppear { arrived(stateID) } }
}

private struct LocaleProbe: View {
    @Environment(\.locale) private var locale
    let rendered: (String) -> Void
    var body: some View {
        Text(locale.identifier)
            .onAppear { rendered(locale.identifier) }
            .onChange(of: locale) { rendered($0.identifier) }
    }
}

#endif
