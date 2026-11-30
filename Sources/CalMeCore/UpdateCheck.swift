import Foundation

/// A published CalMe release newer than the running one.
public struct AppRelease: Equatable, Sendable {
    public let version: String
    /// The GitHub release page, where the download lives.
    public let url: URL
    public init(version: String, url: URL) { self.version = version; self.url = url }
}

/// "Is there a newer CalMe on GitHub?" with no dependencies: reads the latest-release JSON, compares versions.
/// GitHub's `releases/latest` already leaves out drafts and pre-releases.
public enum UpdateCheck {
    public static let latestReleaseURL = URL(string: "https://api.github.com/repos/Sean13L/cal-me/releases/latest")!

    /// The release in `json` when it's newer than `current` and links to GitHub over https; otherwise nil.
    public static func newer(than current: String, json: Data) -> AppRelease? {
        struct Payload: Decodable { let tag_name: String; let html_url: String }
        guard let p = try? JSONDecoder().decode(Payload.self, from: json),
              let url = URL(string: p.html_url), url.scheme == "https", url.host == "github.com",
              isNewer(p.tag_name, than: current) else { return nil }
        return AppRelease(version: clean(p.tag_name), url: url)
    }

    /// Numeric, part by part ("0.1.10" > "0.1.9"); missing parts are 0; anything that isn't a version is never newer.
    public static func isNewer(_ candidate: String, than current: String) -> Bool {
        guard let a = parts(candidate), let b = parts(current) else { return false }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0, y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    private static func clean(_ tag: String) -> String { tag.hasPrefix("v") || tag.hasPrefix("V") ? String(tag.dropFirst()) : tag }

    private static func parts(_ version: String) -> [Int]? {
        let nums = clean(version).split(separator: ".").map { Int($0) }
        return nums.isEmpty || nums.contains(nil) ? nil : nums.compactMap { $0 }
    }
}
