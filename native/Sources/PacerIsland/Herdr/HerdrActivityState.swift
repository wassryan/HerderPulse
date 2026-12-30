import Foundation
import PacerCore
import PacerMacSupport

/// Herdr 已在本机汇总远端终端的状态，不需要另建 SSH 连接或读取终端正文。
struct HerdrActivityState {
    struct Route: Equatable {
        let terminal: String
        // 重连或同地址重新创建终端后，旧跳转结果不能确认新连接中的任务。
        let binding = UUID()
    }

    private struct Entry {
        var activity: SessionActivity
        var route: Route
        var status: HerdrAgent.Status
        var turn = 0
        var started: Date
    }
    private var entries: [String: Entry] = [:]
    private var connected = false

    var activities: [SessionActivity] { entries.values.map(\.activity).sorted { $0.id < $1.id } }

    func terminal(for activity: SessionActivity) -> String? {
        route(for: activity)?.terminal
    }

    func route(for activity: SessionActivity) -> Route? {
        guard connected, activity.source == .terminal else { return nil }
        return entries.values.first {
            $0.activity.id == activity.id && $0.activity.sourceHostID == activity.sourceHostID && $0.activity.provider == activity.provider
        }?.route
    }

    mutating func update(_ agents: [HerdrAgent], connected: Bool, at now: Date) {
        let previouslyConnected = self.connected
        self.connected = connected
        guard connected else {
            for id in Array(entries.keys) { entries[id]?.activity.markSourceUnavailable() }
            return
        }
        // 本机会话已有 Pacer hooks，不能再按终端重复计数。
        let remote = agents.filter { $0.machine?.isEmpty == false && $0.provider != nil }
        let present = Set(remote.map(\.id))
        entries = entries.filter { present.contains($0.key) }
        for agent in remote {
            // 同一终端改跑另一种服务时，不能沿用之前的任务及轮次。
            if entries[agent.id]?.activity.provider != agent.provider { entries.removeValue(forKey: agent.id) }
            guard var entry = entries[agent.id] ?? makeEntry(agent, at: now) else { continue }
            if !previouslyConnected { entry.route = Route(terminal: agent.terminal) }
            let wasActive = [.working, .blocked].contains(entry.status)
            if [.working, .blocked].contains(agent.status), !wasActive {
                entry.turn += 1
                entry.started = now
            }
            let turnID = "herdr-turn-\(entry.turn)"
            entry.activity.applyObservedTitle(agent.displayTitle, project: agent.space)
            switch agent.status {
            case .working, .blocked:
                entry.activity.applyObservedTurn(agent.status == .working ? .working(.working) : .waiting(.input),
                    id: turnID, started: entry.started, at: now, live: false)
            case .done:
                // 首次看到历史终端不创建完成卡，只有已观察到的活动轮次才能结束。
                if wasActive {
                    // 连续监测到的完成需要提示；断连后补读的结束状态保持静默。
                    entry.activity.applyObservedTurn(.finished, id: turnID, started: entry.started, at: now, live: previouslyConnected)
                }
            case .idle, .unknown:
                entry.activity.markSourceUnavailable()
            }
            entry.status = agent.status
            entries[agent.id] = entry
        }
    }

    private func makeEntry(_ agent: HerdrAgent, at now: Date) -> Entry? {
        guard [.working, .blocked].contains(agent.status), let machine = agent.machine, let provider = agent.provider else { return nil }
        // 保留已有 Codex 任务标识；其余服务带 provider 前缀，避免终端切换服务后混淆完成卡。
        let session = provider == .codex ? agent.id : "\(provider.rawValue):\(agent.id)"
        // Herdr 没有提供服务端会话 ID，不能从终端标识推断，否则同机器多个任务会合并。
        var activity = SessionActivity(id: "herdr:" + session + ":terminal", project: agent.space,
            sourceHost: machine, sourceHostID: "herdr:" + machine, provider: provider, source: .terminal)
        switch provider {
        case .codex: activity.setCodexOrigin(.init(embedded: true, ignored: false))
        case .claude: activity.setClaudeLaunch(embedded: true)
        default: break
        }
        return Entry(activity: activity, route: Route(terminal: agent.terminal), status: agent.status, started: now)
    }
}
