import Foundation
import PacerCore
import PacerMacSupport
import XCTest

final class HerdrLocalAntigravityRouteTests: XCTestCase {
    private let session = "e56a8937-0951-4e09-b18e-b5fe18485a5c"
    private let lockFile = URL(fileURLWithPath: "/synthetic/.gemini/antigravity-cli/presence/e56a8937-0951-4e09-b18e-b5fe18485a5c.lock")
    private let walFile = URL(fileURLWithPath: "/synthetic/.gemini/antigravity-cli/conversations/e56a8937-0951-4e09-b18e-b5fe18485a5c.db-wal")
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    func testRoutesByPresenceLockOrConversationWalInOwningLocalTerminal() throws {
        let first = agent("first", app: "antigravity")
        let second = agent("second", app: nil)
        let codex = agent("codex", app: "codex")
        let remote = agent("remote", app: "antigravity", machine: "shai")

        let byLock = try HerdrLocalAntigravityRoute.agent(
            sessionFiles: [lockFile, walFile],
            agents: [first, second, codex, remote],
            terminalPIDs: [first.terminal: 100, second.terminal: 200, codex.terminal: 250, remote.terminal: 300],
            processes: [110, 210, 260, 310],
            currentProcess: 999,
            files: { $0 == 110 || $0 == 310 ? [self.lockFile] : [] },
            started: { _ in self.start },
            parent: { [110: 100, 210: 200, 260: 250, 310: 300][$0] }
        )
        XCTAssertEqual(byLock, first)

        // Plain shell terminal in Herdr (`app == nil`) running `agy` manually also matches by open WAL.
        let byPlainShell = try HerdrLocalAntigravityRoute.agent(
            sessionFiles: [lockFile, walFile],
            agents: [first, second, codex],
            terminalPIDs: [first.terminal: 100, second.terminal: 200, codex.terminal: 250],
            processes: [110, 210, 260],
            currentProcess: 999,
            files: { $0 == 210 ? [self.walFile] : [] },
            started: { _ in self.start },
            parent: { [110: 100, 210: 200, 260: 250][$0] }
        )
        XCTAssertEqual(byPlainShell, second)
    }

    func testAmbiguousTerminalsThrowInsteadOfGuessing() {
        let first = agent("first", app: "antigravity")
        let second = agent("second", app: "antigravity")
        XCTAssertThrowsError(try HerdrLocalAntigravityRoute.agent(
            sessionFiles: [lockFile],
            agents: [first, second],
            terminalPIDs: [first.terminal: 100, second.terminal: 200],
            processes: [110, 210],
            currentProcess: 999,
            files: { _ in [self.lockFile] },
            started: { _ in self.start },
            parent: { [110: 100, 210: 200][$0] }
        )) {
            XCTAssertEqual($0 as? HerdrAppError, .focusFailed)
        }
    }

    func testCLIHomeAndExistingSessionFileDiscovery() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("herdr-agy-route-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let desktop = root.appendingPathComponent(".gemini/antigravity", isDirectory: true)
        let cli = root.appendingPathComponent(".gemini/antigravity-cli", isDirectory: true)
        XCTAssertEqual(HerdrLocalAntigravityRoute.cliHome(for: desktop).standardizedFileURL, cli.standardizedFileURL)
        XCTAssertEqual(HerdrLocalAntigravityRoute.cliHome(for: cli).standardizedFileURL, cli.standardizedFileURL)

        let presence = cli.appendingPathComponent("presence", isDirectory: true)
        try FileManager.default.createDirectory(at: presence, withIntermediateDirectories: true)
        let lock = presence.appendingPathComponent("\(session).lock")
        try Data().write(to: lock)
        XCTAssertEqual(HerdrLocalAntigravityRoute.existingSessionFiles(session: session, home: desktop).map(\.lastPathComponent), ["\(session).lock"])
        XCTAssertFalse(HerdrLocalAntigravityRoute.hasDesktopConversation(session: session, home: desktop))

        let desktopConversations = desktop.appendingPathComponent("conversations", isDirectory: true)
        try FileManager.default.createDirectory(at: desktopConversations, withIntermediateDirectories: true)
        try Data().write(to: desktopConversations.appendingPathComponent("\(session).db"))
        XCTAssertTrue(HerdrLocalAntigravityRoute.hasDesktopConversation(session: session, home: desktop))
    }

    private func agent(_ id: String, app: String?, machine: String? = nil) -> HerdrAgent {
        .init(id: id, terminal: id + "/t1", app: app, name: nil, machine: machine,
              space: "HerdrPulse", tab: "1", status: .working)
    }
}
