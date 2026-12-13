import SwiftUI

/// An instance stays alive through its native dismissal animation, independently of its handle.
@MainActor
final class CastSheetSession: Identifiable {
    let presenter: CastPresenter
    let entry: CastEntry
    let fullScreen: Bool
    let child = CastSheetSlot()
    /// Moving a live entry to another window creates a different native presentation.
    nonisolated let id = UUID()
    var wasOfferedToSystem = false

    init?(_ entry: CastEntry) {
        guard let presenter = entry.handle.owner else { return nil }
        self.presenter = presenter
        self.entry = entry
        #if os(macOS)
        fullScreen = false
        #else
        fullScreen = presenter.layout(for: entry)[\.sheetLayout] == .fullScreen
        #endif
    }
}
