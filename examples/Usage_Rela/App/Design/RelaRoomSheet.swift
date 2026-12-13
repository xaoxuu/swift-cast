import Cast
import SwiftUI

struct RelaRoomSheet: View {
    let content: CastContent
    let context: CastContext
    var body: some View {
        VStack(spacing: 24) {
            ViewThatFits(in: .vertical) {
                information
                scrollableInformation
            }
            RelaActions(actions: content.actions, context: context, placement: .sheet)
                .layoutPriority(1)
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 8)
        .frame(maxWidth: 520)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("rela.sheet")
    }

    private var information: some View {
        VStack(spacing: 8) {
            if let symbol = content.symbol {
                Image(systemName: symbol)
                    .font(.title2.weight(.semibold)).foregroundStyle(RelaDesign.ink)
                    .frame(width: 52, height: 52).background(RelaDesign.brand, in: Circle())
                    .accessibilityHidden(true)
            }
            if let title = content.title { Text(title).font(.title3.weight(.semibold)) }
            if let message = content.message {
                Text(message).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var scrollableInformation: some View {
        ScrollView { information.frame(maxWidth: .infinity) }
    }

}
