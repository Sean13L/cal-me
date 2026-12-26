import Foundation
import SwiftData

public enum LaneKind: String, Codable, CaseIterable, Sendable { case course, club, personal, work }

public enum ItemKind: String, Codable, CaseIterable, Sendable {
    case task, assignment, quiz, test, midterm, `final`, section
    /// Graded work is the only thing drawn in red.
    public var isGraded: Bool { self != .task && self != .section }
}

public enum Scope: String, Codable, CaseIterable, Sendable { case day, week, month, someday }

/// One more stretch of calendar time for a task, past its first block (`Item.blockStart`).
public struct TimeBlock: Codable, Hashable, Sendable {
    public var start: Date
    public var minutes: Int
    /// The "[Task] …" event in Apple Calendar mirroring this block.
    public var eventId: String?
    public init(start: Date, minutes: Int, eventId: String? = nil) { self.start = start; self.minutes = minutes; self.eventId = eventId }
    public var end: Date { start.addingTimeInterval(TimeInterval(max(minutes, 15) * 60)) }
}

public enum Status: String, Codable, CaseIterable, Sendable { case todo, doing, done }

public struct GradePart: Codable, Hashable, Sendable {
    public var name: String
    public var percent: Int
    public init(name: String, percent: Int) { self.name = name; self.percent = percent }

    /// "Assignments 20%, Midterm 30, Final 50%" → three parts. Pieces without a number are skipped.
    public static func parse(_ text: String) -> [GradePart] {
        text.split(separator: ",").compactMap { piece in
            let words = piece.replacingOccurrences(of: "%", with: " ").split(separator: " ")
            guard let n = words.last.flatMap({ Int($0) }), (0...100).contains(n) else { return nil }
            let name = words.dropLast().joined(separator: " ")
            return name.isEmpty ? nil : GradePart(name: name, percent: n)
        }
    }

    public static func format(_ parts: [GradePart]) -> String {
        parts.map { "\($0.name) \($0.percent)%" }.joined(separator: ", ")
    }
}

@Model public final class Term {
    public var name: String
    public var start: Date
    public var readingWeek: Int
    public var examWeek: Int
    public var archived: Bool
    @Relationship(deleteRule: .cascade, inverse: \Lane.term) public var lanes: [Lane] = []

    public init(name: String, start: Date, readingWeek: Int, examWeek: Int, archived: Bool = false) {
        self.name = name; self.start = start; self.readingWeek = readingWeek; self.examWeek = examWeek; self.archived = archived
    }

    public var calendar: TermCalendar { TermCalendar(start: start, readingWeek: readingWeek, examWeek: examWeek) }
}

@Model public final class Lane {
    public var kind: LaneKind
    public var code: String
    public var name: String
    public var colorHex: String
    public var term: Term?
    public var meeting: String
    public var grades: [GradePart]
    public var rules: String
    public var links: [String]

    public init(kind: LaneKind, code: String, name: String, colorHex: String, term: Term? = nil,
                meeting: String = "", grades: [GradePart] = [], rules: String = "", links: [String] = []) {
        self.kind = kind; self.code = code; self.name = name; self.colorHex = colorHex; self.term = term
        self.meeting = meeting; self.grades = grades; self.rules = rules; self.links = links
    }
}

@Model public final class Item {
    @Attribute(.unique) public var id: UUID
    public var kind: ItemKind
    public var lane: Lane?
    public var title: String
    public var code: String
    public var weight: String
    public var coverage: String
    public var due: Date?
    public var dueHasTime: Bool
    public var scope: Scope
    public var blockStart: Date?
    public var blockMinutes: Int
    public var status: Status
    public var priority: Int
    public var parent: Item?
    /// The goal this task counts toward.
    public var goal: Goal? = nil
    @Relationship(deleteRule: .cascade, inverse: \Item.parent) public var children: [Item] = []
    public var notes: String
    public var sortIndex: Double
    public var source: String
    public var externalId: String?
    /// Term-map sections only: the week index and the lecture-group heading.
    public var week: Int?
    public var group: String
    /// "Waiting": hidden from every list until this moment (the start of a day); nil when it isn't waiting.
    public var waitUntil: Date? = nil
    /// In the Trash since this moment; nil when it isn't.
    public var deletedAt: Date? = nil
    /// When it was last ticked, for the monthly review.
    public var completedAt: Date? = nil
    /// The matching reminder in Apple Reminders' "CalMe" list, when Reminders sync is on.
    public var reminderId: String? = nil
    /// The "[Task] …" event in Apple Calendar mirroring this item's time block.
    public var blockEventId: String? = nil
    /// A task's other time blocks (Duplicate on the calendar adds one): the same task, worked on more than once.
    public var extraBlocks: [TimeBlock] = []
    /// Graded work only: how long it runs from `due` on the calendar, set by the user (inspector, or resizing it).
    /// nil means its calendar copy's length, its class slot's, or an hour.
    public var durationMinutes: Int? = nil

