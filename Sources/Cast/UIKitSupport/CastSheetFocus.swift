#if os(iOS)
import Combine
import SwiftUI
import UIKit

/// A Cast Alert temporarily disables the sheet, which makes UIKit resign the editing field.
struct CastSheetFocus: UIViewRepresentable {
    @ObservedObject var overlay: CastOverlay
    let entry: CastEntry

    func makeUIView(context: Context) -> Observer {
        let observer = Observer()
        observer.isUserInteractionEnabled = false
        observer.accessibilityElementsHidden = true
        observer.observation = overlay.$entries.sink { [weak observer, weak entry] entries in
            guard let observer, let entry,
                  entries.last(where: { $0.presentation.kind == .sheet }) === entry else {
                observer?.editingField = nil
                return
            }
            // Capture the responder before SwiftUI propagates the disabled environment.
            if observer.editingField == nil, entries.contains(where: { $0.presentation.kind == .alert }) {
                observer.editingField = observer.window.flatMap(observer.textResponder)
            }
        }
        return observer
    }

    func updateUIView(_ observer: Observer, context: Context) {
        guard overlay.topModal === entry, let field = observer.editingField else { return }
        Task { @MainActor [weak observer, weak field] in
            guard let observer, let field, let window = observer.window,
                  field.window === window, overlay.topModal === entry,
                  observer.editingField === field else { return }
            observer.editingField = nil
            if observer.textResponder(in: window) == nil { field.becomeFirstResponder() }
        }
    }

    final class Observer: UIView {
        weak var editingField: UIView?
        var observation: AnyCancellable?

        func textResponder(in view: UIView) -> UIView? {
            if view.isFirstResponder, view is any UIKeyInput { return view }
            for child in view.subviews {
                if let responder = textResponder(in: child) { return responder }
            }
            return nil
        }
    }
}
#endif
