import Cast
import SwiftUI

@MainActor
enum SheetRecipes {
    // sample: formats
    static func formats(_ hud: CastPresenter) {
        var content = CastContent(title: String(localized: "Select an export format"))
        content.actions = ["WAV", "AAC", "FLAC"].map { format in
            CastAction(format) { handle in
                handle.dismiss()
                hud.show(.toast(String(localized: "Selected \(format)")))
            }
        }
        content.actions.append(CastAction(String(localized: "Cancel"), role: .cancel))
        hud.show(.sheet(content))
    }
    // end-sample

    // sample: placement
    static func placement(_ hud: CastPresenter, layout: CastSheetLayout, resizable: Bool = false) {
        var request = CastPresentation.sheet(CastContent(String(localized: "Compare content fitting, medium and large detents, and full screen."), title: String(localized: "Sheet placement")))
        request.options.layout.sheetLayout = layout
        if resizable { request.options.layout.sheetDetents = [.medium, .large] }
        request.model.actions = [CastAction(String(localized: "Dismiss sheet"))]
        hud.show(request)
    }
    // end-sample

    // sample: edges
    static func edges(_ hud: CastPresenter, material: String) {
        var request = CastPresentation.sheet(CastContent(String(localized: "The background fills the native sheet. Drag down or use the button to close it."), title: String(localized: "Sheet material")))
        switch material {
        case "blur": request.options.nativeStyle.material = .blur
        case "solid": request.options.nativeStyle.material = .solid(.indigo.opacity(0.25))
        case "gradient":
            request.options.nativeStyle.material = .custom(AnyShapeStyle(
                LinearGradient(colors: [.cyan.opacity(0.4), .purple.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing)))
        case "clearCard": request.options.nativeStyle.background = AnyShapeStyle(Color.clear)
        case "rounded": request.options.nativeStyle.cornerRadius = 48
        default: request.options.nativeStyle.material = .glass
        }
        request.model.actions = [CastAction(String(localized: "Dismiss sheet"))]
        hud.show(request)
    }
    // end-sample

    // sample: transcript
    static func transcript(_ hud: CastPresenter) {
        let paragraphs = (1...32).map { String(localized: "Paragraph \($0) · Review the ambience, pace, and speaker markers.") }
        var request = CastPresentation.sheet(CastContent(paragraphs.joined(separator: "\n\n"), title: String(localized: "Live transcript")))
        request.options.nativeStyle.maxHeight = 360
        request.model.actions = [CastAction(String(localized: "Finished reading"))]
        hud.show(request)
    }
    // end-sample

    // sample: preview
    static func preview(_ hud: CastPresenter) {
        var content = CastContent()
        content.actions = [CastAction(String(localized: "Dismiss"))]
        hud.show(.sheet(content), accessory: { _ in
            ExpandablePreview()
        })
    }
    // end-sample

    // sample: rename
    static func rename(_ hud: CastPresenter, colored: Bool = false) {
        var request = CastPresentation.sheet(CastContent())
        if colored { request.options.nativeStyle.material = .solid(.indigo.opacity(0.25)) }
        hud.show(request, id: "rename.form", accessory: { context in
            RenameForm(context: context, notify: {
                var toast = CastContent(String(localized: "You can keep typing"))
                toast.actions = [CastAction(String(localized: "Dismiss notification"))]
                hud.show(.toast(toast))
            }, showAlert: {
                var prompt = CastContent(title: String(localized: "Keep editing?"))
                prompt.actions = [CastAction(String(localized: "Keep"))]
                hud.show(.alert(prompt))
            }, restyle: { colored in
                rename(hud, colored: colored)
            }) { name in
                context.dismiss()
                hud.show(.toast(String(localized: "New name · \(name)")))
            }
        })
    }
    // end-sample

    // sample: mixer
    static func mixer(_ hud: CastPresenter) {
        hud.show(.sheet(CastContent()), accessory: { context in
            MixSettings(context: context) { mode, normalize in
                context.dismiss()
                let status = normalize ? String(localized: "Normalization on") : String(localized: "Normalization off")
                hud.show(.toast("\(mode) · \(status)"))
            }
        })
    }
    // end-sample

    // sample: background
    static func background(_ hud: CastPresenter) {
        var request = CastPresentation.sheet(CastContent(String(localized: "Drag down to close this native sheet."), title: String(localized: "Background dismissal")))
        request.model.actions = [CastAction(String(localized: "Close"))]
        hud.show(request)
    }
    // end-sample

    // sample: intercept
    static func intercept(_ hud: CastPresenter) {
        var request = CastPresentation.sheet(CastContent(String(localized: "Interactive dismissal is disabled. Use Close to dismiss this sheet."), title: String(localized: "Dismissal prevented")))
        request.options.isRemovable = false
        request.model.actions = [CastAction(String(localized: "Close"))]
        hud.show(request)
    }
    // end-sample

    // sample: draft
    static func draft(_ hud: CastPresenter) {
        hud.openSheet(id: "rename.draft") {
            var card = CastContent()
            card.actions = [
                CastAction(String(localized: "Show this sheet again"), id: "reopen") { _ in draft(hud) },
                CastAction(String(localized: "Open second sheet")) { _ in
                    hud.show(.sheet(CastContent()), card: { _, _ in DraftChild() })
                },
            ]
            return .sheet(card).accessory { context in
                RenameForm(context: context) { name in
                    context.dismiss()
                    hud.show(.toast(.success(name)))
                }
            }
        }
    }
    // end-sample

    // sample: refresh
    static func refresh(_ hud: CastPresenter) {
        let id = "sheet.update"
        var content = CastContent(String(localized: "Use the button to find this sheet by ID and update its content."), title: String(localized: "Before the update"))
        content.actions = [
            CastAction(String(localized: "Update this sheet")) { _ in
                var updated = CastContent(String(localized: "The same sheet was updated without opening another one."), title: String(localized: "Content updated"))
                updated.actions = [
                    CastAction(String(localized: "Close and reopen")) { handle in
                        handle.dismiss()
                        refresh(hud)
                    },
                    CastAction(String(localized: "Close")),
                ]
                hud.find(id: id, kind: .sheet)?.update(updated)
            },
            CastAction(String(localized: "Close")),
        ]
        hud.show(.sheet(content), id: id)
    }
    // end-sample

    // sample: stackEffect
    static func stackEffect(_ hud: CastPresenter, closeParent: Bool) {
        var base = CastContent(String(localized: "Open a native child sheet, then return to this one."), title: String(localized: "Sheet 1"))
        base.actions = [
            CastAction(String(localized: "Open second sheet")) { parent in
                var request = CastPresentation.sheet(CastContent(String(localized: "Close this layer to continue using the first sheet."), title: String(localized: "Sheet 2")))
                request.model.actions = [CastAction(String(localized: "Back to the first sheet"))]
                if closeParent {
                    request.model.actions.append(CastAction(String(localized: "Close both sheets")) { _ in parent.dismiss() })
                }
                hud.show(request)
            },
            CastAction(String(localized: "Close")),
        ]
        hud.show(.sheet(base))
    }
    // end-sample

    // sample: confirmDelete
    static func confirmDelete(_ hud: CastPresenter) {
        var sheet = CastContent(String(localized: "Untitled recording"), title: String(localized: "Draft"))
        sheet.actions = [
            CastAction(String(localized: "Remove draft")) { panel in
                var alert = CastContent(String(localized: "Remove this sample draft?"))
                alert.actions = [
                    CastAction(String(localized: "Keep"), role: .cancel),
                    CastAction(String(localized: "Confirm removal"), role: .destructive) { dialog in
                        dialog.dismiss()
                        panel.dismiss()
                        hud.show(.toast(String(localized: "Draft removed")))
                    },
                ]
                hud.show(.alert(alert))
            },
            CastAction(String(localized: "Close")),
        ]
        hud.show(.sheet(sheet))
    }
    // end-sample
}

// sample: DraftChild
private struct DraftChild: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("Sheet 2").font(.headline)
            SwiftUI.Button("Back to the first sheet") { dismiss() }
        }
        .padding()
    }
}
// end-sample

