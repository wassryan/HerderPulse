import Foundation
import PacerCore
import PacerMacSupport
import XCTest
@testable import PacerIsland

@MainActor
final class AntigravityConversationOpenerTests: XCTestCase {
    private let home = URL(fileURLWithPath: "/synthetic/.gemini/antigravity", isDirectory: true)
    private let session = "e56a8937-0951-4e09-b18e-b5fe18485a5c"

    func testCLITaskRunningInHerdrOpensHerdrInsteadOfDesktop() async {
        let agent = HerdrAgent(id: "local-agy", terminal: "t1b", app: "antigravity", name: nil, machine: nil,
                               space: "HerdrPulse", tab: "1", status: .working)
        var openedHerdr: String?
        var openedDesktop = false
        let outcome = await AntigravityConversationOpener.open(
            task(),
            home: home,
            herdrLookup: { _, _ in agent },
            openHerdr: { value in openedHerdr = value.terminal; return .openedConversation },
            hostLookup: { _, _ in nil },
            hasCLIState: { _, _ in true },
            hasDesktopState: { _, _ in false },
            openDesktop: { openedDesktop = true; return true }
        )
        XCTAssertEqual(outcome, .openedConversation)
        XCTAssertEqual(openedHerdr, "t1b")
        XCTAssertFalse(openedDesktop)
    }

    func testMatchedHerdrFocusFailureDoesNotFallBackToDesktop() async {
        let agent = HerdrAgent(id: "local-agy", terminal: "t1b", app: "antigravity", name: nil, machine: nil,
                               space: "HerdrPulse", tab: "1", status: .working)
        var openedDesktop = false
        let outcome = await AntigravityConversationOpener.open(
            task(),
            home: home,
            herdrLookup: { _, _ in agent },
            openHerdr: { _ in .failed("Herdr focus failed") },
            hostLookup: { _, _ in nil },
            hasCLIState: { _, _ in true },
            hasDesktopState: { _, _ in false },
            openDesktop: { openedDesktop = true; return true }
        )
        XCTAssertEqual(outcome, .failed("Herdr focus failed"))
        XCTAssertFalse(openedDesktop)
    }

    func testCLITaskInNonHerdrTerminalActivatesHostInsteadOfDesktop() async {
        let host = HostApplication(bundleIdentifier: "com.mitchellh.ghostty",
                                   bundleURL: URL(fileURLWithPath: "/Applications/Ghostty.app"), name: "Ghostty")
        var activated: String?
        var openedDesktop = false
        let outcome = await AntigravityConversationOpener.open(
            task(),
            home: home,
            herdrLookup: { _, _ in nil },
            hostLookup: { _, _ in host },
            activateHost: { value in activated = value.bundleIdentifier; return .openedConversation },
            hasCLIState: { _, _ in true },
            hasDesktopState: { _, _ in false },
            openDesktop: { openedDesktop = true; return true }
        )
        XCTAssertEqual(outcome, .openedConversation)
        XCTAssertEqual(activated, "com.mitchellh.ghostty")
        XCTAssertFalse(openedDesktop)
    }

    func testCLIOnlySessionWithoutRunningHostDoesNotLaunchDesktop() async {
        var openedDesktop = false
        let outcome = await AntigravityConversationOpener.open(
            task(),
            home: home,
            herdrLookup: { _, _ in nil },
            hostLookup: { _, _ in nil },
            hasCLIState: { _, _ in true },
            hasDesktopState: { _, _ in false },
            openDesktop: { openedDesktop = true; return true }
        )
        XCTAssertEqual(outcome, .failed(L10n.text("activity.open_failed")))
        XCTAssertFalse(openedDesktop)
    }

    func testDesktopSessionStillOpensAntigravityDesktop() async {
        var openedDesktop = false
        let outcome = await AntigravityConversationOpener.open(
            task(),
            home: home,
            herdrLookup: { _, _ in nil },
            hostLookup: { _, _ in nil },
            hasCLIState: { _, _ in false },
            hasDesktopState: { _, _ in true },
            openDesktop: { openedDesktop = true; return true }
        )
        XCTAssertEqual(outcome, .openedApplication)
        XCTAssertTrue(openedDesktop)
    }

    private func task() -> SessionActivity {
        var activity = SessionActivity.observedSession(provider: .antigravity, session: session, stage: .tool, at: Date())
        activity.applyObservedTurn(.working(.tool), id: "turn-1", started: Date(), at: Date(), live: true)
        return activity
    }
}
