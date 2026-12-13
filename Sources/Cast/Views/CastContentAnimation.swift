import SwiftUI

/// Supply the container's default update animation to all content changes, including
/// asynchronous images and state owned by a custom card. Explicit transactions take priority.
struct CastContentAnimation: ViewModifier {
    let animation: Animation?

    func body(content: Content) -> some View {
        content.transaction { transaction in
            guard !transaction.disablesAnimations, transaction.animation == nil else { return }
            transaction.animation = animation
        }
    }
}
