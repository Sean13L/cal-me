import Foundation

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
    var isNew: Bool { id == nil }
}

/// What the add form is adding, and where.
enum AddKind: Identifiable {
    case todo(day: Date)
    case weekly(weekOf: Date)
    case assessment(laneCode: String?)
    case section(laneCode: String, week: Int)
    var id: String {
        switch self {
        case .todo(let d): "todo\(d.timeIntervalSince1970)"
        case .weekly(let d): "weekly\(d.timeIntervalSince1970)"
        case .assessment(let c): "assessment\(c ?? "")"
        case .section(let c, let w): "section\(c)\(w)"
        }
    }
}
