import AppKit
import PacerCore
import PacerMacSupport

/// 按钮可用性和实际跳转共用同一份目标解析。耗时的宿主查找只在点击后执行。
@MainActor
enum ConversationRouter {
    enum Destination {
        case herdr(HerdrActivityState.Route)
        case antigravity
        case harnessApplication
        case harnessConversation
        case claude
        case deepseek
        case embeddedCodex
        case codex
    }

    static func resolve(_ target: SessionActivity, in model: IslandModel) -> Destination? {
        if target.source == .terminal {
            return model.herdrRoute(for: target).map(Destination.herdr)
        }
        guard !target.isIgnoredCodexSession else { return nil }
        if target.provider == .antigravity {
            return (model.desktopApplications[.antigravity] != nil ||
                    target.threadID.flatMap(UUID.init(uuidString:)) != nil) ? .antigravity : nil
        }
        if target.provider.opensApplicationForTasks {
            return model.desktopApplications[target.provider] == nil ? nil : .harnessApplication
        }
        if target.provider == .deepseek {
            return model.isDemo || DeepSeekApplicationResolver.cachedApplication() != nil ? .deepseek : nil
        }
        if target.provider == .claude {
            guard target.claudeCloud != nil || model.isDemo || target.threadID.flatMap(UUID.init(uuidString:)) != nil ||
                (target.threadURL != nil && ClaudeApplicationResolver.cachedApplication() != nil) else { return nil }
            return .claude
        }
        guard target.provider == .codex else {
            return model.hasLocalHarnessConversation(target) ? .harnessConversation : nil
        }
        if target.sourceHostID == nil, target.launchedByEmbeddingApp {
            return target.threadID.flatMap(UUID.init(uuidString:)) == nil ? nil : .embeddedCodex
        }
        let defaultHome = URL(fileURLWithPath: NSHomeDirectory() + "/.codex").standardizedFileURL
        guard model.isDemo || (target.threadURL != nil && (target.sourceHostID != nil || model.home.path == defaultHome.path)) else { return nil }
        return .codex
    }

    static func open(_ destination: Destination, target: SessionActivity, in model: IslandModel) async -> ActivityOpenOutcome {
        let failure = ActivityOpenOutcome.failed(L10n.text("activity.open_failed"))
        switch destination {
        case .herdr(let route):
            model.close()
            return await HerdrConversationOpener.open(terminal: route.terminal, provider: target.provider)
        case .antigravity:
            let home = model.localHarnessHome(.antigravity) ??
                FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".gemini/antigravity", isDirectory: true)
            let outcome = await AntigravityConversationOpener.open(target, home: home)
            if case .failed = outcome { return outcome }
            model.close()
            return outcome
        case .harnessApplication:
            guard await MacLocalHarnessApplication.openApplication(provider: target.provider) else { return failure }
            model.close()
            return .openedApplication
        case .harnessConversation:
            guard let link = model.localHarnessDestination(for: target) else { return failure }
            model.close()
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            return await withCheckedContinuation { continuation in
                NSWorkspace.shared.open([link.url], withApplicationAt: link.application, configuration: configuration) { _, error in
                    continuation.resume(returning: error == nil ? .openedConversation : failure)
                }
            }
        case .claude:
            model.close()
            return await ClaudeConversationOpener.open(target, home: model.claudeHome,
                sourceTarget: model.claudeRemoteTargets.first { $0.id == target.sourceHostID },
                recordedHost: model.claudeHost(for: target))
        case .deepseek:
            guard let application = DeepSeekApplicationResolver.find() else { return .failed(L10n.text("activity.deepseek_app_missing")) }
            model.close()
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            return await withCheckedContinuation { continuation in
                NSWorkspace.shared.openApplication(at: application, configuration: configuration) { _, error in
                    continuation.resume(returning: error.map {
                        .failed(L10n.text("activity.open_app_failed", AgentProvider.deepseek.displayName, CodexDiagnosticText.description(of: $0)))
                    } ?? .openedConversation)
                }
            }
        case .embeddedCodex:
            model.close()
            return await CodexConversationOpener.open(target, home: model.home, recordedHost: model.hostApplication(for: target))
        case .codex:
            // 本地 CLI 可能被识别为官方客户端，先核对它是否在 Herdr 中运行。
            if target.sourceHostID == nil {
                do {
                    if let result = try await CodexConversationOpener.openInHerdr(target, home: model.home) {
                        model.close()
                        return result
                    }
                } catch { return failure }
            }
            guard let threadURL = target.threadURL else { return failure }
            guard let appURL = CodexApplicationResolver.find() else { return .failed(L10n.text("activity.app_missing")) }
            model.close()
            return await withCheckedContinuation { continuation in
                NSWorkspace.shared.open([threadURL], withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration()) { _, error in
                    continuation.resume(returning: error.map {
                        .failed(L10n.text("activity.open_failed_detail", CodexDiagnosticText.description(of: $0)))
                    } ?? .openedConversation)
                }
            }
        }
    }
}
