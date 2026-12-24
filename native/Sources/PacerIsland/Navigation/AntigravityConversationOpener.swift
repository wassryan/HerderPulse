import Foundation
import PacerCore
import PacerMacSupport

/// Antigravity 任务跳转：优先定位运行 `agy` CLI 的 Herdr 终端或其他终端宿主，仅桌面端会话回退到 Antigravity Desktop。
enum AntigravityConversationOpener {
    @MainActor static func open(
        _ activity: SessionActivity,
        home: URL,
        herdrLookup: @escaping @Sendable (String, URL) throws -> HerdrAgent? = {
            try HerdrAppClient.localAntigravityAgent(session: $0, home: $1)
        },
        openHerdr: @MainActor (HerdrAgent) async -> ActivityOpenOutcome = {
            await HerdrConversationOpener.openLocalTerminal($0, provider: .antigravity)
        },
        hostLookup: @escaping @Sendable (String, URL) -> HostApplication? = {
            HostApplication.antigravityCLIHost(session: $0, home: $1)
        },
        activateHost: @MainActor (HostApplication) async -> ActivityOpenOutcome = {
            await HostApplication.activate($0, provider: .antigravity)
        },
        hasCLIState: @escaping @Sendable (String, URL) -> Bool = {
            !HerdrLocalAntigravityRoute.existingSessionFiles(session: $0, home: $1).isEmpty
        },
        hasDesktopState: @escaping @Sendable (String, URL) -> Bool = {
            HerdrLocalAntigravityRoute.hasDesktopConversation(session: $0, home: $1)
        },
        openDesktop: @MainActor () async -> Bool = {
            await MacLocalHarnessApplication.openApplication(provider: .antigravity)
        }
    ) async -> ActivityOpenOutcome {
        let failure = ActivityOpenOutcome.failed(L10n.text("activity.open_failed"))
        guard activity.provider == .antigravity else { return failure }

        let sessionIDs = [activity.threadID, activity.parentThreadID]
            .compactMap { $0 }
            .filter { UUID(uuidString: $0) != nil }
        var seen = Set<String>()
        let uniqueSessions = sessionIDs.filter { seen.insert($0.lowercased()).inserted }

        var herdrFailed = false
        for session in uniqueSessions {
            do {
                let operation = Task.detached(priority: .userInitiated) { try herdrLookup(session, home) }
                let agent = try await withTaskCancellationHandler(operation: { try await operation.value }, onCancel: { operation.cancel() })
                try Task.checkCancellation()
                if let agent {
                    // 已匹配到 Herdr 终端后，即使聚焦失败也不回退到 Antigravity Desktop。
                    return await openHerdr(agent)
                }
            } catch is CancellationError {
                return failure
            } catch {
                herdrFailed = true
            }
        }
        guard !Task.isCancelled else { return failure }

        for session in uniqueSessions {
            let operation = Task.detached(priority: .userInitiated) { hostLookup(session, home) }
            let host = await withTaskCancellationHandler(operation: { await operation.value }, onCancel: { operation.cancel() })
            guard !Task.isCancelled else { return failure }
            if let host {
                return await activateHost(host)
            }
        }

        // 仅存在于 `antigravity-cli` 中的会话不会由 Antigravity Desktop 打开；找不到对应终端时直接报错，不误跳 Desktop。
        let isCLIOnly = !uniqueSessions.isEmpty &&
            uniqueSessions.contains { hasCLIState($0, home) } &&
            !uniqueSessions.contains { hasDesktopState($0, home) }
        if isCLIOnly || herdrFailed {
            return failure
        }

        guard await openDesktop() else { return failure }
        return .openedApplication
    }
}
