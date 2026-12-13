import SwiftUI

struct CastNativeSheet: View {
    @ObservedObject var overlay: CastOverlay
    @ObservedObject private var entry: CastEntry
    let session: CastSheetSession
    @State private var contentHeight: CGFloat = 0

    init(overlay: CastOverlay, session: CastSheetSession) {
        self.overlay = overlay
        self.session = session
        entry = session.entry
    }

    private var style: CastValues<CastNativeStyle> {
        session.presenter.nativeStyle(for: entry)
    }
    private var layout: CastValues<CastLayout> { session.presenter.layout(for: entry) }
    private var native: CastNativeCardLayout? {
        entry.presentation.model.card.nativeKind.map { CastNativeCardLayout(kind: $0, style: style) }
    }

    var body: some View {
        CastPresentationRoot(overlay: overlay, slot: session.child) {
            contents
                .padding(native?.insets ?? EdgeInsets())
                .frame(minWidth: style[\.minWidth], idealWidth: native?.maxWidth,
                       maxWidth: style[\.maxWidth], minHeight: style[\.minHeight],
                       maxHeight: style[\.maxHeight], alignment: .topLeading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    if height > 0 { contentHeight = height }
                }
                .frame(maxWidth: session.fullScreen ? .infinity : nil,
                       maxHeight: session.fullScreen ? .infinity : nil, alignment: .top)
        }
        #if os(iOS)
        .background { CastSheetFocus(overlay: overlay, entry: entry) }
        #endif
        .modifier(CastSheetBackground(material: style[\.material] ?? .glass))
        .presentationCornerRadius(style[\.cornerRadius])
        .modifier(CastSheetSizing(detents: layout[\.sheetDetents], fullScreen: session.fullScreen, contentHeight: contentHeight))
        .interactiveDismissDisabled(!entry.presentation.options.isRemovable || overlay.topModal?.presentation.kind == .alert)
    }

    @ViewBuilder private var contents: some View {
        let card = entry.presentation.model.card
        let context = CastContext(entry: entry, style: style)
        if entry.usesCustomCard {
            card.build(context).id(card.id).id(entry.id)
        } else {
            card.build(context)
        }
    }
}
