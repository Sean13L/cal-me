import Foundation

/// The ChatGPT models Codex offers, read from the catalog Codex itself keeps at ~/.codex/models_cache.json,
/// so the list stays current without CalMe hard-coding names that change often.
public enum CodexModels {
    public struct Model: Equatable, Sendable {
        public let slug: String
        public let efforts: [String]
    }

    /// Models Codex shows in its own picker (visibility "list"), in its order. Empty if the file is missing or unreadable.
    public static func parse(_ data: Data) -> [Model] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let models = root["models"] as? [[String: Any]] else { return [] }
        return models.compactMap { m in
            guard let slug = m["slug"] as? String, m["visibility"] as? String == "list" else { return nil }
            let levels = (m["supported_reasoning_levels"] as? [[String: Any]])?.compactMap { $0["effort"] as? String } ?? []
            return Model(slug: slug, efforts: levels)
        }
    }

    public static func load(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [Model] {
        (try? Data(contentsOf: home.appending(path: ".codex/models_cache.json"))).map(parse) ?? []
    }
}
