#if os(iOS)
import Cast
import Testing
import UIKit

@MainActor
struct UIKitMigrationTests {
    @Test func packageIconsKeepLegacyNames() {
        for icon in ["windmill", "checkmark", "exclamationmark", "xmark", "rainbow", "rainbow.ring"] {
            #expect(UIImage(inCast: "cast." + icon) != nil)
            #expect(UIImage(inCast: "prohud." + icon) != nil)
        }
    }
}
#endif
