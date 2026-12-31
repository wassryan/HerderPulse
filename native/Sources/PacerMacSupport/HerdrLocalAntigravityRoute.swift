import Darwin
import Foundation
import PacerCore

/// Antigravity CLI 会话按进程实际持有的锁文件/数据库文件与终端进程树匹配，不使用标题或目录猜测。
package enum HerdrLocalAntigravityRoute {
    /// 当配置为默认 Desktop 目录 `~/.gemini/antigravity` 时，返回同级的 CLI 目录 `~/.gemini/antigravity-cli`；
    /// 否则直接使用用户指定的目录。
    package static func cliHome(for home: URL) -> URL {
        let standardized = home.standardizedFileURL
        guard standardized.lastPathComponent.lowercased() == "antigravity" else { return standardized }
        return standardized.deletingLastPathComponent().appendingPathComponent("antigravity-cli", isDirectory: true)
    }

    package static func sessionFileNames(for session: String) -> Set<String> {
        guard let id = UUID(uuidString: session)?.uuidString.lowercased() else { return [] }
        return ["\(id).lock", "\(id).db", "\(id).db-wal", "\(id).db-shm"]
    }

    package static func existingSessionFiles(session: String, home: URL) -> [URL] {
        guard let id = UUID(uuidString: session)?.uuidString.lowercased() else { return [] }
        let cli = cliHome(for: home)
        let candidates = [
            cli.appendingPathComponent("presence/\(id).lock", isDirectory: false),
            cli.appendingPathComponent("conversations/\(id).db", isDirectory: false),
            cli.appendingPathComponent("conversations/\(id).db-wal", isDirectory: false),
            cli.appendingPathComponent("conversations/\(id).db-shm", isDirectory: false),
        ]
        return candidates.filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    package static func hasDesktopConversation(session: String, home: URL) -> Bool {
        guard let id = UUID(uuidString: session)?.uuidString.lowercased() else { return false }
        let standardized = home.standardizedFileURL
        guard standardized.lastPathComponent.lowercased() == "antigravity" else { return false }
        let db = standardized.appendingPathComponent("conversations/\(id).db", isDirectory: false)
        return FileManager.default.fileExists(atPath: db.path)
    }

    package static func agent(sessionFiles: [URL], agents: [HerdrAgent], terminalPIDs: [String: pid_t],
                              processes: [pid_t], currentProcess: pid_t = getpid(),
                              files: (pid_t) -> [URL],
                              started: (pid_t) -> Date? = ProcessOwnership.processStartDate,
                              parent: (pid_t) -> pid_t? = ProcessOwnership.parentProcess) throws -> HerdrAgent? {
        let targets = Set(sessionFiles.map { $0.standardizedFileURL.resolvingSymlinksInPath() })
        guard !targets.isEmpty else { return nil }
        var roots: [pid_t: (agent: HerdrAgent, started: Date)] = [:]
        // 仅允许本机终端且未标记为其他 Agent 的面板参与匹配，兼容普通 shell 手动启动 agy 的场景。
        for agent in agents where agent.machine?.isEmpty != false && (agent.app == nil || agent.app == "antigravity") {
            guard let pid = terminalPIDs[agent.terminal], pid > 1, let date = started(pid) else { continue }
            guard roots[pid] == nil else { throw HerdrAppError.focusFailed }
            roots[pid] = (agent, date)
        }
        guard !roots.isEmpty else { return nil }
        var matches: [String: HerdrAgent] = [:]
        for pid in processes.prefix(2048) where pid > 1 && pid != currentProcess {
            try Task.checkCancellation()
            guard let date = started(pid),
                  let root = ProcessOwnership.findOwner(of: pid, currentProcess: currentProcess,
                    isApplication: { roots[$0] != nil }, parent: parent),
                  let terminal = roots[root],
                  files(pid).prefix(4096).contains(where: { targets.contains($0.standardizedFileURL.resolvingSymlinksInPath()) }),
                  started(pid) == date, started(root) == terminal.started else { continue }
            guard ProcessOwnership.findOwner(of: pid, currentProcess: currentProcess,
                isApplication: { roots[$0] != nil }, parent: parent) == root else { continue }
            matches[terminal.agent.id] = terminal.agent
        }
        guard matches.count <= 1 else { throw HerdrAppError.focusFailed }
        return matches.values.first
    }

    package static func holderPID(sessionFiles: [URL], processes: [pid_t], currentProcess: pid_t = getpid(),
                                  files: (pid_t) -> [URL],
                                  started: (pid_t) -> Date? = ProcessOwnership.processStartDate) -> pid_t? {
        let targets = Set(sessionFiles.map { $0.standardizedFileURL.resolvingSymlinksInPath() })
        guard !targets.isEmpty else { return nil }
        var matched: pid_t?
        for pid in processes.prefix(2048) where pid > 1 && pid != currentProcess {
            guard let date = started(pid),
                  files(pid).prefix(4096).contains(where: { targets.contains($0.standardizedFileURL.resolvingSymlinksInPath()) }),
                  started(pid) == date else { continue }
            if matched != nil { return nil }
            matched = pid
        }
        return matched
    }
}
