import ActivityKit
import Foundation

@MainActor
final class Engine: ObservableObject {
    @Published var download: Double = 0
    @Published var upload: Double = 0
    @Published var history: [Double] = []
    @Published var statusText = "岛 未启动"
    @Published var running = false

    private var timer: DispatchSourceTimer?
    private var last: [String: TrafficCounters] = [:]
    private var lastTime: Date?
    private var activity: Activity<NetSpeedAttributes>?
    private var seq = 0
    private var updateTask: Task<Void, Never>?
    private var pending: ActivityContent<NetSpeedAttributes.ContentState>?

    func start() {
        guard !running else { return }
        let auth = ActivityAuthorizationInfo()
        guard auth.areActivitiesEnabled else {
            statusText = "岛 未授权(设置→网速岛→实时活动 打开)"
            return
        }
        running = true
        last = NetworkTraffic.interfaceCounters()
        lastTime = Date()
        let src = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .userInitiated))
        src.schedule(deadline: .now() + 1, repeating: 1, leeway: .milliseconds(50))
        src.setEventHandler { [weak self] in Task { @MainActor in self?.sample() } }
        src.resume()
        timer = src

        let leftovers = Activity<NetSpeedAttributes>.activities
        Task { @MainActor in
            for a in leftovers { await a.end(nil, dismissalPolicy: .immediate) }
            do {
                let state = NetSpeedAttributes.ContentState(
                    downloadBytesPerSec: 0, uploadBytesPerSec: 0, seq: 0, updatedAt: Date())
                activity = try Activity.request(
                    attributes: NetSpeedAttributes(title: "网速"),
                    content: .init(state: state,
                                   staleDate: Date().addingTimeInterval(120),
                                   relevanceScore: 100),
                    pushType: nil)
                statusText = "岛 已启动 清旧\(leftovers.count) 频繁推送=\(auth.frequentPushesEnabled ? "开" : "关")"
            } catch {
                statusText = "岛 启动失败 \(error.localizedDescription)"
                running = false
            }
        }
    }

    func stop() {
        running = false
        timer?.cancel(); timer = nil
        pending = nil
        let acts = Activity<NetSpeedAttributes>.activities
        Task { for a in acts { await a.end(nil, dismissalPolicy: .immediate) } }
        activity = nil
        download = 0; upload = 0
        statusText = "岛 已停止"
    }

    private func sample() {
        guard running else { return }
        let now = Date()
        let current = NetworkTraffic.interfaceCounters()
        defer { last = current; lastTime = now }
        guard let lastTime else { return }
        let dt = max(now.timeIntervalSince(lastTime), 0.001)
        var rx: UInt64 = 0, tx: UInt64 = 0
        for (name, v) in current {
            guard let old = last[name] else { continue }
            rx += (v.received &- old.received) & 0xFFFF_FFFF
            tx += (v.sent &- old.sent) & 0xFFFF_FFFF
        }
        download = Double(rx) / dt
        upload = Double(tx) / dt
        history.append(download)
        if history.count > 60 { history.removeFirst(history.count - 60) }
        pushToIsland(now: now)
    }

    private func pushToIsland(now: Date) {
        seq += 1
        let state = NetSpeedAttributes.ContentState(
            downloadBytesPerSec: download, uploadBytesPerSec: upload,
            seq: seq, updatedAt: now)
        pending = ActivityContent(state: state,
                                  staleDate: now.addingTimeInterval(120),
                                  relevanceScore: 100)
        guard updateTask == nil else { return }
        updateTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while let content = self.pending {
                self.pending = nil
                let acts = Activity<NetSpeedAttributes>.activities
                for a in acts where a.activityState == .active {
                    await a.update(content)
                }
                let sec = Calendar.current.component(.second, from: Date())
                self.statusText = "岛 更新#\(content.state.seq) 实例\(acts.count) :\(sec)秒"
            }
            self.updateTask = nil
        }
    }
}
