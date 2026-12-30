import Foundation
import PacerCore
import PacerMacSupport
import PacerTestSupport
import XCTest
@testable import PacerIsland

final class HerdrActivityStateTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testSessionRenameChangesTitleWithoutRestartingObservedTurn() throws {
        func snapshot(_ title: String?) -> HerdrAgent {
            .init(id: "remote", terminal: "remote/t1", app: "codex", name: nil, machine: "remote",
                  space: "Workspace", tab: "1", status: .working, title: title)
        }
        var state = HerdrActivityState()
        state.update([snapshot("Session Alpha")], connected: true, at: now)
        let first = try XCTUnwrap(state.activities.first)
        XCTAssertEqual(first.title, "Session Alpha")
        state.update([snapshot("Renamed session")], connected: true, at: now.addingTimeInterval(1))
        let renamed = try XCTUnwrap(state.activities.first)
        XCTAssertEqual(renamed.title, "Renamed session")
        XCTAssertEqual(renamed.id, first.id)
        XCTAssertEqual(renamed.turnID, first.turnID)
        XCTAssertEqual(renamed.turnStartedAt, first.turnStartedAt)
    }

    func testRemoteCodexWorkingAndBlockedBecomeTasksWithoutLocalDuplicates() {
        var state = HerdrActivityState()
        state.update([agent(.working), agent(.working, machine: nil),
                      agent(.working, app: "other-provider")], connected: true, at: now)
        XCTAssertEqual(state.activities.count, 1)
        XCTAssertEqual(state.activities.first?.phase, .running)
        XCTAssertEqual(state.activities.first?.sourceHost, "remote")
        XCTAssertEqual(state.activities.first?.title, "Task")
        XCTAssertNil(state.activities.first?.threadID)
        XCTAssertEqual(state.terminal(for: state.activities[0]), "term")
        state.update([agent(.blocked)], connected: true, at: now.addingTimeInterval(5))
        XCTAssertEqual(state.activities.first?.phase, .waitingForInput)
        XCTAssertEqual(state.activities.first?.turnStartedAt, now)
    }

    func testIdleAndDisconnectNeverInventCompletionAndReconnectRecovers() {
        var state = HerdrActivityState()
        for status in [HerdrAgent.Status.idle, .done, .unknown] {
            state.update([agent(status)], connected: true, at: now)
            XCTAssertTrue(state.activities.isEmpty)
        }
        state.update([agent(.working)], connected: true, at: now)
        state.update([], connected: false, at: now.addingTimeInterval(1))
        XCTAssertEqual(state.activities.first?.phase, .unknown)
        XCTAssertNil(state.terminal(for: state.activities[0]))
        state.update([agent(.working)], connected: true, at: now.addingTimeInterval(2))
        XCTAssertEqual(state.activities.first?.phase, .running)
        state.update([agent(.idle)], connected: true, at: now.addingTimeInterval(3))
        XCTAssertEqual(state.activities.first?.phase, .unknown)
        state.update([], connected: true, at: now.addingTimeInterval(4))
        XCTAssertTrue(state.activities.isEmpty)
    }

    func testExplicitDoneEndsObservedTurnAndNextWorkStartsNewTurn() throws {
        var state = HerdrActivityState()
        state.update([agent(.working)], connected: true, at: now)
        let original = try XCTUnwrap(state.activities.first)
        state.update([agent(.done)], connected: true, at: now.addingTimeInterval(1))
        XCTAssertEqual(state.activities.first?.phase, .completed)
        XCTAssertEqual(state.activities.first?.isHistoricalCompletion, false)
        state.update([agent(.working)], connected: true, at: now.addingTimeInterval(2))
        let resumed = try XCTUnwrap(state.activities.first)
        XCTAssertEqual(original.id, resumed.id)
        XCTAssertNotEqual(original.turnID, resumed.turnID)
        XCTAssertEqual(resumed.turnStartedAt, now.addingTimeInterval(2))
    }

    func testRemoteClaudeKeepsItsProviderAndRejectsOldRouteAfterProviderChange() throws {
        var state = HerdrActivityState()
        state.update([agent(.working, app: "claude-code")], connected: true, at: now)
        let claude = try XCTUnwrap(state.activities.first)
        XCTAssertEqual(claude.provider, .claude)
        XCTAssertTrue(claude.launchedByEmbeddingApp)
        XCTAssertNil(claude.threadID)
        XCTAssertNil(claude.threadURL)
        XCTAssertEqual(state.terminal(for: claude), "term")
        state.update([agent(.working)], connected: true, at: now.addingTimeInterval(1))
        let codex = try XCTUnwrap(state.activities.first)
        XCTAssertEqual(codex.provider, .codex)
        XCTAssertNotEqual(codex.id, claude.id)
        XCTAssertNil(state.terminal(for: claude))
        XCTAssertEqual(state.terminal(for: codex), "term")
        state.update([agent(.done, app: "claude-code")], connected: true, at: now.addingTimeInterval(2))
        XCTAssertTrue(state.activities.isEmpty)
    }

    func testRemoteAntigravityKeepsItsProviderAndRejectsOldRouteAfterProviderChange() throws {
        var state = HerdrActivityState()
        state.update([agent(.working, app: "antigravity")], connected: true, at: now)
        let antigravity = try XCTUnwrap(state.activities.first)
        XCTAssertEqual(antigravity.provider, .antigravity)
        XCTAssertFalse(antigravity.launchedByEmbeddingApp)
        XCTAssertNil(antigravity.threadID)
        XCTAssertEqual(state.terminal(for: antigravity), "term")
        state.update([agent(.working, app: "claude-code")], connected: true, at: now.addingTimeInterval(1))
        let claude = try XCTUnwrap(state.activities.first)
        XCTAssertEqual(claude.provider, .claude)
        XCTAssertNotEqual(claude.id, antigravity.id)
        XCTAssertNil(state.terminal(for: antigravity))
        XCTAssertEqual(state.terminal(for: claude), "term")
        state.update([agent(.working, app: "codex")], connected: true, at: now.addingTimeInterval(2))
        let codex = try XCTUnwrap(state.activities.first)
        XCTAssertEqual(codex.provider, .codex)
        XCTAssertNotEqual(codex.id, antigravity.id)
        XCTAssertNotEqual(codex.id, claude.id)
        state.update([agent(.done, app: "antigravity")], connected: true, at: now.addingTimeInterval(3))
        XCTAssertTrue(state.activities.isEmpty)
    }

    private func agent(_ status: HerdrAgent.Status, machine: String? = "remote", app: String = "codex") -> HerdrAgent {
        .init(id: "synthetic", terminal: "term", app: app, name: "Task", machine: machine,
              space: "Space", tab: "Tab", status: status)
    }
}

