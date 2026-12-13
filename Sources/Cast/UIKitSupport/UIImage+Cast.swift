#if os(iOS)
import UIKit

extension UIImage {
    public convenience init?(inCast named: String) {
        let resource = named.hasPrefix("prohud.") ? "cast." + named.dropFirst("prohud.".count) : named
        self.init(named: resource, in: .module, with: .none)
    }

    @available(*, deprecated, renamed: "init(inCast:)")
    public convenience init?(inProHUD named: String) {
        self.init(inCast: named)
    }
}
#endif
