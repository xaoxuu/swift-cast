import Foundation

enum RelaGroup: String, CaseIterable {
    case capsule = "Capsule", alert = "Alert", sheet = "Sheet", toast = "Toast"

    var examples: [RelaExample] {
        switch self {
        case .capsule: [.broadcast, .queue, .capture]
        case .alert: [.unfollow, .kicked]
        case .sheet: [.seat]
        case .toast: [.invitation, .live, .network]
        }
    }
}

enum RelaExample: String, Identifiable {
    case broadcast, queue, capture, unfollow, kicked, seat, invitation, live, network
    var id: Self { self }

    var title: String {
        switch self {
        case .broadcast: "开播进度 · 顶部"
        case .queue: "主播开启排麦模式 · 中央"
        case .capture: "开启视频采集 · 底部"
        case .unfollow: "取关二次确认"
        case .kicked: "被踢出直播间"
        case .seat: "上麦确认"
        case .invitation: "好友邀请观看直播"
        case .live: "关注的主播开播"
        case .network: "网络错误与重试"
        }
    }

    var source: SampleSource {
        var calls = [rawValue]
        var styles: [String]
        var views: [String] = []
        switch self {
        case .broadcast, .capture:
            styles = ["capsule"]
        case .queue:
            calls.append("seat")
            styles = ["capsule", "sheet"]
            views = ["RelaRoomSheet", "RelaActions"]
        case .seat:
            styles = ["sheet"]
            views = ["RelaRoomSheet", "RelaActions"]
        case .unfollow, .kicked:
            styles = ["alert"]
            views = ["RelaConfirmationCard", "RelaActions"]
        case .invitation, .live:
            styles = ["notice"]
            views = ["RelaLiveBanner", "RelaActions"]
        case .network:
            styles = ["feedback"]
            views = ["RelaFeedbackToast"]
        }
        let configuration = SampleSource.File(name: "RelaDesign", regions: ["palette"] + styles)
        let install = SampleSource.File(name: "UsageRelaApp", regions: ["install"])
        return SampleSource("LiveRoomExamples", calls,
                            also: [configuration] + views.map { .init(name: $0, regions: []) } + [install])
    }
}
