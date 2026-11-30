import Testing
import Foundation
@testable import CalMeCore

struct UpdateCheckTests {
    @Test func comparesVersionsNumerically() {
        #expect(UpdateCheck.isNewer("v0.2.0", than: "0.1.0"))
        #expect(UpdateCheck.isNewer("0.1.10", than: "0.1.9"))   // not a string compare
        #expect(UpdateCheck.isNewer("1.0", than: "0.9.9"))
        #expect(!UpdateCheck.isNewer("1.0", than: "1.0.0"))     // missing parts count as 0
        #expect(!UpdateCheck.isNewer("0.1.0", than: "0.2.0"))
        #expect(!UpdateCheck.isNewer("nightly", than: "0.1.0")) // not a version: never offered
    }

    private func json(tag: String, url: String) -> Data {
        Data(#"{"tag_name": "\#(tag)", "html_url": "\#(url)", "name": "CalMe \#(tag)"}"#.utf8)
    }

    @Test func offersANewerGitHubRelease() {
        let r = UpdateCheck.newer(than: "0.1.0", json: json(tag: "v0.2.0", url: "https://github.com/Sean13L/cal-me/releases/tag/v0.2.0"))
        #expect(r == AppRelease(version: "0.2.0", url: URL(string: "https://github.com/Sean13L/cal-me/releases/tag/v0.2.0")!))
    }

    @Test func ignoresSameOlderBrokenOrOffSiteReleases() {
        #expect(UpdateCheck.newer(than: "0.2.0", json: json(tag: "v0.2.0", url: "https://github.com/x/y")) == nil)
        #expect(UpdateCheck.newer(than: "0.3.0", json: json(tag: "v0.2.0", url: "https://github.com/x/y")) == nil)
        #expect(UpdateCheck.newer(than: "0.1.0", json: Data("not json".utf8)) == nil)
        // The download button opens this link, so only GitHub over https is trusted.
        #expect(UpdateCheck.newer(than: "0.1.0", json: json(tag: "v9.0.0", url: "https://evil.example/calme.zip")) == nil)
        #expect(UpdateCheck.newer(than: "0.1.0", json: json(tag: "v9.0.0", url: "http://github.com/x/y")) == nil)
    }
}
