import Cast
import Foundation

/// Code and Run resolve the same recipe, including branches chosen by the card's controls.
@MainActor
struct GuidelineExample {
    typealias Run = @MainActor (CastPresenter) -> Void
    let source: SampleSource
    let run: Run

    static func resolve(card: GuidelineSpec.Card, values: [String: String], sequence: Int) -> Self {
        let anchor = (card.source ?? "").components(separatedBy: "#")
        let file = URL(fileURLWithPath: anchor.first ?? "").deletingPathExtension().lastPathComponent
        let region = anchor.last ?? ""
        let options = card.visibleOptions(values)
        let configuration = options.compactMap { option in values[option.key].map { "// \(option.key) = \($0)" } }
        func example(_ run: @escaping Run, file sourceFile: String? = nil, region selected: String? = nil, related: [String] = []) -> Self {
            var source = SampleSource(sourceFile ?? file, [selected ?? region] + related)
            if !configuration.isEmpty { source.configuration = configuration.joined(separator: "\n") }
            return Self(source: source, run: run)
        }
        var unavailable: Self { example(showUnavailable, file: "GuidelineExample", region: "unavailable") }

        let sample = values["sample"]
        switch card.source {
        case "CapsuleRecipes.swift#appearance":
            let position = position(values["position"])
            return example { CapsuleRecipes.appearance($0, position: position, icon: values["icon"],
                                                       duration: duration(values["duration"]), queued: values["queued"] == "true",
                                                       sequence: sequence) }
        case "CapsuleRecipes.swift#updateByID":
            return example { CapsuleRecipes.updateByID($0, sequence: sequence) }
        case "CapsuleRecipes.swift#downloadProgress":
            return example { CapsuleRecipes.downloadProgress($0, outcome: values["state"]) }
        case "CapsuleRecipes.swift#countdown":
            return example { CapsuleRecipes.countdown($0, seconds: 3) }
        case "CapsuleRecipes.swift#infiniteLoading":
            guard let style = values["style"], ["sfSymbol", "image"].contains(style) else { return unavailable }
            return example({ CapsuleRecipes.infiniteLoading($0, asset: style == "image",
                                                            clockwise: values["spinDirection"] == "clockwise",
                                                            period: number(values["spinSpeed"])) }, related: ["SpinningIcon"])
        case "CapsuleRecipes.swift#customAppearance":
            let label = options.first?.values.first { $0.value == sample }?.label.localized ?? ""
            return example { CapsuleRecipes.customAppearance($0, sample: sample, text: label) }
        case "CapsuleRecipes.swift#tapInteraction":
            return example(CapsuleRecipes.tapInteraction)

        case "AlertRecipes.swift#confirmActions":
            guard let composition = AlertRecipes.Composition(rawValue: values["content"] ?? "") else { return unavailable }
            return example({
                AlertRecipes.confirmActions($0, actions: values["actions"], composition: composition,
                                            material: values["material"], contentAlignment: values["contentAlignment"],
                                            buttonMaterial: values["buttonMaterial"],
                                            buttonStyle: values["buttonStyle"])
            }, related: ["Composition"])
        case "AlertRecipes.swift#duration":
            let seconds = number(values["duration"])
            if sample == "countdownActions" {
                return example({ AlertRecipes.countdownActions($0, seconds: seconds) }, region: "countdownActions")
            }
            return example { AlertRecipes.duration($0, seconds: seconds, showDetails: sample == "iconTitleMessage") }
        case "AlertRecipes.swift#editActions":
            return example(AlertRecipes.editActions)
        case "AlertRecipes.swift#stack":
            return example(AlertRecipes.stack)
        case "AlertRecipes.swift#retry":
            switch sample {
            case "retry": return example(AlertRecipes.retry)
            case "duringEntrance": return example(AlertRecipes.duringEntrance, region: "duringEntrance")
            case "autoClose": return example(AlertRecipes.autoClose, region: "autoClose")
            case "onDismiss": return example(AlertRecipes.onDismiss, region: "onDismiss")
            default: return unavailable
            }
        case "AlertRecipes.swift#contentLayout":
            return example { AlertRecipes.contentLayout($0, radius: number(values["cornerRadius"]), long: values["messageLength"] == "long") }
        case "AlertRecipes.swift#backdrop":
            return example { AlertRecipes.backdrop($0, dismiss: values["backdropTap"] == "dismiss") }

        case "SheetRecipes.swift#formats": return example(SheetRecipes.formats)
        case "SheetRecipes.swift#placement":
            let layouts: [String: CastSheetLayout] = ["automatic": .automatic, "detents": .automatic, "fullScreen": .fullScreen]
            guard let layout = layouts[values["layout"] ?? ""] else { return unavailable }
            return example { SheetRecipes.placement($0, layout: layout, resizable: values["layout"] == "detents") }
        case "SheetRecipes.swift#edges":
            return example { SheetRecipes.edges($0, material: sample ?? "standard") }
        case "SheetRecipes.swift#transcript": return example(SheetRecipes.transcript)
        case "SheetRecipes.swift#preview": return example(SheetRecipes.preview, related: ["ExpandablePreview"])
        case "SheetRecipes.swift#rename":
            if sample == "mixer" { return example(SheetRecipes.mixer, region: "mixer", related: ["MixSettings"]) }
            return example({ SheetRecipes.rename($0) }, related: ["RenameForm"])
        case "SheetRecipes.swift#background":
            if sample == "intercept" { return example(SheetRecipes.intercept, region: "intercept") }
            return example(SheetRecipes.background)
        case "SheetRecipes.swift#draft":
            if sample == "update" { return example(SheetRecipes.refresh, region: "refresh") }
            return example(SheetRecipes.draft, related: ["RenameForm", "DraftChild"])
        case "SheetRecipes.swift#stackEffect":
            return example { SheetRecipes.stackEffect($0, closeParent: sample == "closeParent") }
        case "SheetRecipes.swift#confirmDelete": return example(SheetRecipes.confirmDelete)

        case "ToastRecipes.swift#saved": return example(ToastRecipes.saved)
        case "ToastRecipes.swift#rich": return example(ToastRecipes.rich)
        case "ToastRecipes.swift#duration":
            return example { ToastRecipes.duration($0, value: duration(values["duration"])) }
        case "ToastRecipes.swift#details": return example(ToastRecipes.details)
        case "ToastRecipes.swift#stack": return example(ToastRecipes.stack)
        case "ToastRecipes.swift#transfer": return example(ToastRecipes.transfer)
        case "ToastRecipes.swift#undo":
            if sample == "countdown" { return example(ToastRecipes.countdown, region: "countdown") }
            return example(ToastRecipes.undo)
        case "ToastRecipes.swift#swipe":
            return example { ToastRecipes.swipe($0, locked: values["locked"] == "yes") }
        case "ToastRecipes.swift#layout":
            return example { ToastRecipes.layout($0, insets: values["contentInsets"], radius: number(values["cornerRadius"])) }
        case "ToastRecipes.swift#custom": return example(ToastRecipes.custom)
        case "ToastRecipes.swift#alongsideCapsule":
            return example { ToastRecipes.alongsideCapsule($0, position: position(values["capsulePosition"])) }
        default: return unavailable
        }
    }

    private static func number(_ value: String?) -> Double {
        Double(value?.drop(while: { !$0.isNumber }) ?? "") ?? 0
    }

    private static func duration(_ value: String?) -> CastDuration {
        switch value {
        case "infinite", "persistent": .persistent
        default: .seconds(number(value))
        }
    }

    private static func position(_ value: String?) -> CastPosition {
        switch value {
        case "middle": .middle
        case "bottom": .bottom
        default: .top
        }
    }

    // sample: unavailable
    private static func showUnavailable(_ hud: CastPresenter) {
        hud.show(.capsule(String(localized: "Not implemented yet")), id: "guideline.unavailable")
    }
    // end-sample
}
