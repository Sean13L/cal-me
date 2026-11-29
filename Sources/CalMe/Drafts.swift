import Foundation

/// An Apple Calendar event being added (id nil) or edited.
struct EventDraft: Identifiable {
    var id: String?
    var title = ""
    var start: Date
    var end: Date
    var allDay = false
    var calendarTitle = ""
    var formID = UUID()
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
