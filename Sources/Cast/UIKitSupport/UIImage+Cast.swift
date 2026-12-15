#if os(iOS)
import UIKit

/// Image initializers for assets bundled with Cast.
///
/// **简体中文** 从 Cast 资源包加载图像的初始化器。
///
/// **繁體中文** 從 Cast 資源套件載入影像的初始化器。
extension UIImage {
    /// Creates an image from the Cast resource bundle, returning `nil` if unavailable.
    ///
    /// **简体中文** 从 Cast 资源包创建图像，资源不可用时返回 `nil`。
    ///
    /// **繁體中文** 從 Cast 資源套件建立影像，資源無法使用時回傳 `nil`。
    ///
    /// - Parameter named: The asset name. Cast maps the legacy `prohud.` prefix to `cast.`.
    ///   **简** 资源名。Cast 将旧前缀 `prohud.` 映射为 `cast.`。
    ///   **繁** 資源名稱。Cast 會將舊前綴 `prohud.` 對應至 `cast.`。
    public convenience init?(inCast named: String) {
        let resource = named.hasPrefix("prohud.") ? "cast." + named.dropFirst("prohud.".count) : named
        self.init(named: resource, in: .module, with: .none)
    }

    /// Creates an image using the legacy initializer, returning `nil` if unavailable.
    ///
    /// **简体中文** 通过旧初始化器创建图像，资源不可用时返回 `nil`。
    ///
    /// **繁體中文** 透過舊初始化器建立影像，資源無法使用時回傳 `nil`。
    ///
    /// - Parameter named: The asset name to pass to `init(inCast:)` when migrating.
    ///   **简** 迁移时传给 `init(inCast:)` 的资源名。
    ///   **繁** 遷移時傳給 `init(inCast:)` 的資源名稱。
    @available(*, deprecated, renamed: "init(inCast:)")
    public convenience init?(inProHUD named: String) {
        self.init(inCast: named)
    }
}
#endif
