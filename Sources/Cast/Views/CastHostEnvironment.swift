import SwiftUI

/// A card rendered outside its source hierarchy still needs the host's environment objects,
/// locale and appearance. Only cards belonging to this presenter observe these changes.
@MainActor
final class CastHostEnvironment: ObservableObject {
    @Published private var applied: EnvironmentValues?
    private var pending: EnvironmentValues?
    var values: EnvironmentValues? { pending ?? applied }

    func inherit(_ values: EnvironmentValues) {
        let scheduled = pending != nil
        pending = values
        guard !scheduled else { return }
        // The source view may be updating while a card in another hierarchy is already mounted.
        Task { @MainActor in
            applied = pending
            pending = nil
        }
    }
}

struct CastCardEnvironment: ViewModifier {
    @ObservedObject var source: CastHostEnvironment

    func body(content: Content) -> some View {
        let inherited = source.values
        return content.transformEnvironment(\.self) { destination in
            guard var values = inherited else { return }
            // The render surface manages which card can receive input in a modal stack.
            values.isEnabled = destination.isEnabled
            destination = values
        }
    }
}
