import Foundation

/// Course codes as Sean writes them ("MATH137", "MATH 137", "math137 - LEC 005") normalized to "MATH 137".
public enum CourseCode {
    public static func normalize(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        guard let m = trimmed.prefixMatch(of: /([A-Za-z]{2,6})\s?(\d{3})(?!\d)/) else { return nil }
        return "\(m.1.uppercased()) \(m.2)"
    }
}
