#if os(iOS)
import SwiftUI
import XCTest
@testable import Cast

@MainActor
final class CardMotionTests: XCTestCase {
    func testCardContainersMoveTheirSurfaceAndContentTogetherDuringDragAndRebound() async throws {
        final class Placement: ObservableObject { @Published var offset: CGFloat = 0 }
        struct MovingCard: View {
            @ObservedObject var placement: Placement
            let entry: CastEntry

            var body: some View {
                CastFittingCard(widthLimit: 280,
                                insets: EdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24),
                                surface: CastCardSurface(radius: 32, material: .solid(.red), shadow: 0),
                                entry: entry, updateAnimation: .easeOut(duration: 0.2), reboundDuration: 0.36,
                                content: VStack(spacing: 20) {
                                    Text("选择导出格式").font(.headline)
                                    SwiftUI.Button("WAV") {}.buttonStyle(.plain)
                                    SwiftUI.Button("取消") {}.buttonStyle(.plain)
                                }.foregroundStyle(Color(red: 0, green: 1, blue: 0)))
                    // The toast host applies interactive movement outside this container.
                    .offset(y: placement.offset)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
            }
        }

        for kind in [CastKind.capsule, .toast, .alert] {
            let presenter = CastPresenter()
            var content = CastContent()
            content.duration = .persistent
            let handle = try presenter.show(CastPresentation(kind, content)).get()
            let placement = Placement()
            let controller = UIHostingController(rootView: MovingCard(placement: placement, entry: try XCTUnwrap(presenter.entries.first)))
            let window = mountedCastWindow(controller)
            defer { handle.dismiss(); window.isHidden = true }
            var heightLimit = Int(window.bounds.height)
            func frames(until ready: (CardPixels) -> Bool) async throws -> [CardPixels] {
                let deadline = CACurrentMediaTime() + 5
                var result: [CardPixels] = []
                repeat {
                    try await Task.sleep(for: .milliseconds(16))
                    let frame = try CardPixels(window: window, at: .middle, heightLimit: heightLimit, measureInkBands: true)
                    result.append(frame)
                    if ready(frame) { return result }
                } while CACurrentMediaTime() < deadline
                XCTFail("\(kind): timed out waiting for the card, positions: \(result.compactMap { $0.surface?.minY })")
                return result
            }

            let mounted = try await frames { $0.surface != nil && $0.inkBands.count == 3 }
            let initial = try XCTUnwrap(mounted.last)
            let resting = try XCTUnwrap(initial.surface)
            XCTAssertEqual(initial.inkBands.count, 3)
            let insets = initial.inkBands.map { $0.minY - resting.minY }
            let offsets: [CGFloat] = [24, 72, -36, -72, 48, 96]
            // Limit per-frame pixel analysis to the band swept by the card.
            let reach = max(window.bounds.midY - resting.minY, resting.maxY - window.bounds.midY)
            heightLimit = 2 * Int(ceil(reach + (offsets.map(abs).max() ?? 0) + 2))
            func arrived(at y: CGFloat) -> (CardPixels) -> Bool {
                { frame in frame.surface.map { abs($0.minY - y) <= 1.5 } ?? false }
            }
            var moving: [CardPixels] = []
            // Move immediately with a changing finger position, including reversals before content
            // animations could finish. Only release/rebound is animated.
            for offset in offsets {
                placement.offset = offset
                moving += try await frames(until: arrived(at: resting.minY + offset))
            }
            // Slow the test spring so a busy runner can observe the return as well as its endpoint.
            withAnimation(.spring(response: 1.2, dampingFraction: 1)) { placement.offset = 0 }
            let rebound = try await frames(until: arrived(at: resting.minY))
            moving += rebound

            var greatestDrift: CGFloat = 0
            for sample in moving {
                let surface = try XCTUnwrap(sample.surface)
                XCTAssertEqual(sample.inkBands.count, insets.count)
                for (band, inset) in zip(sample.inkBands, insets) {
                    greatestDrift = max(greatestDrift, abs(band.minY - surface.minY - inset))
                }
            }
            XCTAssertLessThanOrEqual(greatestDrift, 1.5,
                                     "\(kind): title and actions must keep their positions inside the moving container")
            XCTAssertTrue(moving.compactMap(\.surface).contains { $0.minY > resting.minY + 60 })
            let positions = rebound.compactMap { $0.surface?.minY }
            XCTAssertTrue(positions.contains { (resting.minY + 8...resting.minY + 60).contains($0) },
                          "\(kind): resting y=\(resting.minY), rebound positions: \(positions)")
            XCTAssertEqual(try XCTUnwrap(rebound.last?.surface).minY, resting.minY, accuracy: 1.5)
        }
    }

    func testDeepAlertStackStaysCompactAndRestoresTheFirstCard() async throws {
        let presenter = CastPresenter()
        let controller = UIHostingController(rootView: CastLayer(overlay: CastOverlay(presenter)).background(Color.black))
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }

        func showCard() throws -> CastHandle {
            var request = CastPresentation.alert(CastContent())
            request.model.duration = .persistent
            request.options.layout.entranceDuration = 0
            return try presenter.show(request, card: { _, _ in
                Color.red.frame(width: 280, height: 180)
            }).get()
        }
        func visibleBounds() throws -> CGRect {
            try XCTUnwrap(CardPixels(window: window, at: .middle,
                                     heightLimit: Int(window.bounds.height)).surface)
        }

        let first = try showCard()
        try await Task.sleep(nanoseconds: 400_000_000)
        let single = try visibleBounds()
        var added: [CastHandle] = []
        for _ in 2...12 {
            added.append(try showCard())
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        try await Task.sleep(nanoseconds: 800_000_000)
        let stacked = try visibleBounds()
        XCTAssertEqual(presenter.entries.count, 12)
        XCTAssertEqual(stacked.width, single.width, accuracy: 2)
        XCTAssertEqual(stacked.midX, single.midX, accuracy: 2)
        XCTAssertEqual(stacked.maxY, single.maxY, accuracy: 2)
        XCTAssertLessThan(stacked.minY, single.minY - 5, "Keep a visible depth cue behind the front card")
        XCTAssertGreaterThanOrEqual(stacked.minY, single.minY - 40,
                                   "Deep alerts must stay near the front card instead of climbing up the screen")

        for handle in added.reversed() {
            handle.dismiss()
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        try await Task.sleep(nanoseconds: 800_000_000)
        let restored = try visibleBounds()
        XCTAssertTrue(first.isVisible)
        XCTAssertEqual(presenter.entries.count, 1)
        XCTAssertEqual(restored.minY, single.minY, accuracy: 2)
        XCTAssertEqual(restored.height, single.height, accuracy: 2)
        XCTAssertEqual(restored.width, single.width, accuracy: 2)
        first.dismiss()
    }

    func testCountdownRemovalAnimatesAlertHeightBeforeAndDuringDismissal() async throws {
        for customTiming in [false, true] {
            var completedHeight: CGFloat?
            for dismissOnCompletion in [false, true] {
                let (waits, ticks) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
                var nextTick = waits.makeAsyncIterator()
                final class Clock { var time: TimeInterval = 0 }
                let clock = Clock()
                let presenter = CastPresenter(now: { clock.time }, sleep: { _ in
                    await withCheckedContinuation { ticks.yield($0) }
                })
                let controller = UIHostingController(rootView: CastLayer(overlay: CastOverlay(presenter)).background(Color.black))
                let window = mountedCastWindow(controller)
                defer { window.isHidden = true }

                var content = CastContent(title: "Ready?")
                content.duration = .persistent
                content.actions = [CastAction("Cancel"), CastAction("Confirm")]
                var request = CastPresentation.alert(content)
                request.options.nativeStyle.material = .solid(.red)
                request.options.nativeStyle.titleColor = Color(red: 0, green: 1, blue: 0)
                request.options.layout.entranceDuration = 0
                if customTiming {
                    request.options.layout.updateDuration = 0.5
                    request.options.layout.exitDuration = 0.6
                }
                let handle = try presenter.show(request).get()
                handle.countdown(seconds: 2) {
                    if dismissOnCompletion { handle.dismiss() }
                }
                let countdown = try XCTUnwrap(presenter.entries.first?.countdown)
                let tick = await nextTick.next()
                let waiting = try await sample(window, at: .middle, for: 0.5) {
                    $0.surface != nil && $0.progressPixels > 0
                }
                let initial = try XCTUnwrap(waiting.last?.surface)
                XCTAssertGreaterThan(try XCTUnwrap(waiting.last?.progressPixels), 0)
                clock.time = 2
                tick?.resume()
                await countdown.value
                let completion = try await sample(window, at: .middle, for: 0.8) { frame in
                    if dismissOnCompletion { return frame.surface == nil }
                    guard let surface = frame.surface else { return false }
                    return initial.height - surface.height > 30 && frame.progressPixels == 0
                }
                XCTAssertTrue(completion.dropFirst(2).allSatisfy { $0.progressPixels == 0 },
                              "A completed ring must not leave a frozen outgoing copy while the card shrinks")
                if !dismissOnCompletion {
                    completedHeight = try XCTUnwrap(completion.last?.surface).height
                    XCTAssertTrue(handle.isVisible)
                } else {
                    XCTAssertNil(completion.last?.surface)
                    XCTAssertFalse(handle.isVisible)
                }
                let finalHeight = try XCTUnwrap(completedHeight)
                let difference = initial.height - finalHeight
                XCTAssertGreaterThan(difference, 30, "The completed countdown should release its icon space")
                let heights = completion.compactMap { $0.surface?.height }
                XCTAssertTrue(hasIntermediateHeight(heights, from: initial.height, to: finalHeight),
                              "The container jumped at countdown completion; dismiss=\(dismissOnCompletion), heights=\(heights)")
                XCTAssertFalse(completion.contains { $0.escapingText })
                handle.dismiss()
                ticks.finish()
            }
        }
    }

    func testContainersAnimateSizeChangesInsideCustomContent() async throws {
        final class Size: ObservableObject { @Published var height: CGFloat = 180 }
        struct Content: View {
            @ObservedObject var size: Size
            var body: some View {
                Text("Content").foregroundStyle(Color(red: 0, green: 1, blue: 0))
                    .frame(width: 240, height: size.height)
                    .background(Color.red)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
            }
        }
        // Leave enough time to capture intermediate frames on a busy simulator.
        for duration in [1.0, 0.0] {
            for kind in [CastKind.capsule, .toast, .alert] {
                let position: CastPosition = kind == .alert ? .middle : .top
                let size = Size()
                let presenter = CastPresenter()
                let controller = UIHostingController(rootView: CastLayer(overlay: CastOverlay(presenter)).background(Color.black))
                let window = mountedCastWindow(controller)
                defer { window.isHidden = true }
                var request = CastPresentation(kind, CastContent())
                request.model.duration = .persistent
                request.options.layout.entranceDuration = 0
                request.options.layout.updateDuration = duration
                let handle = try presenter.show(request, card: { _, _ in Content(size: size) }).get()
                defer { handle.dismiss() }

                func waitForHeight(_ target: CGFloat, animated: Bool) async throws {
                    var settledFrames = 0
                    let phase = try await sample(window, at: position, for: animated ? duration : 0) { frame in
                        if let height = frame.surface?.height, abs(height - target) <= 2 {
                            settledFrames += 1
                        } else {
                            settledFrames = 0
                        }
                        return settledFrames == 2
                    }
                    XCTAssertFalse(phase.contains { $0.escapingText }, "\(kind), target=\(target)")
                    let heights = phase.compactMap { $0.surface?.height }
                    let details = "\(kind), duration=\(duration), target=\(target), heights: \(heights)"
                    XCTAssertEqual(settledFrames, 2, details)
                    XCTAssertEqual(hasIntermediateHeight(heights, from: 100, to: 180), animated, details)
                }

                try await waitForHeight(180, animated: false)
                size.height = 100
                try await waitForHeight(100, animated: duration > 0)
                size.height = 180
                try await waitForHeight(180, animated: duration > 0)
            }
        }
    }

    func testMovingCapsuleKeepsTextInsideItsCenteredSurfaceWhenGrowingAndShrinking() async throws {
        let presenter = CastPresenter()
        func capsule(_ title: String) -> CastPresentation<CastContent> {
            var content = CastContent(title)
            content.duration = .persistent
            var request = CastPresentation.capsule(content, position: .bottom)
            request.options.nativeStyle.background = AnyShapeStyle(Color(red: 1, green: 0, blue: 0))
            request.options.nativeStyle.titleColor = Color(red: 0, green: 1, blue: 0)
            request.options.layout.entranceDuration = 1.2
            request.options.layout.updateDuration = 0.55
            return request
        }

        // Start with a pending item, as on the first show in a new UIKit scene.
        let first = try presenter.show(capsule("短")).get()
        let controller = UIHostingController(rootView: CastLayer(overlay: CastOverlay(presenter)))
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }

        // Cover the first card while it is coming into view, even if the host took time to mount.
        let deadline = CACurrentMediaTime() + 3
        var entering: [CardPixels] = []
        repeat {
            try await Task.sleep(nanoseconds: 16_000_000)
            entering.append(try CardPixels(window: window, at: .bottom, cornerRadius: 32))
        } while entering.last?.surface == nil && CACurrentMediaTime() < deadline
        let firstFrame = try XCTUnwrap(entering.last?.surface, "The first capsule never appeared")
        let cover = try presenter.show(capsule("正在同步整个录音项目，请稍候")).get()
        XCTAssertFalse(first.isVisible)
        let growing = try await sample(window, for: 1.0, cornerRadius: 32) {
            guard let surface = $0.surface else { return false }
            return surface.width > firstFrame.width + 60 && surface.minY < firstFrame.minY - 8
        }
        let long = try XCTUnwrap(growing.last?.surface)
        cover.update(capsule("好").model)
        let shrinking = try await sample(window, for: 0.85, cornerRadius: 32) {
            guard let surface = $0.surface else { return false }
            return surface.width < long.width - 60
        }
        let short = try XCTUnwrap(shrinking.last?.surface)
        cover.dismiss()
        let leaving = try await sample(window, for: 0.55, cornerRadius: 32) { $0.surface == nil }

        XCTAssertGreaterThan(long.width, short.width + 60)
        for phase in [growing, shrinking] {
            XCTAssertTrue(phase.contains { sample in
                guard let width = sample.surface?.width else { return false }
                return width > short.width + 5 && width < long.width - 5
            }, "Expected intermediate card widths")
            XCTAssertTrue(phase.contains { $0.hasText }, "Expected visible glyphs")
        }
        let frames = entering + growing + shrinking + leaving
        let center = window.bounds.midX
        XCTAssertNil(frames.first { $0.escapingText }, "Glyphs escaped the painted outline")
        XCTAssertNil(frames.compactMap(\.surface).first { abs($0.midX - center) > 1.5 },
                     "The surface moved sideways during a centered replacement")
        XCTAssertGreaterThan(firstFrame.minY, short.minY + 8, "First visible frame \(firstFrame), resting frame \(short)")
        XCTAssertTrue(leaving.compactMap(\.surface).contains { $0.minY > short.minY + 8 },
                      "Resting y \(short.minY), exit frames \(leaving.compactMap { $0.surface?.minY })")
        XCTAssertNil(leaving.last?.surface)
    }

    func testToastAndAlertCarryTheirContentsThroughBothEdgesOfPresentation() async throws {
        let presenter = CastPresenter()
        let controller = UIHostingController(rootView: CastLayer(overlay: CastOverlay(presenter)).background(Color.black))
        let window = mountedCastWindow(controller)
        defer { window.isHidden = true }

        let cases: [(CastKind, CastPosition, Bool)] = [
            (.toast, .top, false), (.alert, .middle, false), (.alert, .middle, true),
        ]
        for (kind, position, hasAction) in cases {
            var content = CastContent("内容随卡片移动")
            content.duration = .persistent
            if hasAction { content.actions = [CastAction("确定")] }
            var request = CastPresentation(kind, content)
            request.options.nativeStyle.background = AnyShapeStyle(Color(red: 1, green: 0, blue: 0))
            request.options.nativeStyle.messageColor = Color(red: 0, green: 1, blue: 0)
            request.options.layout.entranceDuration = 0.6
            request.options.layout.exitDuration = 0.45
            let handle = try presenter.show(request).get()
            let entering = try await sample(window, at: position, for: 0.85) { $0.surface != nil && $0.hasText }
            let settled = try XCTUnwrap(entering.last?.surface, "Missing \(kind)")
            handle.dismiss()
            let leaving = try await sample(window, at: position, for: 0.65) { $0.surface == nil }
            for phase in [entering, leaving] {
                let frames = phase.compactMap(\.surface)
                XCTAssertTrue(phase.contains { $0.hasText }, "Missing text in \(kind)")
                XCTAssertFalse(phase.contains { $0.escapingText }, "Text escaped \(kind)")
                XCTAssertTrue(frames.contains { frame in
                    switch kind {
                    case .alert: return frame.width > settled.width + 2
                    case .toast: return frame.minY < settled.minY - 3 || frame.maxY < settled.maxY - 3
                    default: return frame.minY > settled.minY + 3
                    }
                }, "Missing intermediate \(kind) geometry, settled \(settled), sampled \(frames.first as Any) … \(frames.last as Any), widest \(frames.map(\.width).max() as Any)")
            }
            XCTAssertNil(leaving.last?.surface)
        }
    }

    // Sparse samples can skip the middle half of an ease-out. Exclude both endpoints
    // and their rounding noise, while still requiring a visibly intermediate height.
    private func hasIntermediateHeight(_ heights: [CGFloat], from start: CGFloat, to end: CGFloat) -> Bool {
        let margin = max(2, abs(end - start) * 0.1)
        return heights.contains { $0 > min(start, end) + margin && $0 < max(start, end) - margin }
    }

    private func sample(_ window: UIWindow, at position: CastPosition = .bottom, for duration: TimeInterval,
                        cornerRadius: CGFloat? = nil, until ready: (CardPixels) -> Bool) async throws -> [CardPixels] {
        func snapshot() async throws -> CardSnapshot {
            try await Task.sleep(for: .milliseconds(16))
            // Safe areas shift both the top edge and the center of the usable region.
            let insets = window.safeAreaInsets
            let heightLimit = 220 + Int(ceil(max(insets.top, insets.bottom)))
            return try CardSnapshot(window: window, at: position, heightLimit: heightLimit)
        }

        // Scanning pixels during the transition can starve the next frame on a busy simulator.
        // Capture the whole phase, then poll the endpoint before analyzing the earlier frames.
        var transition: [CardSnapshot] = []
        let captureUntil = CACurrentMediaTime() + duration
        while CACurrentMediaTime() < captureUntil {
            transition.append(try await snapshot())
        }
        var settling: [CardPixels] = []
        let deadline = CACurrentMediaTime() + 5
        repeat {
            let frame = try await CardPixels(snapshot: snapshot(), cornerRadius: cornerRadius)
            settling.append(frame)
            if ready(frame) {
                let frames = try await Self.analyze(transition, cornerRadius: cornerRadius)
                return frames + settling
            }
        } while CACurrentMediaTime() < deadline
        XCTFail("Timed out waiting for the card, last frames: \(settling.suffix(5).map { $0.surface as Any })")
        return settling
    }

    // Keep SwiftUI's frame clock running between consecutive phases.
    private nonisolated static func analyze(_ snapshots: [CardSnapshot], cornerRadius: CGFloat?) async throws -> [CardPixels] {
        try snapshots.map { try CardPixels(snapshot: $0, cornerRadius: cornerRadius) }
    }
}

