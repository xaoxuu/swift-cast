import SwiftUI

/// The host measures its container before any card is moved or scaled.
struct CastContainerBounds: PreferenceKey {
    static let defaultValue: CGRect? = nil
    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) { value = nextValue() ?? value }
}
