import XCTest
@testable import PacerCore

final class ProjectSupportTests: XCTestCase {
    private func query(_ url: URL) throws -> [String: String] {
        let items = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }

    func testStarGoesThroughGitHubSignInAndReturnsToTheProject() throws {
        XCTAssertEqual(ProjectSupport.star.host, "github.com")
        XCTAssertEqual(ProjectSupport.star.path, "/login")
        XCTAssertEqual(try query(ProjectSupport.star)["return_to"], ProjectSupport.repository.path)
        XCTAssertEqual(ProjectSupport.repository.absoluteString, "https://github.com/wassryan/HerderPulse")
    }

    func testFeedbackOpensTheMatchingIssueForm() throws {
        for (url, template) in [(ProjectSupport.featureRequest, "feature_request.yml"), (ProjectSupport.bugReport, "bug_report.yml")] {
            XCTAssertEqual(url.path, ProjectSupport.repository.path + "/issues/new")
            XCTAssertEqual(try query(url)["template"], template)
        }
    }

    func testDonationLinksStayOnHTTPS() {
        for link in ProjectSupport.donationLinks {
            XCTAssertEqual(link.url.scheme, "https")
            XCTAssertFalse(link.title.isEmpty)
        }
    }


    func testOnlyQRCodesThatShipAreOffered() throws {
        XCTAssertEqual(ProjectSupport.codes(), [])
        XCTAssertEqual(ProjectSupport.qqGroupNumber, "")
        XCTAssertNil(ProjectSupport.qqGroupCode())
    }

    func testEveryLineOfThePageHasItsText() {
        for key in ["settings.pane.support", "support.thanks.title", "support.thanks.detail",
                    "support.star.title", "support.star.detail", "support.star.action", "support.star.feature", "support.star.bug",
                    "support.share.title", "support.share.detail", "support.share.action",
                    "support.share.copy", "support.share.copied", "support.share.subject", "support.share.message",
                    "support.coffee.title", "support.coffee.detail", "support.code.wechat", "support.code.wechat_hint",
                    "main.support.feedback", "support.qq.title", "support.qq.number", "support.qq.copy",
                    "support.qq.code", "support.qq.hint"] {
            XCTAssertNotEqual(L10n.text(key), key)
        }
    }
}
