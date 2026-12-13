import Cast
import CoreText
import SwiftUI

@main
struct GuidelineApp: App {
    init() {
        for name in ["Fascinate-Regular", "FascinateInline-Regular"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }

    private var hostPlacement: CastHostPlacement {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--cast-local-host") { return .local }
        #endif
        return .window
    }

    var body: some Scene {
        WindowGroup("Guideline") {
            CastHost(placement: hostPlacement) { presenter in
                GuidelineCatalog(presenter: presenter)
            }
            #if os(macOS)
            .frame(minWidth: 480, minHeight: 560)
            #endif
        }
    }
}