// sample: ExpandablePreview
private struct ExpandablePreview: View {
    @State private var expanded = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Clip preview", systemImage: "waveform").font(.headline)
            HStack(alignment: .center, spacing: 2) {
                ForEach(0..<28, id: \.self) { index in
                    SwiftUI.Capsule().fill(.teal)
                        .frame(maxWidth: 6)
                        .frame(height: CGFloat(8 + index * 17 % 34))
                }
            }
            Text("Field sample · 00:18").font(.caption)
            if expanded { Color.teal.opacity(0.15).frame(height: 160) }
            SwiftUI.Button("Resize preview") { expanded.toggle() }
        }
    }
}
// end-sample

// sample: MixSettings
private struct MixSettings: View {
    let context: CastContext
    let save: (String, Bool) -> Void
    @State private var stereo = true
    @State private var normalize = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Mix settings").font(.headline)
            Toggle("Stereo", isOn: $stereo)
            Toggle("Normalize loudness", isOn: $normalize)
            context.nativeActions([
                CastAction(String(localized: "Save mix"), id: "save") { _ in
                    save(stereo ? String(localized: "Stereo") : String(localized: "Mono"), normalize)
                },
                CastAction(String(localized: "Cancel"), role: .cancel, id: "cancel"),
            ])
        }
    }
}
// end-sample

// sample: RenameForm
private struct RenameForm: View {
    let context: CastContext
    var notify: (() -> Void)? = nil
    var showAlert: (() -> Void)? = nil
    var restyle: ((Bool) -> Void)? = nil
    @State private var colored = false
    let save: (String) -> Void
    @State private var name = String(localized: "Field recording")
    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Rename").font(.headline)
            TextField("Filename", text: $name)
            if let notify, let showAlert {
                HStack {
                    SwiftUI.Button("Show notification", action: notify)
                    SwiftUI.Button("Show alert", action: showAlert)
                }
            }
            if let restyle {
                SwiftUI.Button("Change sheet material") { colored.toggle(); restyle(colored) }
            }
            context.nativeActions([
                CastAction(String(localized: "Save name"), id: "save", isEnabled: !trimmed.isEmpty) { _ in save(trimmed) },
                CastAction(String(localized: "Cancel"), role: .cancel, id: "cancel"),
            ])
        }
    }
}
// end-sample
