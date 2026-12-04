import Foundation

public struct QuickAddResult: Equatable, Sendable {
    public var title: String
    public var laneCode: String?
    public var due: Date?
    public var dueHasTime: Bool
    public var blockMinutes: Int?
    public var scope: Scope
    public var priority: Int

    public init(title: String, laneCode: String?, due: Date?, dueHasTime: Bool, blockMinutes: Int?, scope: Scope, priority: Int) {
        self.title = title; self.laneCode = laneCode; self.due = due; self.dueHasTime = dueHasTime
        self.blockMinutes = blockMinutes; self.scope = scope; self.priority = priority
    }
}

/// One-line capture: "CS135 A09 Q3 tue 2pm 1h". Weekdays, today/tomorrow and times are parsed here
/// (deterministic); other date phrases ("dec 3") fall back to NSDataDetector.
public enum QuickAddParser {
    private static let weekdays: [String: Int] = [
        "sun": 1, "sunday": 1, "mon": 2, "monday": 2, "tue": 3, "tues": 3, "tuesday": 3,
        "wed": 4, "wednesday": 4, "thu": 5, "thur": 5, "thurs": 5, "thursday": 5,
        "fri": 6, "friday": 6, "sat": 7, "saturday": 7,
    ]

    public static func parse(_ text: String, now: Date, knownLanes: Set<String>,
                             calendar cal: Calendar = .current) -> QuickAddResult {
        var rest = " " + text + " "
        var result = QuickAddResult(title: "", laneCode: nil, due: nil, dueHasTime: false,
                                    blockMinutes: nil, scope: .day, priority: 0)

        // Lane: a course code, or a known lane name as the first word.
        if let code = CourseCode.normalize(text), knownLanes.contains(code) {
            result.laneCode = code
        } else if let first = text.split(separator: " ").first.map(String.init),
                  let lane = knownLanes.first(where: { $0.caseInsensitiveCompare(first) == .orderedSame }) {
            result.laneCode = lane
        }

        // Priority.
        if let m = rest.firstMatch(of: /\s(!{1,3})(?=\s)/) {
            result.priority = m.1.count
            rest.replaceSubrange(m.range, with: " ")
        }

        // Scope.
        for (phrase, scope) in [("this week", Scope.week), ("this month", .month), ("someday", .someday)] {
            if let r = rest.range(of: " \(phrase) ", options: .caseInsensitive) {
                result.scope = scope
                rest.replaceSubrange(r, with: " ")
            }
        }

        // Duration: 1h, 1.5h, 90m.
        if let m = rest.firstMatch(of: /\s(\d+(?:\.\d+)?)h(?=\s)/), let h = Double(m.1) {
            result.blockMinutes = Int(h * 60); rest.replaceSubrange(m.range, with: " ")
        } else if let m = rest.firstMatch(of: /\s(\d+)m(?=\s)/), let mins = Int(m.1) {
            result.blockMinutes = mins; rest.replaceSubrange(m.range, with: " ")
        }

        // Time of day: 2pm, 9:30am, 14:00.
        var time: (h: Int, m: Int)?
        if let m = rest.firstMatch(of: /(?i)\s(1[0-2]|0?[1-9])(?::([0-5]\d))?\s?(am|pm)(?=\s)/), var h = Int(m.1) {
            let mins = m.2.flatMap { Int($0) } ?? 0
            let pm = m.3.lowercased() == "pm"
            if pm && h != 12 { h += 12 } else if !pm && h == 12 { h = 0 }
            time = (h, mins); rest.replaceSubrange(m.range, with: " ")
        } else if let m = rest.firstMatch(of: /\s([01]?\d|2[0-3]):([0-5]\d)(?=\s)/), let h = Int(m.1), let mins = Int(m.2) {
            time = (h, mins); rest.replaceSubrange(m.range, with: " ")
        }

        // Day: weekday, today/tomorrow, or a detected date.
        let today = cal.startOfDay(for: now)
        var day: Date?
        if let m = rest.firstMatch(of: /(?i)\s(today|tonight|tomorrow|tmrw)(?=\s)/) {
            let word = m.1.lowercased()
            day = cal.date(byAdding: .day, value: word == "tomorrow" || word == "tmrw" ? 1 : 0, to: today)
            rest.replaceSubrange(m.range, with: " ")
        } else if let target = weekdayToken(in: rest) {
            let ahead = (target.weekday - cal.component(.weekday, from: today) + 7) % 7
            var candidate = cal.date(byAdding: .day, value: ahead, to: today)!
            if ahead == 0, let t = time,
               let at = cal.date(bySettingHour: t.h, minute: t.m, second: 0, of: candidate), at <= now {
                candidate = cal.date(byAdding: .day, value: 7, to: candidate)!
            }
            day = candidate
            rest.replaceSubrange(target.range, with: " ")
        } else if let detected = detectDate(in: rest) {
            day = cal.startOfDay(for: detected.date)
            if time == nil, detected.hasTime {
                let c = cal.dateComponents([.hour, .minute], from: detected.date)
                time = (c.hour ?? 0, c.minute ?? 0)
            }
            rest.replaceSubrange(detected.range, with: " ")
        }
        if day == nil, time != nil { day = today }

        if let day {
            if let t = time {
                result.due = cal.date(bySettingHour: t.h, minute: t.m, second: 0, of: day)
                result.dueHasTime = true
            } else {
                result.due = day
            }
        } else if result.scope == .week || result.scope == .month {
            result.due = today
        }

        result.title = rest.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return result
    }

    /// A typed time on its own: "4:30p", "4pm", "16:30", "noon" → (16, 30). Nil when it isn't just a time.
    public static func timeOfDay(_ text: String, calendar cal: Calendar = .current) -> (hour: Int, minute: Int)? {
        var t = text.trimmingCharacters(in: .whitespaces).lowercased()
        if t == "noon" { return (12, 0) }
        if t == "midnight" { return (0, 0) }
        if t.hasSuffix("a") || t.hasSuffix("p") { t += "m" } // "4:30p" is how people type it
        let r = parse(t, now: Date(), knownLanes: [], calendar: cal)
        guard r.dueHasTime, r.title.isEmpty, let d = r.due else { return nil }
        let c = cal.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0, c.minute ?? 0)
    }

    /// First whitespace-delimited word in `text` that names a weekday.
    private static func weekdayToken(in text: String) -> (weekday: Int, range: Range<String.Index>)? {
        for m in text.matches(of: /\s([A-Za-z]+)(?=\s)/) {
            if let w = weekdays[m.1.lowercased()] { return (w, m.range) }
        }
        return nil
    }

    private static func detectDate(in text: String) -> (date: Date, hasTime: Bool, range: Range<String.Index>)? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue),
              let match = detector.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let date = match.date, let range = Range(match.range, in: text),
              // "4.5 - 4.7" is a section range, not a date: require a month name or a slash.
              text[range].contains(where: { $0.isLetter || $0 == "/" }) else { return nil }
        let hasTime = text[range].rangeOfCharacter(from: .decimalDigits) != nil && text[range].contains(":")
        return (date, hasTime, range)
    }
}
