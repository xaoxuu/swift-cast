import Cast
import SwiftUI

@MainActor
enum ToastRecipes {
    // sample: saved
    static func saved(_ hud: CastPresenter) {
        hud.show(.toast(.success(String(localized: "Draft saved"))))
    }
    // end-sample

    // sample: rich
    static func rich(_ hud: CastPresenter) {
        var content = CastContent(String(localized: "Includes six recordings and transcripts for offline listening."), title: String(localized: "Interview downloaded"))
        content.symbol = "arrow.down.circle.fill"
        hud.show(.toast(content))
    }
    // end-sample

    // sample: duration
    static func duration(_ hud: CastPresenter, value: CastDuration) {
        var content = CastContent(String(localized: "Export complete"))
        content.duration = value
        hud.show(.toast(content))
    }
    // end-sample

    // sample: details
    static func details(_ hud: CastPresenter) {
        var request = CastPresentation.toast(String(localized: "Export complete · View report"))
        request.options.onTap = { handle in
            handle.dismiss()
            var report = CastContent(String(localized: "WAV · 48 kHz · 32 MB"), title: String(localized: "Export report"))
            report.actions = [CastAction(String(localized: "Done"))]
            hud.show(.alert(report))
        }
        hud.show(request)
    }
    // end-sample

    // sample: stack
    static func stack(_ hud: CastPresenter) {
        for name in [String(localized: "Prelude.wav"), String(localized: "Interview.m4a"), String(localized: "Finale.wav")] {
            var content = CastContent(String(localized: "\(name) is ready"))
            content.duration = .persistent
            content.actions = [
                CastAction(String(localized: "Mark as read · \(name)")) { handle in
                    handle.modify { $0.message = String(localized: "\(name) marked as read") }
                },
                CastAction(String(localized: "Dismiss \(name)")),
            ]
            hud.show(.toast(content))
        }
    }
    // end-sample

    // sample: transfer
    static func transfer(_ hud: CastPresenter) {
        let id = "download.interview"
        if let download = hud.find(id: id, kind: .toast) {
            download.update(.success(String(localized: "Download complete")))
        } else {
            var content = CastContent(String(localized: "Run again to finish the download"), title: String(localized: "Downloading interview"))
            content.progress = 0.45
            content.duration = .persistent
            hud.show(.toast(content), id: id)
        }
    }
    // end-sample

    // sample: undo
    static func undo(_ hud: CastPresenter) {
        var content = CastContent(String(localized: "Recording archived"))
        content.duration = .persistent
        content.actions = [CastAction(String(localized: "Undo archive")) { $0.update(.success(String(localized: "Recording restored"))) }]
        guard let handle = try? hud.show(.toast(content), id: "archive").get() else { return }
        handle.countdown(seconds: 6) { handle.update(.success(String(localized: "Archive complete"))) }
    }
    // end-sample

    // sample: countdown
    static func countdown(_ hud: CastPresenter) {
        var content = CastContent(String(localized: "Sending in five seconds"))
        content.duration = .persistent
        content.actions = [CastAction(String(localized: "Cancel sending")) { $0.update(.success(String(localized: "Send cancelled"))) }]
        guard let pending = try? hud.show(.toast(content)).get() else { return }
        pending.countdown(seconds: 5) { pending.update(.success(String(localized: "Recording sent"))) }
    }
    // end-sample

    // sample: swipe
    static func swipe(_ hud: CastPresenter, locked: Bool) {
        let message = locked
            ? String(localized: "Swipe dismissal is disabled. Use the Close button.")
            : String(localized: "Swipe up on this notification to close it.")
        var request = CastPresentation.toast(message)
        request.options.isRemovable = !locked
        request.model.duration = .persistent
        request.model.actions = [CastAction(String(localized: "Close"))]
        hud.show(request)
    }
    // end-sample

    // sample: layout
    static func layout(_ hud: CastPresenter, insets: String?, radius: CGFloat) {
        let message = String(localized: "The recording has been exported with its transcript.")
        var request = CastPresentation.toast(CastContent(message, title: String(localized: "Export report")))
        let inset: CGFloat = insets == "compact" ? 8 : (insets == "roomy" ? 32 : 16)
        request.options.nativeStyle.contentInsets = EdgeInsets(top: inset, leading: inset, bottom: inset, trailing: inset)
        request.options.nativeStyle.cornerRadius = radius
        hud.show(request)
    }
    // end-sample

    // sample: custom
    static func custom(_ hud: CastPresenter) {
        var content = CastContent()
        content.duration = .persistent
        content.actions = [CastAction(String(localized: "Close"))]
        hud.show(.toast(content), accessory: { _ in
            HStack(spacing: 12) {
                Image(systemName: "star.fill")
                    .padding(10).background(.indigo.opacity(0.18), in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading) {
                    Text("Custom notification").font(.headline)
                    Text("Arrange your own icon, title, and subtitle.").font(.caption)
                }
            }
        })
    }
    // end-sample

    // sample: alongsideCapsule
    static func alongsideCapsule(_ hud: CastPresenter, position: CastPosition) {
        var toast = CastContent(String(localized: "Export complete"))
        toast.duration = .seconds(6)
        let id = "guideline.coexist"
        hud.dismiss(id: id, kind: .toast)
        guard let banner = try? hud.show(.toast(toast), id: id).get() else { return }
        Task {
            do { try await Task.sleep(nanoseconds: 650_000_000) } catch { return }
            guard banner.isVisible else { return }
            var capsule = CastContent(String(localized: "Recording"))
            capsule.duration = .seconds(2)
            hud.show(.capsule(capsule, position: position), id: "guideline.coexist")
        }
    }
    // end-sample
}
