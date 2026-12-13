import SwiftUI

/// Keep headings and actions visible while a long message uses the remaining height.
struct CastModalMessage<Content: View>: View {
    let alignment: Alignment
    let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            text
            ScrollView {
                text.frame(maxWidth: .infinity, alignment: alignment)
            }
        }
    }

    private var text: some View {
        content.fixedSize(horizontal: false, vertical: true)
    }
}