@MainActor
final class HerdrActivityIntegrationTests: XCTestCase {
    func testObservedRemoteCompletionPopsOnceWhileCollapsed() async throws {
        for provider in [AgentProvider.codex, .claude, .antigravity] {
            func agent(_ status: HerdrAgent.Status) -> HerdrAgent {
                self.agent(status, app: appName(for: provider))
            }
            let (model, _) = try fixture(provider: provider)
            model.islandAlertPopups = true
            model.close()
            var announcements = 0
            model.onAlertAnnouncement = { _ in announcements += 1 }
            model.receiveHerdrUpdate([agent(.working)], connected: true)
            XCTAssertNil(model.alert)
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertEqual(model.alert?.latest.kind, .completed)
            let ended = try XCTUnwrap(model.pendingCompletions.first)
            XCTAssertTrue(model.isUnreadCompletion(ended))
            XCTAssertEqual(model.alert?.latest.activity.id, ended.id)
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertEqual(announcements, 1)
            model.dismissAlert()
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertNil(model.alert)
            model.receiveHerdrUpdate([agent(.working)], connected: true)
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertEqual(announcements, 2)
            XCTAssertEqual(model.alert?.latest.kind, .completed)
            await model.shutdown()
        }
    }

    func testStartupAndReconnectDoNotReplayCompletedTaskAlerts() async throws {
        for provider in [AgentProvider.codex, .claude, .antigravity] {
            func agent(_ status: HerdrAgent.Status) -> HerdrAgent {
                self.agent(status, app: appName(for: provider))
            }
            let (model, _) = try fixture(provider: provider)
            model.islandAlertPopups = true
            model.close()
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertNil(model.alert)
            XCTAssertTrue(model.activities.isEmpty)
            model.receiveHerdrUpdate([agent(.working)], connected: true)
            model.receiveHerdrUpdate([], connected: false)
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertNil(model.alert)
            XCTAssertTrue(model.pendingCompletions.isEmpty)
            XCTAssertEqual(model.activities.first?.isHistoricalCompletion, true)
            model.receiveHerdrUpdate([agent(.working)], connected: true)
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertEqual(model.alert?.latest.kind, .completed)
            await model.shutdown()
        }
    }

