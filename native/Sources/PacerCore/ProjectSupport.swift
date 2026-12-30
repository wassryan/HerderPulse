import Foundation

/// Where the Support page leads. Pacer never signs in to GitHub: each link opens
/// in the browser that holds the user's session.
public enum ProjectSupport {
    public struct Code: Equatable, Sendable {
        public let titleKey: String
        public let hintKey: String
        public let image: URL
    }

    public struct DonationLink: Equatable, Sendable {
        public let title: String
        public let url: URL
    }

    public static let repository = URL(string: "https://github.com/wassryan/Herder-Pacer-Plugin")!
    /// Where a failed update check or download sends people for the full
    /// installer: the latest GitHub Release, and a download site that needs no
    /// GitHub access.
    public static let latestRelease = URL(string: "https://github.com/wassryan/Herder-Pacer-Plugin/releases/latest")!
    public static let downloadMirror = URL(string: "https://github.com/wassryan/Herder-Pacer-Plugin/releases")!
    /// The link GitHub's own Star button uses when signed out. A signed-in browser
    /// goes straight to the project; a signed-out one signs in and then returns
    /// there, so either way the next click is Star.
    public static let star = URL(string: "https://github.com/login?return_to=%2Fwassryan%2FHerder-Pacer-Plugin")!
    /// GitHub keeps these addresses through its own sign-in.
    public static let featureRequest = URL(string: "https://github.com/wassryan/Herder-Pacer-Plugin/issues/new?template=feature_request.yml")!
    public static let bugReport = URL(string: "https://github.com/wassryan/Herder-Pacer-Plugin/issues/new?template=bug_report.yml")!

    public static let donationLinks: [DonationLink] = []
    private static let codeResources = [(resource: "support-wechat", titleKey: "support.code.wechat", hintKey: "support.code.wechat_hint")]

    /// The QQ group: a number to copy and, when its image ships, a code to scan
    /// (it opens https://qm.qq.com/q/5AieQJsCWY).
    public static let qqGroupNumber = "1131553244"

    public static func qqGroupCode(in bundle: Bundle = L10n.resourceBundle) -> Code? {
        bundle.url(forResource: "support-qq-group", withExtension: "png")
            .map { Code(titleKey: "support.qq.code", hintKey: "support.qq.hint", image: $0) }
    }

    /// A QR code is offered only when its image ships with the app.
    public static func codes(in bundle: Bundle = L10n.resourceBundle) -> [Code] {
        codeResources.compactMap { code in
            bundle.url(forResource: code.resource, withExtension: "png").map { Code(titleKey: code.titleKey, hintKey: code.hintKey, image: $0) }
        }
    }
}
