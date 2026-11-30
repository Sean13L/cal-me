import Foundation

/// What was typed into ⌘K: a leading ">" lists only commands; a question goes to Ask AI.
public struct PaletteInput: Equatable {
    public var text: String
    public var commandsOnly: Bool

    public init(text: String, commandsOnly: Bool) { self.text = text; self.commandsOnly = commandsOnly }

    public init(_ raw: String) {
        let t = raw.trimmingCharacters(in: .whitespaces)
        commandsOnly = t.hasPrefix(">")
        text = commandsOnly ? String(t.dropFirst()).trimmingCharacters(in: .whitespaces) : t
    }

    private static let questionWords: Set<String> = [
        "what", "what's", "whats", "when", "where", "which", "who", "why", "how",
        "should", "can", "could", "do", "does", "did", "is", "are", "am", "will", "would",
    ]

    /// "?" anywhere, or a question word first: Return asks AI instead of making a to-do.
    public var isQuestion: Bool {
        guard !commandsOnly, !text.isEmpty else { return false }
        if text.contains("?") { return true }
        let first = text.split(separator: " ").first.map { $0.lowercased().replacingOccurrences(of: "’", with: "'") } ?? ""
        return Self.questionWords.contains(first)
    }

    /// Newest first, case-insensitive dedupe, at most `max`.
    public static func pushRecent(_ query: String, into list: [String], max: Int = 5) -> [String] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return list }
        return Array(([q] + list.filter { $0.caseInsensitiveCompare(q) != .orderedSame }).prefix(max))
    }

    /// Every typed word must appear in the command's title or keywords.
    public static func matches(_ query: String, title: String, keywords: String) -> Bool {
        let hay = title + " " + keywords
        return query.split(separator: " ").allSatisfy {
            hay.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }
}
