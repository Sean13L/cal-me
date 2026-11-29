import Foundation

/// Week math for a term whose weeks run Sunday to Saturday from `start` (week 0).
public struct TermCalendar: Sendable {
    public let start: Date
    public let readingWeek: Int
    public let examWeek: Int
    public let calendar: Calendar

    public init(start: Date, readingWeek: Int, examWeek: Int, calendar: Calendar = .current) {
        self.calendar = calendar
        self.start = calendar.startOfDay(for: start)
        self.readingWeek = readingWeek
        self.examWeek = examWeek
    }

    public func weekIndex(of date: Date) -> Int {
        // Whole calendar days, so a DST change never shifts a week boundary.
        let days = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
        return Int((Double(days) / 7).rounded(.down))
    }

    public func weekInterval(_ index: Int) -> DateInterval {
        let s = calendar.date(byAdding: .day, value: index * 7, to: start)!
        let e = calendar.date(byAdding: .day, value: 7, to: s)!
        return DateInterval(start: s, end: e)
    }

    public func weekLabel(_ index: Int) -> String {
        let s = weekInterval(index).start
        let last = calendar.date(byAdding: .day, value: 6, to: s)!
        let sameMonth = calendar.component(.month, from: s) == calendar.component(.month, from: last)
        return TimeCopy.format(s, "MMM d") + " to " + TimeCopy.format(last, sameMonth ? "d" : "MMM d")
    }
}
