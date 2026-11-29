import EventKit
import Foundation
import CalMeCore

/// Reads (never writes) the calendars Sean picked in Settings and removes cross-calendar duplicates.
final class CalendarSource: ClassProvider, @unchecked Sendable {
    static let defaultExcluded: Set<String> = ["Birthdays", "Siri Suggestions"]
    private var store = EKEventStore()

    enum Access { case unknown, granted, denied }
    private(set) var access: Access = .unknown

    func requestAccess() async -> Access {
        let granted = (try? await store.requestFullAccessToEvents()) ?? false
        // A store created before access was granted keeps returning no calendars; start a fresh one.
        if granted { store = EKEventStore() }
        access = granted ? .granted : .denied
        return access
    }

    /// All calendar titles, for the Settings toggles.
    func calendarTitles() -> [String] { store.calendars(for: .event).map(\.title).sorted() }

    /// Calendars Sean turned on; default is everything except the noisy system ones.
    var enabledTitles: Set<String> {
        if let saved = UserDefaults.standard.stringArray(forKey: "calendars") { return Set(saved) }
        return Set(calendarTitles()).subtracting(Self.defaultExcluded)
    }

    func events(in interval: DateInterval) async -> [CalEvent] {
        // An AI tool call can arrive before the window has asked; ask here so the store is fresh.
        if access == .unknown { _ = await requestAccess() }
        guard access == .granted else { return [] }
        let enabled = enabledTitles
        let calendars = store.calendars(for: .event).filter { enabled.contains($0.title) }
        guard !calendars.isEmpty else { return [] }
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: calendars)
        let events = store.events(matching: predicate)
            .sorted { $0.startDate < $1.startDate }
            .map { CalEvent(id: $0.eventIdentifier ?? UUID().uuidString, title: $0.title ?? "",
                            start: $0.startDate, end: $0.endDate, isAllDay: $0.isAllDay,
                            calendarName: $0.calendar.title) }
        return EventDeduper.dedupe(events)
    }
}
