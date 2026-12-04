import Foundation
import CalMeCore

/// An Apple Calendar event being added (id nil) or edited.
struct EventDraft: Identifiable, Equatable {
    enum Repeat: String, CaseIterable { case never = "Never", daily = "Every Day", weekly = "Every Week", monthly = "Every Month", yearly = "Every Year" }
    var id: String?
    var title = ""
    var start: Date
    var end: Date
    var allDay = false
    var calendarTitle = ""
    var location = ""
    var url = ""
    var notes = ""
    /// Minutes before the start; nil = no alert.
    var alertMinutes: Int?
    var repeats = Repeat.never
    var formID = UUID()
    /// A new block made as a task's time block instead of a calendar event.
    var isTask = false
    /// The existing to-do picked for this block; nil makes a new one from the title.
    var taskID: UUID?
    var isNew: Bool { id == nil }
}

/// What an inline + line adds, and where.
enum AddKind {
    case todo(day: Date?, lane: Lane? = nil)
    case weekly(weekOf: Date)
    case assessment(lane: Lane?)
    case section(lane: Lane, week: Int)
}
