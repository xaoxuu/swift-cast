import Cast
import SwiftUI

@MainActor
enum RelaDesign {
    // sample: palette
    static let brand = Color(red: 20 / 255, green: 204 / 255, blue: 204 / 255)
    static let ink = Color(red: 29 / 255, green: 39 / 255, blue: 43 / 255)
    static let error = Color(red: 1, green: 71 / 255, blue: 74 / 255)
    static let toastSurface = Color.black.opacity(0.8)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let neutral = Color(uiColor: .tertiarySystemFill)
    // end-sample

    static func configuration() -> CastConfiguration {
        var theme = CastConfiguration()
        // sample: capsule
        theme[native: .capsule].background = AnyShapeStyle(toastSurface)
        theme[native: .capsule].titleFont = .subheadline.weight(.semibold)
        theme[native: .capsule].titleColor = .white
        theme[native: .capsule].tint = brand
        theme[native: .capsule].iconSize = 20
        theme[native: .capsule].minHeight = 44
        // end-sample

        // sample: feedback
        theme[layout: .toast].defaultDuration = .seconds(4)
        theme.register(.toast, for: CastContent.self, when: { content, _ in content.status != nil }) { content, context in
            RelaFeedbackToast(content: content, context: context)
        }
        // end-sample
        // sample: notice
        theme.register(.toast, for: LiveNotice.self) { notice, context in
            RelaLiveBanner(notice: notice, context: context)
        }
        // end-sample
        // sample: alert
        theme[native: .alert].contentAlignment = .center
        theme[native: .alert].spacing = 2
        theme[native: .alert].textSpacing = 4
        theme[native: .alert].titleFont = .headline
        theme[native: .alert].messageFont = .subheadline
        theme[native: .alert].messageColor = .primary
        theme.register(.alert, for: CastContent.self) { content, context in
            RelaConfirmationCard(content: content, context: context)
        }
        // end-sample
        // sample: sheet
        theme[native: .sheet].material = .glass
        theme[native: .sheet].cornerRadius = 24
        theme[native: .sheet].maxWidth = 520
        theme.register(.sheet, for: CastContent.self) { content, context in
            RelaRoomSheet(content: content, context: context)
        }
        // end-sample
        return theme
    }
}