    func testRemoteCompletionRespectsPopupAndExpandedPanelSettings() async throws {
        for provider in [AgentProvider.codex, .claude, .antigravity] {
            func agent(_ status: HerdrAgent.Status) -> HerdrAgent {
                self.agent(status, app: appName(for: provider))
            }
            let (model, _) = try fixture(provider: provider)
            model.islandAlertPopups = false
            model.close()
            model.receiveHerdrUpdate([agent(.working)], connected: true)
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertNil(model.alert)
            XCTAssertEqual(model.pendingCompletions.count, 1)
            model.islandAlertPopups = true
            model.setExpanded(true)
            model.receiveHerdrUpdate([agent(.working)], connected: true)
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertNil(model.alert)
            await model.shutdown()
        }
    }

    func testCompletedRemoteTaskOpensAndClearsOnlyAfterSuccess() async throws {
        for provider in [AgentProvider.codex, .claude, .antigravity] {
            func agent(_ status: HerdrAgent.Status) -> HerdrAgent {
                self.agent(status, app: appName(for: provider))
            }
            let (model, _) = try fixture(provider: provider)
            model.receiveHerdrUpdate([agent(.working)], connected: true)
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            let ended = try XCTUnwrap(model.activities.first { $0.phase == .completed })
            XCTAssertTrue(model.canOpen(ended))
            model.onOpenActivity = { _ in .failed("Synthetic failure") }
            model.open(ended)
            let failed = try await TestWait.until { model.navigationError != nil }
            XCTAssertTrue(failed)
            XCTAssertTrue(model.activities.contains { $0.id == ended.id })
            var openedTerminal: String?
            model.onOpenActivity = { activity in
                openedTerminal = model.herdrTerminal(for: activity)
                return .openedConversation
            }
            model.open(ended)
            let opened = try await TestWait.until { !model.activities.contains { $0.id == ended.id } }
            XCTAssertTrue(opened)
            XCTAssertEqual(openedTerminal, "term")
            model.receiveHerdrUpdate([agent(.done)], connected: true)
            XCTAssertFalse(model.activities.contains { $0.id == ended.id })
            model.receiveHerdrUpdate([], connected: false)
            XCTAssertFalse(model.canOpen(ended))
            await model.shutdown()
        }
    }

    func testPollingPublishesRemoteTaskAndStopClearsActiveCount() async throws {
        for provider in [AgentProvider.codex, .claude, .antigravity] {
            func agent(_ status: HerdrAgent.Status) -> HerdrAgent {
                self.agent(status, app: appName(for: provider))
            }
            let (model, _) = try fixture(provider: provider)
            let snapshot = [agent(.working)]
            let monitor = HerdrMonitor(read: { _ in snapshot })
            monitor.onUpdate = { model.receiveHerdrUpdate($0, connected: $1) }
            defer { monitor.stop() }
            monitor.start()
            let received = try await TestWait.until { model.running.count == 1 }
            XCTAssertTrue(received)
            XCTAssertEqual(model.headerActivity().activeCount, 1)
            monitor.stop()
            XCTAssertTrue(model.running.isEmpty)
            XCTAssertTrue(model.pendingCompletions.isEmpty)
            await model.shutdown()
        }
    }

