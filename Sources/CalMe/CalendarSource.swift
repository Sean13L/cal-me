import AppKit
import EventKit
import Synchronization
import Foundation
import CalMeCore

/// Reads the calendars Sean picked in Settings (deduplicated) and saves the events he adds or edits in CalMe,
/// so they also show in Apple Calendar and on his iPhone.
final class CalendarSource: ClassProvider, @unchecked Sendable {
    static let defaultExcluded: Set<String> = ["Birthdays", "Siri Suggestions"]
    /// Title prefix of the events CalMe writes for task blocks; they're hidden on read (the block already shows).
    static let taskMarker = "[Task] "
    /// Task blocks get a calendar of their own: their own colour in Calendar.app, and one click hides them all.
    static let taskCalendarTitle = "CalMe Tasks"
    /// The events CalMe wrote for task blocks (set by each sync), hidden on read even when they had to go in
    /// another calendar. By id, so the user's own events are never hidden for their title.
    let mirrorIDs = Mutex<Set<String>>([])

    /// The task-block calendar's title, making it on first use in the default calendar's account.
    /// Falls back to the default calendar if that account won't take a new one.
    func taskCalendar() -> String {
        let store = self.store
        if store.calendars(for: .event).contains(where: { $0.title == Self.taskCalendarTitle && $0.allowsContentModifications }) {
            return Self.taskCalendarTitle
        }
        guard let source = store.defaultCalendarForNewEvents?.source else { return defaultCalendarTitle }
        let c = EKCalendar(for: .event, eventStore: store)
        c.title = Self.taskCalendarTitle
        c.source = source
        return (try? store.saveCalendar(c, commit: true)) != nil ? Self.taskCalendarTitle : defaultCalendarTitle
    }
    // Locked: requestAccess() swaps the store while launch-time tasks are still reading it,
    // and an unguarded swap freed the old store mid-call (EXC_BAD_ACCESS in EventKit).
    private let storeLock = NSLock()
    private var _store = EKEventStore()
    private var store: EKEventStore {
        get { storeLock.withLock { _store } }
        set { storeLock.withLock { _store = newValue } }
    }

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

    /// Calendars CalMe may add events to.
    func writableCalendarTitles() -> [String] {
        store.calendars(for: .event).filter(\.allowsContentModifications).map(\.title).sorted()
    }

    /// Writable calendars with their colours, in one pass over the store (the event editor's picker).
    func writableCalendars() -> [(title: String, hex: String?)] {
        store.calendars(for: .event).filter(\.allowsContentModifications)
            .map { ($0.title, Self.hex($0.cgColor)) }
            .sorted { $0.title < $1.title }
    }

    /// Where new events go unless Sean picks another: "Calendar" if it exists, else the system default.
    var defaultCalendarTitle: String {
        let titles = writableCalendarTitles()
        return titles.contains("Calendar") ? "Calendar" : (store.defaultCalendarForNewEvents?.title ?? titles.first ?? "")
    }

    /// Full details of an event for the editor.
    func draft(id: String) -> EventDraft? {
        guard let e = store.event(withIdentifier: id) else { return nil }
        var d = EventDraft(id: id, title: e.title ?? "", start: e.startDate, end: e.endDate, allDay: e.isAllDay,
                           calendarTitle: e.calendar.title)
        d.location = e.location ?? ""
        d.url = e.url?.absoluteString ?? ""
        d.notes = e.notes ?? ""
        d.alertMinutes = e.alarms?.first.map { Int(-$0.relativeOffset / 60) }
        if let rule = e.recurrenceRules?.first {
            d.repeats = switch rule.frequency { case .daily: .daily; case .weekly: .weekly; case .monthly: .monthly; case .yearly: .yearly; @unknown default: .never }
        }
        return d
    }

