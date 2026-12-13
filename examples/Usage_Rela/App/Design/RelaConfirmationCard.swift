import Cast
import SwiftUI

struct RelaConfirmationCard: View {
    let content: CastContent
    let context: CastContext

    var body: some View {
        VStack(spacing: 24) {
            context.nativeContent(content)
            RelaActions(actions: content.actions, context: context, placement: .dialog)
                .layoutPriority(1)
        }
        .padding(.top, 32)
        .padding([.horizontal, .bottom], 16)
        .frame(maxWidth: 300)
        .background(RelaDesign.surface, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("rela.alert")
    }
}