    func testRemoteTaskReachesHeaderAndSurvivesOtherCollectorUpdates() async throws {
        for provider in [AgentProvider.codex, .claude, .antigravity] {
            func agent(_ status: HerdrAgent.Status) -> HerdrAgent {
                self.agent(status, app: appName(for: provider))
            }
            let (model, defaults) = try fixture(provider: provider)
            defer { model.herdrMonitor.stop() }
            let working = agent(.working)
            model.receiveHerdrUpdate([working], connected: true)
            XCTAssertEqual(model.running.count, 1)
            XCTAssertEqual(model.visibleActivities.count, 1)
            let activity = try XCTUnwrap(model.activities.first)
            XCTAssertTrue(model.canOpen(activity))
            XCTAssertEqual(model.herdrTerminal(for: activity), "term")
            XCTAssertNil(activity.threadURL)
            XCTAssertEqual(model.headerActivity().activeCount, 1)

            model.receiveRemoteUpdate([], statuses: [:], unavailable: [], requests: [], names: [])
            model.receiveLocalUpdate([], requests: [])
            XCTAssertEqual(model.running.count, 1)
            model.receiveHerdrUpdate([agent(.blocked)], connected: true)
            XCTAssertEqual(model.running.count, 0)
            XCTAssertEqual(model.waiting.count, 1)
            model.receiveHerdrUpdate([], connected: false)
            XCTAssertTrue(model.running.isEmpty)
            XCTAssertTrue(model.waiting.isEmpty)
            XCTAssertTrue(model.pendingCompletions.isEmpty)

            model.receiveHerdrUpdate([working], connected: true)
            defaults.set(false, forKey: "monitorSSH")
            model.receiveHerdrUpdate([working], connected: true)
            XCTAssertTrue(model.activities.isEmpty)
            await model.shutdown()
        }
    }

    func testClaudeCollectorUpdatesAndVisibilityDoNotLoseHerdrTasks() async throws {
        let (model, defaults) = try fixture(provider: .claude)
        let working = agent(.working, app: "claude-code")
        model.receiveHerdrUpdate([working], connected: true)
        XCTAssertEqual(model.running.map(\.provider), [.claude])
        XCTAssertEqual(model.headerActivity().activeCount, 1)
        let activity = try XCTUnwrap(model.activities.first)
        XCTAssertTrue(model.canOpen(activity))
        var local = SessionActivity(id: "synthetic-local-claude", provider: .claude)
        local.applyObservedTurn(.working(.working), id: "local-turn", started: Date(), at: Date(), live: false)
        model.receiveClaudeUpdate([local], statuses: [:], requests: [])
        model.receiveRemoteUpdate([], statuses: [:], unavailable: [], requests: [], names: [])
        XCTAssertEqual(Set(model.running.map(\.id)), Set([activity.id, local.canonicalized().id]))
        model.receiveClaudeUpdate([], statuses: [:], requests: [])
        XCTAssertEqual(model.running.map(\.id), [activity.id])
        defaults.set(false, forKey: "showEmbeddedClaudeSessions")
        model.refilterEmbeddedSessions()
        XCTAssertTrue(model.visibleActivities.isEmpty)
        defaults.set(true, forKey: "showEmbeddedClaudeSessions")
        model.refilterEmbeddedSessions()
        XCTAssertEqual(model.running.map(\.id), [activity.id])
        defaults.set(false, forKey: "monitorSSH")
        model.receiveHerdrUpdate([working], connected: true)
        XCTAssertTrue(model.activities.isEmpty)
        XCTAssertFalse(model.canOpen(activity))
        await model.shutdown()
    }

    func testClaudeTerminalsOnTheSameMachineKeepSeparateTaskIdentities() async throws {
        let (model, _) = try fixture(provider: .claude)
        let first = agent(.working, app: "claude-code")
        let second = HerdrAgent(id: "other-terminal", terminal: "remote/t2", app: "claude-code", name: "Other task",
            machine: "remote", space: "Space", tab: "Tab", status: .working)
        let codex = HerdrAgent(id: "codex-terminal", terminal: "remote/t3", app: "codex", name: "Codex task",
            machine: "remote", space: "Space", tab: "Tab", status: .working)
        let local = HerdrAgent(id: "local-terminal", terminal: "t4", app: "claude-code", name: "Local task",
            machine: nil, space: "Space", tab: "Tab", status: .working)
        model.receiveHerdrUpdate([first, second, codex, local], connected: true)
        XCTAssertEqual(model.running.count, 2)
        XCTAssertEqual(model.headerActivity().activeCount, 2)
        XCTAssertEqual(Set(model.running.map(\.id)).count, 2)
        XCTAssertTrue(model.running.allSatisfy { $0.provider == .claude && $0.threadID == nil })
        XCTAssertEqual(Set(model.running.compactMap { model.herdrTerminal(for: $0) }), Set([first.terminal, second.terminal]))
        await model.shutdown()
    }

