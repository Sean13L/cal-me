import Foundation

/// A calendar event, independent of EventKit so the logic is testable.
public struct CalEvent: Hashable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    public var calendarName: String
    public var notes: String

    public init(id: String, title: String, start: Date, end: Date, isAllDay: Bool, calendarName: String, notes: String = "") {
        self.id = id; self.title = title; self.start = start; self.end = end
        self.isAllDay = isAllDay; self.calendarName = calendarName; self.notes = notes
    }
}

public enum ClassKind: Sendable { case lecture, tutorial, lab, seminar, otherClass, other }

/// UW class components as they appear in schedule titles ("MTHEL298 - SEM 003"). TST (a test sitting) is left out:
/// it's an exam, not a weekly class.
let classComponents: [String: String] = [
    "LEC": "lecture", "TUT": "tutorial", "LAB": "lab", "SEM": "seminar", "PRA": "practicum", "STU": "studio",
    "CLN": "clinic", "DIS": "discussion", "ENS": "ensemble", "FLD": "field studies", "ORL": "oral",
    "RDG": "reading", "WSP": "workshop", "PRJ": "project", "OLN": "online",
]

private var classPattern: Regex<(Substring, Substring, Substring)> { /^\s*([A-Za-z]{2,6}\s?\d{3}[A-Za-z]?)\s*-\s*([A-Za-z]{3})\b/ }

extension CalEvent {
    public var courseCode: String? { CourseCode.normalize(title) }

    /// "lecture", "seminar", "lab"… for a class event; nil for anything else.
    public var component: String? {
        guard let m = title.firstMatch(of: classPattern) else { return nil }
        return classComponents[m.2.uppercased()]
    }

    public var classKind: ClassKind {
        switch component {
        case "lecture": .lecture
        case "tutorial": .tutorial
        case "lab": .lab
        case "seminar": .seminar
        case nil: .other
        default: .otherClass
        }
    }

    /// "MATH101 - LEC 001" → "MATH101 lecture", "MTHEL298 - SEM 003" → "MTHEL298 seminar"; anything else unchanged.
    public var displayTitle: String {
        guard let m = title.firstMatch(of: classPattern), let c = classComponents[m.2.uppercased()] else { return title }
        return "\(m.1.replacing(" ", with: "")) \(c)"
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
