import Cast
import SwiftUI

/// Each window owns its sample events and the presenter that displays their results.
@MainActor
final class LiveRoomExamples: ObservableObject {
    enum MicQueue: Equatable {
        case closed, open, waiting(ahead: Int), called
    }

    let hud: CastPresenter
    @Published private(set) var results: [RelaExample: String] = [:]
    @Published private(set) var queue = MicQueue.closed
    private var broadcastTask: Task<Void, Never>?

    init(presenter: CastPresenter) { hud = presenter }
    deinit { broadcastTask?.cancel() }

    func run(_ example: RelaExample) {
        switch example {
        case .broadcast: startBroadcast()
        case .queue: showQueueMode()
        case .capture: startCapture()
        case .unfollow: confirmUnfollow()
        case .kicked: showRemoval()
        case .seat: confirmSeat(from: .seat)
        case .invitation: inviteToWatch()
        case .live: notifyLive()
        case .network: showNetworkFailure()
        }
    }

    // sample: broadcast
    private func startBroadcast() {
        broadcastTask?.cancel()
        var preparing = CastContent("正在准备开播")
        preparing.progress = 0.25
        preparing.duration = .persistent
        guard case .success(let handle) = hud.show(.capsule(preparing, position: .top), id: "broadcast.start") else { return }
        results[.broadcast] = "准备中"

        broadcastTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: 1_200_000_000)
                var connecting = CastContent("正在连接直播服务")
                connecting.progress = 0.75
                connecting.duration = .persistent
                guard case .success = handle.update(connecting) else { return }
                self?.results[.broadcast] = "连接中"

                try await Task.sleep(nanoseconds: 1_500_000_000)
                guard case .success = handle.update(.success("已开播")) else { return }
                self?.results[.broadcast] = "已开播"
            } catch {
                // Replaying the sample or closing its window ends this simulated broadcast.
                return
            }
        }
    }
    // end-sample

    // sample: queue
    private func showQueueMode() {
        if case .waiting(let ahead) = queue {
            showQueuePosition(ahead)
            return
        }
        queue = .open
        results[.queue] = "可申请排麦"
        hud.show(.capsule("主播开启了排麦模式", position: .middle), id: "room.queue")
    }

    func joinQueue() {
        guard queue == .open else { return }
        showQueuePosition(2)
    }

    private func showQueuePosition(_ ahead: Int) {
        queue = .waiting(ahead: ahead)
        let text = "前面还有 \(ahead) 人"
        results[.queue] = text
        hud.show(.capsule(CastContent(text), position: .middle), id: "room.queue")
    }

    func advanceQueue() {
        guard case .waiting(let ahead) = queue else { return }
        if ahead > 1 {
            showQueuePosition(ahead - 1)
        } else {
            queue = .called
            hud.dismiss(id: "room.queue", kind: .capsule)
            confirmSeat(from: .queue)
        }
    }

    func cancelQueue() {
        guard case .waiting = queue else { return }
        queue = .open
        results[.queue] = "已取消排麦"
        hud.dismiss(id: "room.queue", kind: .capsule)
    }
    // end-sample

    // sample: capture
    private func startCapture() {
        var status = CastContent("视频采集已开启")
        status.symbol = "video.fill"
        hud.show(.capsule(status, position: .bottom), id: "room.capture")
        results[.capture] = "已开启"
    }
    // end-sample

    // sample: unfollow
    private func confirmUnfollow() {
        var prompt = CastContent("取消后，她将不再出现在关注列表", title: "确定不再关注她了吗？")
        prompt.actions = [
            CastAction("取消", role: .cancel) { [weak self] handle in
                self?.results[.unfollow] = "仍在关注"
                handle.dismiss()
            },
            CastAction("取消关注") { [weak self] handle in
                self?.results[.unfollow] = "已取消关注"
                handle.dismiss()
            }
        ]
        results[.unfollow] = "已关注"
        hud.show(.alert(prompt), id: "profile.unfollow")
    }
    // end-sample

    // sample: kicked
    private func showRemoval() {
        results[.kicked] = "已退出直播间"
        var prompt = CastContent(title: "你已经被踢出直播间啦！")
        prompt.actions = [CastAction("我知道了")]
        hud.show(.alert(prompt), id: "room.removed")
    }
    // end-sample

    // sample: seat
    private func confirmSeat(from source: RelaExample) {
        hud.openSheet(id: "room.seat") {
            var joined = false
            var prompt = CastContent("上麦后礼物收益可在我的钱包中查看", title: "上麦")
            prompt.symbol = "mic.fill"
            prompt.actions = [
                CastAction("确定") { handle in
                    joined = true
                    handle.dismiss()
                },
                CastAction("取消", role: .cancel)
            ]
            var sheet = CastPresentation.sheet(prompt)
            sheet.options.onDismiss = { [weak self] in
                self?.results[source] = joined ? "已上麦" : "已取消上麦"
                if source == .queue { self?.queue = .open }
            }
            return sheet
        }
    }
    // end-sample

    // sample: invitation
    private func inviteToWatch() {
        var notice = LiveNotice(avatar: "avatar", name: "阿梨", message: "邀请你一起看小满的直播")
        notice.actions = [
            CastAction("忽略", role: .cancel) { [weak self] handle in
                self?.results[.invitation] = "已忽略邀请"
                handle.dismiss()
            },
            CastAction("去看看") { [weak self] handle in
                self?.results[.invitation] = "正在观看小满的直播"
                handle.dismiss()
            }
        ]
        hud.show(notice.presentation, id: "live.invitation")
    }
    // end-sample

    // sample: live
    private func notifyLive() {
        let notice = LiveNotice(avatar: "landscape", name: "小满", message: "你关注的主播开播啦")
        hud.show(notice.presentation, id: "live.followed")
    }
    // end-sample

    // sample: network
    private func showNetworkFailure() {
        hud.dismiss(id: "room.list", kind: .toast)
        var error = CastContent.error("网络连接失败，请稍后重试")
        error.duration = .persistent
        error.actions = [CastAction("重试") { [weak self] handle in self?.reconnect(handle) }]
        hud.show(.toast(error), id: "room.connection")
        results[.network] = "等待重试"
    }

    func showListFailure() {
        hud.dismiss(id: "room.connection", kind: .toast)
        hud.show(.toast(.error("直播列表加载失败")), id: "room.list")
        results[.network] = "列表加载失败"
    }

    private func reconnect(_ handle: CastHandle) {
        guard case .success = handle.update(.loading("正在重连")) else { return }
        results[.network] = "正在重连"
        // The sample clock belongs to this instance. Closing or replaying it cancels delivery.
        handle.countdown(seconds: 2) { [weak self] in
            guard case .success = handle.update(.success("网络已恢复")) else { return }
            self?.results[.network] = "网络已恢复"
        }
    }
    // end-sample
}