    func testHerdrClaudeTasksRemainVisibleAndOpenWithClaudeModuleDisabled() async throws {
        let (model, defaults) = try fixture(provider: .claude, moduleEnabled: false, demo: false)
        XCTAssertFalse(model.isModuleEnabled(.claude))
        XCTAssertFalse(model.isModuleEnabled(.codex))
        model.close()
        let working = agent(.working, app: "claude-code")
        model.receiveHerdrUpdate([working], connected: true)
        let running = try XCTUnwrap(model.running.first)
        XCTAssertEqual(model.visibleActivities.map(\.id), [running.id])
        XCTAssertEqual(model.headerActivity().activeCount, 1)
        XCTAssertEqual(model.herdrTerminal(for: running), working.terminal)
        model.receiveClaudeUpdate([], statuses: [:], requests: [])
        XCTAssertEqual(model.running.map(\.id), [running.id])
        model.receiveHerdrUpdate([agent(.done, app: "claude-code")], connected: true)
        let ended = try XCTUnwrap(model.pendingCompletions.first)
        XCTAssertEqual(model.alert?.latest.kind, .completed)
        model.onOpenActivity = { _ in .failed("Synthetic failure") }
        model.open(ended)
        let failed = try await TestWait.until { model.navigationError != nil }
        XCTAssertTrue(failed)
        XCTAssertTrue(model.isUnreadCompletion(ended))
        var opened = false
        model.onOpenActivity = { activity in
            opened = model.herdrTerminal(for: activity) == working.terminal
            return .openedConversation
        }
        model.open(ended)
        let finished = try await TestWait.until { opened && model.pendingCompletions.isEmpty }
        XCTAssertTrue(finished)
        XCTAssertEqual(defaults.string(forKey: "providerModule.claude"), "disabled")
        model.receiveHerdrUpdate([working], connected: true)
        defaults.set(false, forKey: "monitorSSH")
        model.receiveHerdrUpdate([working], connected: true)
        XCTAssertTrue(model.visibleActivities.isEmpty)
        XCTAssertFalse(model.canOpen(running))
        await model.shutdown()
    }

    func testClaudeModuleResetPreservesHerdrReadStateAndNextTurn() async throws {
        let (model, defaults) = try fixture(provider: .claude)
        let working = agent(.working, app: "claude-code")
        let done = agent(.done, app: "claude-code")
        model.receiveHerdrUpdate([working], connected: true)
        model.receiveHerdrUpdate([done], connected: true)
        XCTAssertEqual(model.pendingCompletions.count, 1)
        model.markAllRead()
        XCTAssertTrue(model.pendingCompletions.isEmpty)

        ProviderModules(codexMode: .disabled, claudeMode: .disabled).save(to: defaults)
        model.applySettings()
        XCTAssertFalse(model.isModuleEnabled(.claude))
        XCTAssertTrue(model.pendingCompletions.isEmpty)
        model.receiveHerdrUpdate([working], connected: true)
        model.receiveHerdrUpdate([done], connected: true)
        XCTAssertEqual(model.pendingCompletions.count, 1)
        defaults.set(false, forKey: "monitorSSH")
        model.refilterEmbeddedSessions()
        XCTAssertTrue(model.visibleActivities.isEmpty)
        defaults.set(true, forKey: "monitorSSH")
        model.refilterEmbeddedSessions()
        XCTAssertEqual(model.pendingCompletions.count, 1)
        await model.shutdown()
    }

