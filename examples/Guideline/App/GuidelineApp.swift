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

    #if DEBUG
    private var testColorScheme: ColorScheme? {
        switch UserDefaults.standard.string(forKey: "CastTestAppearance") {
        case "light": .light
        case "dark": .dark
        default: nil
        }
    }
    #endif

    var body: some Scene {
        WindowGroup("Guideline") {
            CastHost(placement: hostPlacement) { presenter in
                GuidelineCatalog(presenter: presenter)
            }
            #if DEBUG
            .preferredColorScheme(testColorScheme)
            #endif
            #if os(macOS)
            .frame(minWidth: 480, minHeight: 560)
            #endif
        }
    }
}
