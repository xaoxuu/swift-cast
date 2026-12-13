import SwiftUI
import Testing
@testable import Cast

#if os(macOS)
import AppKit
#endif

@MainActor
struct ButtonStyleTests {
    nonisolated static let colors: [CastButtonStyle.ColorStyle] = [
        .tinted, .gray, .destructive, .filled(.purple), .light(.orange), .plain(.green),
    ]

    @Test(arguments: colors)
    func colorOverridesKeepTheConfiguredMaterial(_ colors: CastButtonStyle.ColorStyle) throws {
        let original = CastPresenter.defaultConfiguration
        defer { CastPresenter.defaultConfiguration = original }
        let presenter = CastPresenter()
        let action = CastAction("Retry", id: "retry")

        for kind in [CastKind.alert, .sheet, .toast] {
            CastPresenter.defaultConfiguration[native: kind].actionAppearance = .init(material: .solid, colorStyle: .gray)
            var request = CastPresentation(kind, CastContent("Retry in place"))
            request.model.actions = [action]
            request.options.nativeStyle.actionAppearances["retry"] = .init(colorStyle: colors)
            let handle = try presenter.show(request, id: "retry").get()
            let entry = try #require(presenter.entry(id: "retry", kind: kind))
            var resolved = presenter.nativeStyle(for: entry).appearance(for: action, default: .glass)
            guard case .solid = resolved.material else {
                Issue.record("Color override lost the global solid material")
                return
            }
            #expect(resolved.colorStyle == colors)

            presenter.configuration[native: kind].actionAppearance = .init(material: .glass)
            resolved = presenter.nativeStyle(for: entry).appearance(for: action, default: .solid(.black))
            guard case .glass = resolved.material else {
                Issue.record("Host glass material was overridden by a color")
                return
            }
            #expect(resolved.colorStyle == colors)

            request.options.nativeStyle.actionAppearances["retry"]?.material = .solid
            let updated = try presenter.show(request, id: "retry").get()
            #expect(updated === handle)
            resolved = presenter.nativeStyle(for: entry).appearance(for: action, default: .glass)
            guard case .solid = resolved.material else {
                Issue.record("Explicit button material must win")
                return
            }
            #expect(resolved.colorStyle == colors)
            handle.dismiss()
        }
    }

    @Test func eachButtonFieldFollowsScopeAndIDPrecedence() throws {
        let original = CastPresenter.defaultConfiguration
        defer { CastPresenter.defaultConfiguration = original }
        let presenter = CastPresenter()
        let action = CastAction("Save", id: "save")
        CastPresenter.defaultConfiguration[native: .alert].actionAppearance = .init(material: .solid, colorStyle: .gray)
        CastPresenter.defaultConfiguration[native: .alert].actionAppearances["save"] = .tinted
        presenter.configuration[native: .alert].actionAppearance = .init(material: .glass, colorStyle: .light(.orange))
        presenter.configuration[native: .alert].actionAppearances["save"] = .filled(.purple)
        var request = CastPresentation.alert(CastContent("Save draft"))
        request.model.actions = [action]
        request.options.nativeStyle.actionAppearance = .destructive
        request.options.nativeStyle.actionAppearances["save"] = .init(material: .solid)
        let handle = try presenter.show(request, id: "draft").get()
        defer { handle.dismiss() }
        let entry = try #require(presenter.entry(id: "draft", kind: .alert))
        var resolved = presenter.nativeStyle(for: entry).appearance(for: action, default: .glass)
        guard case .solid = resolved.material else {
            Issue.record("Button material must override the host")
            return
        }
        #expect(resolved.colorStyle == .destructive)

        request.options.nativeStyle.actionAppearances["save"] = .plain(.green)
        _ = try presenter.show(request, id: "draft").get()
        resolved = presenter.nativeStyle(for: entry).appearance(for: action, default: .solid(.black))
        guard case .glass = resolved.material else {
            Issue.record("Omitted material must inherit from the host")
            return
        }
        #expect(resolved.colorStyle == .plain(.green))

        request.options.nativeStyle.actionAppearance = nil
        request.options.nativeStyle.actionAppearances = [:]
        _ = try presenter.show(request, id: "draft").get()
        resolved = presenter.nativeStyle(for: entry).appearance(for: action, default: .glass)
        #expect(resolved.colorStyle == .filled(.purple))
        presenter.configuration[native: .alert] = CastNativeStyle()
        resolved = presenter.nativeStyle(for: entry).appearance(for: action, default: .glass)
        #expect(resolved.colorStyle == .tinted)
    }

    #if os(macOS)
    @Test func colorChangesPreserveEachMaterialsButtonSize() {
        _ = NSApplication.shared
        for material in [CastButtonStyle.Material.solid, .glass] {
            var reference: CGSize?
            for colors in Self.colors {
                let button = SwiftUI.Button {} label: {
                    Text("Retry").font(.body).frame(maxWidth: .infinity)
                }
                .buttonStyle(CastButtonStyle(material: material, colorStyle: colors))
                .controlSize(.large)
                .frame(width: 140)
                let size = NSHostingView(rootView: button).fittingSize
                if let reference {
                    #expect(abs(size.width - reference.width) < 0.5)
                    #expect(abs(size.height - reference.height) < 0.5, "\(material), \(colors), \(size), expected \(reference)")
                } else { reference = size }
            }
        }
    }
    #endif
}