private struct CardSnapshot {
    let image: CGImage
    let originY: Int

    @MainActor init(window: UIWindow, at position: CastPosition, heightLimit: Int) throws {
        let width = Int(window.bounds.width)
        let height = min(heightLimit, Int(window.bounds.height))
        let originY: Int
        switch position {
        case .top: originY = 0
        case .middle: originY = Int(window.bounds.midY) - height / 2
        case .bottom: originY = Int(window.bounds.height) - height
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        self.originY = originY
        let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { rendering in
            rendering.cgContext.translateBy(x: 0, y: -CGFloat(originY))
            (window.layer.presentation() ?? window.layer).render(in: rendering.cgContext)
        }
        self.image = try XCTUnwrap(image.cgImage)
    }
}

/// Compare ink against the surface on each scanline so a rectangular bounding box
/// cannot hide text outside a rounded corner.
struct CardPixels {
    var surface: CGRect?
    var ink: CGRect?
    var inkBands: [CGRect] = []
    var hasText: Bool { ink != nil }
    var escapingText = false
    var progressPixels = 0

    @MainActor init(window: UIWindow, at position: CastPosition, heightLimit: Int = 220, measureInkBands: Bool = false,
                   cornerRadius: CGFloat? = nil) throws {
        try self.init(snapshot: CardSnapshot(window: window, at: position, heightLimit: heightLimit),
                      measureInkBands: measureInkBands, cornerRadius: cornerRadius)
    }