    /// Every block, the first (`blockStart`) at index 0, then `extraBlocks`; BoardBlock.blockIndex counts the same way.
    public var allBlocks: [TimeBlock] {
        (blockStart.map { [TimeBlock(start: $0, minutes: blockMinutes, eventId: blockEventId)] } ?? []) + extraBlocks
    }

    public init(kind: ItemKind = .task, lane: Lane? = nil, title: String, code: String = "", weight: String = "",
                coverage: String = "", due: Date? = nil, dueHasTime: Bool = false, scope: Scope = .day,
                status: Status = .todo, priority: Int = 0, notes: String = "", source: String = "local",
                externalId: String? = nil, week: Int? = nil, group: String = "") {
        self.id = UUID(); self.kind = kind; self.lane = lane; self.title = title; self.code = code
        self.weight = weight; self.coverage = coverage; self.due = due; self.dueHasTime = dueHasTime
        self.scope = scope; self.blockStart = nil; self.blockMinutes = 0; self.status = status
        self.priority = priority; self.parent = nil; self.notes = notes; self.sortIndex = Date().timeIntervalSince1970
        self.source = source; self.externalId = externalId; self.week = week; self.group = group
    }

    public var isDone: Bool { status == .done }

    /// Tick or untick, remembering when (the monthly review counts by it).
    public func setDone(_ on: Bool, at now: Date = Date()) {
        status = on ? .done : .todo
        completedAt = on ? now : nil
    }

    /// Subtasks that aren't in the Trash.
    /// Subtasks in the order they were added, or as dragged (sortIndex starts as the creation time).
    /// SwiftData keeps no order for a to-many relationship, so this sorts.
    public var liveChildren: [Item] { children.filter { $0.deletedAt == nil }.sorted { $0.sortIndex < $1.sortIndex } }

    /// "A09" for numbered assignments, otherwise the title ("Quiz 9").
    public var shortTitle: String { kind == .assignment && !code.isEmpty ? code : title }
}

@Model public final class Goal {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var target: Date?
    /// When it was crossed off; nil while it's open.
    public var completedAt: Date? = nil
    /// Deleted at this moment (kept so ⌘Z can bring it back; purged with the Trash); nil when it isn't.
    public var deletedAt: Date? = nil
    public var sortIndex: Double
    public var parent: Goal?
    @Relationship(deleteRule: .cascade, inverse: \Goal.parent) public var children: [Goal] = []
    @Relationship(inverse: \Item.goal) public var items: [Item] = []

    public init(title: String, target: Date? = nil) {
        self.id = UUID(); self.title = title; self.target = target; self.sortIndex = Date().timeIntervalSince1970
    }

    public var isDone: Bool { completedAt != nil }
    public var subgoals: [Goal] { children.filter { $0.deletedAt == nil }.sorted { $0.sortIndex < $1.sortIndex } }
    public var liveTasks: [Item] { items.filter { $0.deletedAt == nil }.sorted { $0.sortIndex < $1.sortIndex } }
    /// "Co-op › Applications", for pickers.
    public var path: String { parent.map { "\($0.path) › \(title)" } ?? title }

    /// Done and all tasks, sub-goals included.
    public var progress: (done: Int, total: Int) {
        let own = liveTasks
        return subgoals.reduce((done: own.filter(\.isDone).count, total: own.count)) { sum, child in
            let p = child.progress
            return (sum.done + p.done, sum.total + p.total)
        }
    }
}

public func makeContainer(inMemory: Bool) throws -> ModelContainer {
    let schema = Schema([Term.self, Lane.self, Item.self, Note.self, Habit.self, Goal.self])
    if inMemory {
        return try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }
    let dir = URL.applicationSupportDirectory.appending(path: "CalMe", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return try ModelContainer(for: schema, configurations: ModelConfiguration(url: dir.appending(path: "CalMe.store")))
}
