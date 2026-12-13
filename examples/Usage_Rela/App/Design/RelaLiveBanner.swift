import Cast
import SwiftUI

struct LiveNotice {
    let avatar: String
    let name: String
    let message: String
    var actions: [CastAction] = []

    var presentation: CastPresentation<Self> {
        var request = CastPresentation.toast(self)
        if !actions.isEmpty { request.options.duration = .persistent }
        return request
    }
}

struct RelaLiveBanner: View {
    let notice: LiveNotice
    let context: CastContext

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(notice.avatar).resizable().scaledToFill()
                    .frame(width: 44, height: 44).clipShape(Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(notice.name).font(.headline)
                    Text(notice.message).font(.subheadline).foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            if !notice.actions.isEmpty {
                RelaActions(actions: notice.actions, context: context, placement: .banner)
            }
        }
        .padding(16)
        .frame(maxWidth: 343, alignment: .leading)
        .background(RelaDesign.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(.primary.opacity(0.12))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("live.banner")
    }
}
