import Cast
import SwiftUI

@MainActor
enum AlertRecipes {
    // sample: confirmActions
    static func confirmActions(_ hud: CastPresenter, actions: String?, composition: Composition,
                               material: String?, contentAlignment: String?, buttonMaterial: String?, buttonStyle: String?) {
        CastPresenter.defaultConfiguration[native: .alert].contentAlignment = contentAlignment == "leading" ? .leading : .center
        var content = CastContent()
        if [.iconOnly, .iconText, .iconTitleMessage].contains(composition) {
            content.icon = Image("demo.note")
        }
        if [.titleOnly, .titleMessage, .iconTitleMessage].contains(composition) {
            content.title = String(localized: "This is the title")
        }
        if [.messageOnly, .titleMessage, .iconText, .iconTitleMessage].contains(composition) {
            content.message = String(localized: "This is the message. Try different content combinations and button styles.")
        }
        if actions != "confirmOnly" {
            content.actions.append(CastAction(String(localized: "Cancel"), role: .cancel))
        }
        let destructive = actions == "cancelDestructive"
        content.actions.append(CastAction(destructive ? String(localized: "Delete") : String(localized: "Confirm"),
                                          role: destructive ? .destructive : nil, id: "confirm"))
        var request = CastPresentation.alert(content)
        switch material {
        case "blur": request.options.nativeStyle.material = .blur
        case "solid": request.options.nativeStyle.material = .solid(Color("CardBackground"))
        default: request.options.nativeStyle.material = .glass
        }
        let actionMaterial: CastButtonStyle.Material
        switch buttonMaterial {
        case "glass": actionMaterial = .glass
        case "custom":
            actionMaterial = .custom { button, colors in
                button.label
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
                    .foregroundStyle(colors.foreground)
                    .background(colors.background, in: RoundedRectangle(cornerRadius: 12))
                    .opacity(button.isPressed ? 0.65 : 1)
            }
        default: actionMaterial = .solid
        }
        CastPresenter.defaultConfiguration[native: .alert].actionAppearance = .init(material: actionMaterial, colorStyle: .gray)
        let colors: CastButtonStyle.ColorStyle
        switch buttonStyle {
        case "tinted": colors = .tinted
        case "gray": colors = .gray
        case "destructive": colors = .destructive
        case "filled": colors = .filled(.indigo)
        case "light": colors = .light(.teal)
        case "plain": colors = .plain(.blue)
        default: colors = destructive ? .destructive : .gray
        }
        request.options.nativeStyle.actionAppearances["confirm"] = .init(colorStyle: colors)
        hud.show(request)
    }
    // end-sample

    // sample: Composition
    enum Composition: String {
        case titleOnly, messageOnly, titleMessage, iconOnly, iconText, iconTitleMessage
    }
    // end-sample

    // sample: duration
    static func duration(_ hud: CastPresenter, seconds: TimeInterval, showDetails: Bool) {
        var content = CastContent(title: String(localized: "Export complete"))
        content.symbol = "checkmark.circle.fill"
        if showDetails {
            content.message = String(localized: "The recording has been exported with its transcript.")
        }
        content.duration = .seconds(seconds)
        hud.show(.alert(content))
    }
    // end-sample

    // sample: countdownActions
    static func countdownActions(_ hud: CastPresenter, seconds: TimeInterval) {
        var content = CastContent(title: String(localized: "Closes when the countdown ends"))
        content.duration = .persistent
        content.actions = [
            CastAction(String(localized: "Cancel"), role: .cancel),
            CastAction(String(localized: "Confirm")),
        ]
        guard let handle = try? hud.show(.alert(content)).get() else { return }
        handle.countdown(seconds: seconds) { handle.dismiss() }
    }
    // end-sample

    // sample: editActions
    static func editActions(_ hud: CastPresenter) {
        var card = CastContent(String(localized: "Add a button, then tap it to change its text and disable it."),
                               title: String(localized: "Add, edit, and remove buttons"))
        card.actions = [CastAction(String(localized: "Add a button at the top"), id: "insert") { handle in
            handle.modify { content in
                guard !content.actions.contains(where: { $0.identifier == "editable" }) else { return }
                content.actions.insert(CastAction(String(localized: "Change this button's text"), id: "editable") { handle in
                    handle.modify { content in
                        guard let i = content.actions.firstIndex(where: { $0.identifier == "editable" }) else { return }
                        content.actions[i].title = String(localized: "Changed (disabled)")
                        content.actions[i].isEnabled = false
                    }
                }, at: 0)
            }
        }, CastAction(String(localized: "Keep only the Close button"), id: "clear") { handle in
            handle.modify {
                $0.actions.removeAll { $0.identifier != "close" }
                $0.message = String(localized: "Other buttons removed.")
            }
        }, CastAction(String(localized: "Close"), role: .cancel, id: "close")]
        var request = CastPresentation.alert(card)
        request.options.nativeStyle.actionAppearances["editable"] = .light(.teal)
        hud.show(request)
    }
    // end-sample

