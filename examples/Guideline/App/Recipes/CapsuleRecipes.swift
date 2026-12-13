import Cast
import SwiftUI

@MainActor
enum CapsuleRecipes {
    // sample: appearance
    static func appearance(_ hud: CastPresenter, position: CastPosition, icon: String?,
                           duration: CastDuration, queued: Bool, sequence: Int) {
        var content = CastContent(String(localized: "Offline · \(sequence)"))
        switch icon {
        case "asset": content.icon = Image("demo.note")
        case "remote":
            content.symbol = "photo"
            content.iconURL = URL(string: "https://cdn.jsdelivr.net/gh/xaoxuu/ProHUD@4.1.0/Resources/demo.note@2x.png")
        default: content.symbol = "wifi.slash"
        }
        content.duration = duration
        var request = CastPresentation.capsule(content, position: position, queued: queued)
        request.options.onTap = { $0.dismiss() }
        hud.show(request)
    }
    // end-sample

    // sample: updateByID
    static func updateByID(_ hud: CastPresenter, sequence: Int) {
        var content = CastContent(String(localized: "Update \(sequence)"))
        content.duration = .seconds(5)
        hud.show(.capsule(content), id: "guideline.capsule.status")
    }
    // end-sample

    // sample: downloadProgress
    static func downloadProgress(_ hud: CastPresenter, outcome: String?) {
        var content = CastContent(String(localized: "Downloading 0%"))
        content.symbol = "arrow.down"
        content.duration = .persistent
        guard let download = try? hud.show(.capsule(content)).get() else { return }
        Task {
            for step in 1...10 {
                do { try await Task.sleep(nanoseconds: 250_000_000) } catch { return }
                guard download.isVisible else { return }
                if outcome == "error" && step == 6 {
                    download.update(.error(String(localized: "Download failed")))
                    return
                }
                if outcome == "warning" && step == 4 {
                    var warning = CastContent.warning(String(localized: "Slow network"))
                    warning.duration = .persistent
                    download.update(warning)
                    do { try await Task.sleep(nanoseconds: 1_000_000_000) } catch { return }
                    guard download.isVisible else { return }
                }
                content.progress = Double(step) / 10
                content.message = String(localized: "Downloading \(step * 10)%")
                download.update(content)
            }
            download.update(.success(String(localized: "Download complete")))
        }
    }
    // end-sample

    // sample: countdown
    static func countdown(_ hud: CastPresenter, seconds: Double) {
        guard let handle = try? hud.show(.capsule(.loading(String(localized: "Preparing camera")), position: .middle)).get() else { return }
        handle.countdown(seconds: seconds) {
            handle.update(.success(String(localized: "Capture complete")))
        }
    }
    // end-sample

    // sample: infiniteLoading
    static func infiniteLoading(_ hud: CastPresenter, asset: Bool, clockwise: Bool, period: Double) {
        var request = CastPresentation.capsule(CastContent())
        request.options.duration = .persistent
        request.options.onTap = { $0.dismiss() }
        hud.show(request, accessory: { _ in
            HStack(spacing: 8) {
                SpinningIcon(asset: asset, clockwise: clockwise, period: period)
                Text("Loading").font(.headline)
            }
        })
    }
    // end-sample

    // sample: customAppearance
    static func customAppearance(_ hud: CastPresenter, sample: String?, text: String) {
        let video = sample == "videoOn" || sample == "videoOff"
        let enabled = sample == "micOn" || sample == "videoOn"
        var content = CastContent(text)
        content.symbol = (video ? "video" : "mic") + (enabled ? ".fill" : ".slash.fill")
        var request = CastPresentation.capsule(content)
        request.options.nativeStyle.background = AnyShapeStyle(enabled ? Color.indigo : Color.black)
        request.options.nativeStyle.titleColor = .white
        request.options.nativeStyle.tint = .white
        hud.show(request)
    }
    // end-sample

    // sample: tapInteraction
    static func tapInteraction(_ hud: CastPresenter) {
        var request = CastPresentation.capsule(String(localized: "Tap this Capsule"))
        request.options.duration = .seconds(8)
        request.options.onTap = { handle in
            handle.dismiss()
            hud.show(.toast(String(localized: "Tap detected")))
        }
        hud.show(request)
    }
    // end-sample
}

// sample: SpinningIcon
private struct SpinningIcon: View {
    let asset: Bool
    let clockwise: Bool
    let period: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { tick in
            let phase = tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
            (asset ? Image("demo.note") : Image(systemName: "arrow.triangle.2.circlepath"))
                .resizable().scaledToFit().frame(width: 20, height: 20)
                .rotationEffect(.degrees(reduceMotion ? 0 : phase * (clockwise ? 360 : -360)))
        }
        .accessibilityHidden(true)
    }
}
// end-sample