    @discardableResult
    func save(_ d: EventDraft) throws -> String {
        let store = self.store  // one store for fetch and save; a swap mid-way would mix objects across stores
        let event = d.id.flatMap { store.event(withIdentifier: $0) } ?? EKEvent(eventStore: store)
        let cal = Calendar.current
        event.title = d.title.isEmpty ? "New Event" : d.title
        event.isAllDay = d.allDay
        event.startDate = d.allDay ? cal.startOfDay(for: d.start) : d.start
        // EventKit treats an all-day endDate as inclusive: next midnight would make it a two-day event
        event.endDate = d.allDay ? cal.startOfDay(for: d.start) : max(d.end, d.start.addingTimeInterval(900))
        event.location = d.location.isEmpty ? nil : d.location
        event.notes = d.notes.isEmpty ? nil : d.notes
        event.url = URL(string: d.url.trimmingCharacters(in: .whitespaces)).flatMap { $0.scheme == nil ? nil : $0 }
        event.alarms = d.alertMinutes.map { [EKAlarm(relativeOffset: TimeInterval(-$0 * 60))] }
        let freq: EKRecurrenceFrequency? = switch d.repeats { case .never: nil; case .daily: .daily; case .weekly: .weekly; case .monthly: .monthly; case .yearly: .yearly }
        event.recurrenceRules = freq.map { [EKRecurrenceRule(recurrenceWith: $0, interval: 1, end: nil)] }
        if let c = store.calendars(for: .event).first(where: { $0.title == d.calendarTitle && $0.allowsContentModifications }) {
            event.calendar = c
        } else if event.calendar == nil {
            event.calendar = store.defaultCalendarForNewEvents
        }
        try store.save(event, span: .thisEvent, commit: true)
        return event.eventIdentifier ?? ""
    }

    /// Moves or resizes an event (drag on the grid).
    func retime(id: String, start: Date, end: Date) throws {
        let store = self.store
        guard let e = store.event(withIdentifier: id), e.calendar.allowsContentModifications else { return }
        e.startDate = start
        e.endDate = end
        try store.save(e, span: .thisEvent, commit: true)
    }

    /// Calendar colours as hex, for events that aren't a course.
    func colorHex(calendarTitle: String) -> String? {
        Self.hex(store.calendars(for: .event).first(where: { $0.title == calendarTitle })?.cgColor)
    }

    private static func hex(_ cg: CGColor?) -> String? {
        guard let cg, let c = NSColor(cgColor: cg)?.usingColorSpace(.sRGB) else { return nil }
        return String(format: "#%02X%02X%02X", Int(c.redComponent * 255), Int(c.greenComponent * 255), Int(c.blueComponent * 255))
    }

    func delete(id: String) throws {
        let store = self.store
        guard let event = store.event(withIdentifier: id) else { return }
        try store.remove(event, span: .thisEvent, commit: true)
    }

    /// Asked by every event block on every frame of a resize, so remembered per event.
    /// shortcut: never cleared, so a calendar made read-only while CalMe runs stays editable here until relaunch.
    private let editable = Mutex<[String: Bool]>([:])
    func canEdit(id: String) -> Bool {
        if let known = editable.withLock({ $0[id] }) { return known }
        let can = store.event(withIdentifier: id)?.calendar.allowsContentModifications ?? false
        editable.withLock { $0[id] = can }
        return can
    }

    func events(in interval: DateInterval) async -> [CalEvent] {
        // An AI tool call can arrive before the window has asked; ask here so the store is fresh.
        if access == .unknown { _ = await requestAccess() }
        guard access == .granted else { return [] }
        let enabled = enabledTitles
        let store = self.store  // one store for the whole query, even if a swap lands mid-way
        let calendars = store.calendars(for: .event).filter { enabled.contains($0.title) }
        guard !calendars.isEmpty else { return [] }
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: calendars)
        let events = store.events(matching: predicate)
            .filter { e in e.calendar.title != Self.taskCalendarTitle && !mirrorIDs.withLock { $0.contains(e.eventIdentifier ?? "") } }
            .sorted { $0.startDate < $1.startDate }
            .map { CalEvent(id: $0.eventIdentifier ?? UUID().uuidString, title: $0.title ?? "",
                            start: $0.startDate, end: $0.endDate, isAllDay: $0.isAllDay,
                            calendarName: $0.calendar.title, notes: $0.notes ?? "") }
        return EventDeduper.dedupe(events)
    }
}