    fileprivate init(snapshot: CardSnapshot, measureInkBands: Bool = false, cornerRadius: CGFloat? = nil) throws {
        let width = snapshot.image.width, height = snapshot.image.height, originY = snapshot.originY
        let context = try XCTUnwrap(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                               bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
        context.draw(snapshot.image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let rgba = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        var inkEdges: [CGPoint] = []
        for y in 0..<height {
            var left = width, right = -1, firstInk = width, lastInk = -1
            for x in 0..<width {
                let pixel = rgba.advanced(by: 4 * (y * width + x))
                if pixel[2] > 170 && pixel[0] < 70 && Int(pixel[2]) > Int(pixel[1]) + 30 {
                    progressPixels += 1
                }
                // Early in a fade the red surface is visible against black well before it is half opaque.
                if pixel[0] > 32 && pixel[0] / 2 > max(pixel[1], pixel[2]) {
                    left = min(left, x)
                    right = x
                } else if pixel[1] > 130 && pixel[0] < 90 && pixel[2] < 90 {
                    firstInk = min(firstInk, x)
                    lastInk = x
                }
            }
            if left <= right {
                let row = CGRect(x: left, y: originY + y, width: right - left + 1, height: 1)
                surface = surface?.union(row) ?? row
            }
            if firstInk <= lastInk {
                let row = CGRect(x: firstInk, y: originY + y, width: lastInk - firstInk + 1, height: 1)
                ink = ink?.union(row) ?? row
                if measureInkBands {
                    if let last = inkBands.last, row.minY - last.maxY <= 3 {
                        inkBands[inkBands.count - 1] = last.union(row)
                    } else {
                        inkBands.append(row)
                    }
                }
                inkEdges.append(CGPoint(x: firstInk, y: originY + y))
                inkEdges.append(CGPoint(x: lastInk, y: originY + y))
                if firstInk < left - 1 || lastInk > right + 1 { escapingText = true }
            }
        }
        if let cornerRadius, let surface {
            // During resizing, glyphs may reach the container edge and cover its last red
            // pixels. Check the expected silhouette instead of treating that occlusion as escape.
            let outline = RoundedRectangle(cornerRadius: cornerRadius).path(in: surface.insetBy(dx: -1, dy: -1))
            escapingText = inkEdges.contains { !outline.contains($0) }
        }
    }
}
#endif
