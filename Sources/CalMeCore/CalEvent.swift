import Foundation

/// A calendar event, independent of EventKit so the logic is testable.
public struct CalEvent: Hashable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    public var calendarName: String

    public init(id: String, title: String, start: Date, end: Date, isAllDay: Bool, calendarName: String) {
        self.id = id; self.title = title; self.start = start; self.end = end
        self.isAllDay = isAllDay; self.calendarName = calendarName
    }
}

public enum ClassKind: Sendable { case lecture, tutorial, other }

private var classPattern: Regex<(Substring, Substring, Substring)> { /^\s*([A-Za-z]{2,6}\s?\d{3})\s*-\s*(LEC|TUT)\b/ }

extension CalEvent {
    public var courseCode: String? { CourseCode.normalize(title) }

    public var classKind: ClassKind {
        guard let m = title.firstMatch(of: classPattern) else { return .other }
        return m.2.uppercased() == "LEC" ? .lecture : .tutorial
    }

    /// "MATH137 - LEC 005" → "MATH137 lecture"; anything else unchanged.
    public var displayTitle: String {
        guard let m = title.firstMatch(of: classPattern) else { return title }
        let code = m.1.replacing(" ", with: "")
        return "\(code) \(m.2.uppercased() == "LEC" ? "lecture" : "tutorial")"
    }
}

public enum EventDeduper {
    /// Drops repeats of the same event across calendars (e.g. "Calendar" and "UW Flow schedule").
    public static func dedupe(_ events: [CalEvent]) -> [CalEvent] {
        var seen = Set<String>()
        return events.filter { e in
            let title = e.title.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
            return seen.insert("\(title)|\(e.start.timeIntervalSince1970)|\(e.end.timeIntervalSince1970)").inserted
        }
    }
}

/// Where class events come from: EventKit in the app, fakes in tests.
public protocol ClassProvider: Sendable {
    func events(in interval: DateInterval) async -> [CalEvent]
}