    func testAntigravityTerminalsOnTheSameMachineKeepSeparateTaskIdentities() async throws {
        let (model, _) = try fixture(provider: .antigravity)
        let first = agent(.working, app: "antigravity")
        let second = HerdrAgent(id: "other-terminal", terminal: "remote/t2", app: "antigravity", name: "Other task",
            machine: "remote", space: "Space", tab: "Tab", status: .working)
        let codex = HerdrAgent(id: "codex-terminal", terminal: "remote/t3", app: "codex", name: "Codex task",
            machine: "remote", space: "Space", tab: "Tab", status: .working)
        let local = HerdrAgent(id: "local-terminal", terminal: "t4", app: "antigravity", name: "Local task",
            machine: nil, space: "Space", tab: "Tab", status: .working)
        model.receiveHerdrUpdate([first, second, codex, local], connected: true)
        XCTAssertEqual(model.running.count, 2)
        XCTAssertEqual(model.headerActivity().activeCount, 2)
        XCTAssertEqual(Set(model.running.map(\.id)).count, 2)
        XCTAssertTrue(model.running.allSatisfy { $0.provider == .antigravity && $0.threadID == nil })
        XCTAssertEqual(Set(model.running.compactMap { model.herdrTerminal(for: $0) }), Set([first.terminal, second.terminal]))
        await model.shutdown()
    }

    func testHerdrAntigravityTasksRemainVisibleAndOpenWithAntigravityModuleDisabled() async throws {
        let (model, defaults) = try fixture(provider: .antigravity, moduleEnabled: false, demo: false)
        XCTAssertFalse(model.isModuleEnabled(.antigravity))
        XCTAssertFalse(model.isModuleEnabled(.codex))
        model.close()
        let working = agent(.working, app: "antigravity")
        model.receiveHerdrUpdate([working], connected: true)
        let running = try XCTUnwrap(model.running.first)
        XCTAssertEqual(running.provider, .antigravity)
        XCTAssertEqual(model.visibleActivities.map(\.id), [running.id])
        XCTAssertEqual(model.headerActivity().activeCount, 1)
        XCTAssertEqual(model.herdrTerminal(for: running), working.terminal)
        model.receiveHerdrUpdate([agent(.done, app: "antigravity")], connected: true)
        let ended = try XCTUnwrap(model.pendingCompletions.first)
        XCTAssertEqual(model.alert?.latest.kind, .completed)
        model.onOpenActivity = { _ in .failed("Synthetic failure") }
        model.open(ended)
        let failed = try await TestWait.until { model.navigationError != nil }
        XCTAssertTrue(failed)
        XCTAssertTrue(model.isUnreadCompletion(ended))
        var opened = false
        model.onOpenActivity = { activity in
            opened = model.herdrTerminal(for: activity) == working.terminal
            return .openedConversation
        }
        model.open(ended)
        let finished = try await TestWait.until { opened && model.pendingCompletions.isEmpty }
        XCTAssertTrue(finished)
        XCTAssertEqual(defaults.string(forKey: "providerModule.antigravity"), "disabled")
        model.receiveHerdrUpdate([working], connected: true)
        defaults.set(false, forKey: "monitorSSH")
        model.receiveHerdrUpdate([working], connected: true)
        XCTAssertTrue(model.visibleActivities.isEmpty)
        XCTAssertFalse(model.canOpen(running))
        await model.shutdown()
    }

    func testAntigravityModuleResetPreservesHerdrReadStateAndNextTurn() async throws {
        let (model, defaults) = try fixture(provider: .antigravity)
        let working = agent(.working, app: "antigravity")
        let done = agent(.done, app: "antigravity")
        model.receiveHerdrUpdate([working], connected: true)
        model.receiveHerdrUpdate([done], connected: true)
        XCTAssertEqual(model.pendingCompletions.count, 1)
        model.markAllRead()
        XCTAssertTrue(model.pendingCompletions.isEmpty)

        var modules = ProviderModules(codexMode: .disabled, claudeMode: .disabled)
        modules.setMode(.disabled, for: .antigravity)
        modules.save(to: defaults)
        model.applySettings()
        XCTAssertFalse(model.isModuleEnabled(.antigravity))
        XCTAssertTrue(model.pendingCompletions.isEmpty)
        model.receiveHerdrUpdate([working], connected: true)
        model.receiveHerdrUpdate([done], connected: true)
        XCTAssertEqual(model.pendingCompletions.count, 1)
        defaults.set(false, forKey: "monitorSSH")
        model.refilterEmbeddedSessions()
        XCTAssertTrue(model.visibleActivities.isEmpty)
        defaults.set(true, forKey: "monitorSSH")
        model.refilterEmbeddedSessions()
        XCTAssertEqual(model.pendingCompletions.count, 1)
        await model.shutdown()
    }