    // sample: stack
    static func stack(_ hud: CastPresenter) {
        @MainActor func showLayer(_ level: Int) {
            var content = CastContent(
                String(localized: "Each new alert appears over the previous one without darkening the backdrop."),
                title: String(localized: "Alert \(level)")
            )
            content.actions = [
                CastAction(String(localized: "Show another alert")) { _ in showLayer(level + 1) },
                CastAction(String(localized: "Close this alert"), role: .cancel),
            ]
            hud.show(.alert(content))
        }
        showLayer(1)
    }
    // end-sample

    // sample: retry
    static func retry(_ hud: CastPresenter) {
        var content = CastContent(String(localized: "Tap Retry to watch this alert change from loading to success."), title: String(localized: "Loading failed"))
        content.actions = [
            CastAction(String(localized: "Cancel"), role: .cancel),
            CastAction(String(localized: "Retry"), id: "retry") { handle in
                handle.update(.loading(String(localized: "Loading")))
                handle.countdown(seconds: 3) { handle.update(.success(String(localized: "Loading complete"))) }
            },
        ]
        var request = CastPresentation.alert(content)
        request.options.nativeStyle.actionAppearances["retry"] = .tinted
        hud.show(request, id: "alert.retry")
    }
    // end-sample

    // sample: duringEntrance
    static func duringEntrance(_ hud: CastPresenter) {
        let request = CastPresentation.alert(CastContent(String(localized: "Appearing")))
        guard let handle = try? hud.show(request, id: "alert.entrance").get() else { return }
        Task {
            do { try await Task.sleep(nanoseconds: 150_000_000) } catch { return }
            handle.modify {
                $0.title = String(localized: "Content updated")
                $0.message = String(localized: "The title, message, and button were added while the alert was appearing.")
                $0.actions = [CastAction(String(localized: "Close"))]
            }
        }
    }
    // end-sample

    // sample: autoClose
    static func autoClose(_ hud: CastPresenter) {
        var content = CastContent.success(String(localized: "Backup complete"))
        content.duration = .seconds(4)
        content.actions = [CastAction(String(localized: "Close now"))]
        hud.show(.alert(content), id: "backup.complete")
    }
    // end-sample

    // sample: onDismiss
    static func onDismiss(_ hud: CastPresenter) {
        var status = CastContent(String(localized: "Waiting for the alert to close"))
        status.duration = .persistent
        guard let indicator = try? hud.show(.capsule(status), id: "alert.related-status").get() else { return }
        var request = CastPresentation.alert(CastContent(String(localized: "Close this alert or wait five seconds. Its dismissal callback also closes the Capsule."), title: String(localized: "Dismissal callback")))
        request.model.duration = .seconds(5)
        request.model.actions = [CastAction(String(localized: "Close"))]
        request.options.onDismiss = { indicator.dismiss() }
        hud.show(request, id: "alert.dismissal-callback")
    }
    // end-sample

    // sample: contentLayout
    static func contentLayout(_ hud: CastPresenter, radius: CGFloat, long: Bool) {
        let message = String(localized: "This sample text shows how a message wraps and scrolls within the card.")
        let paragraphs = long ? Array(repeating: message, count: 24).joined(separator: "\n\n") : message
        var request = CastPresentation.alert(CastContent(paragraphs, title: String(localized: "Text layout")))
        request.options.nativeStyle.cornerRadius = radius
        request.options.nativeStyle.maxHeight = 320
        request.model.actions = [CastAction(String(localized: "Done"))]
        hud.show(request)
    }
    // end-sample

    // sample: backdrop
    static func backdrop(_ hud: CastPresenter, dismiss: Bool) {
        let message = dismiss
            ? String(localized: "Tap outside the alert or use Close to dismiss it.")
            : String(localized: "Tapping outside does not close this alert. Use the Close button.")
        var request = CastPresentation.alert(CastContent(message))
        if dismiss { request.options.onBackgroundTap = { $0.dismiss() } }
        request.model.actions = [CastAction(String(localized: "Close"))]
        hud.show(request)
    }
    // end-sample
}

