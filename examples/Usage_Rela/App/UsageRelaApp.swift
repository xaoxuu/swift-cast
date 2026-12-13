import Cast
import SwiftUI

@main
struct UsageRelaApp: App {
    // sample: install
    init() {
        CastPresenter.defaultConfiguration = RelaDesign.configuration()
    }

    var body: some Scene {
        WindowGroup {
            CastHost { hud in RelaCatalog(presenter: hud) }
        }
    }
    // end-sample
}