    func testTrackedOpenRejectsLateResultsAcrossDisconnectAndReconnect() async throws {
        for reconnect in [false, true] {
            let (model, _) = try fixture()
            model.receiveHerdrUpdate([agent(.working)], connected: true)
            let done = agent(.done)
            model.receiveHerdrUpdate([done], connected: true)
            let card = try XCTUnwrap(model.pendingCompletions.first)
            var finish: CheckedContinuation<ActivityOpenOutcome, Never>?
            model.onOpenActivity = { _ in await withCheckedContinuation { finish = $0 } }
            model.open(card)
            let started = try await TestWait.until { finish != nil }
            XCTAssertTrue(started)
            model.receiveHerdrUpdate([], connected: false)
            XCTAssertFalse(model.canOpen(card))
            if reconnect {
                model.receiveHerdrUpdate([done], connected: true)
                XCTAssertTrue(model.canOpen(card))
            }
            finish?.resume(returning: .openedConversation)
            let finished = try await TestWait.until { model.openingActivityIDs.isEmpty }
            XCTAssertTrue(finished)
            XCTAssertTrue(model.isUnreadCompletion(card))
            XCTAssertNil(model.navigationError)
            await model.shutdown()
        }
    }

    func testPrivacyHidesTerminalTitleAndLocation() {
        let value = agent(.working)
        let visible = HerdrRowPresentation(value, hideProjects: false)
        XCTAssertEqual(visible.title, value.displayTitle)
        XCTAssertTrue(visible.location?.contains(value.terminal) == true)
        let hidden = HerdrRowPresentation(value, hideProjects: true)
        XCTAssertEqual(hidden.title, L10n.text("activity.hidden_name"))
        XCTAssertNil(hidden.location)
    }

    private func fixture(provider: AgentProvider = .codex, moduleEnabled: Bool = true, demo: Bool = true) throws -> (IslandModel, UserDefaults) {
        let domain = testDefaultsName("herdr-activity")
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        addTeardownBlock { removeTestDefaults(domain) }
        var modules = ProviderModules(codexMode: moduleEnabled && provider == .codex ? .enabled : .disabled,
                                      claudeMode: moduleEnabled && provider == .claude ? .enabled : .disabled)
        modules.setMode(moduleEnabled && provider == .antigravity ? .enabled : .disabled, for: .antigravity)
        modules.save(to: defaults)
        let folder = URL(fileURLWithPath: domain).deletingLastPathComponent()
        defaults.set(folder.appendingPathComponent("codex").path, forKey: "codexHome")
        defaults.set(folder.appendingPathComponent("claude").path, forKey: "claudeHome")
        defaults.set(false, forKey: IslandModel.monitorsDurableKey)
        let model = IslandModel(demo: demo, demoArguments: nil, defaults: defaults,
            installation: ProviderInstallationDetection(codexInstalled: false, claudeInstalled: false),
            historyDirectory: folder.appendingPathComponent("history"),
            completionDismissalStore: .init(fileURL: folder.appendingPathComponent("dismissals.json"), files: MacFileSystem()))
        model.hostApplicationResolver = { _, _, _ in [:] }
        return (model, defaults)
    }

    private func appName(for provider: AgentProvider) -> String {
        switch provider {
        case .codex: "codex"
        case .claude: "claude-code"
        case .antigravity: "antigravity"
        default: provider.rawValue
        }
    }

    private func agent(_ status: HerdrAgent.Status, app: String = "codex") -> HerdrAgent {
        .init(id: "remote-terminal", terminal: "term", app: app, name: "Task", machine: "remote",
              space: "Space", tab: "Tab", status: status)
    }
}
