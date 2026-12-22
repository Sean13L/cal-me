import Foundation
import SwiftData

/// A free-form note: about a course, a day (the Today page's day note), or anything.
@Model public final class Note {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var body: String
    public var lane: Lane?
    /// Set for a day note (start of that day).
    public var day: Date?
    public var updated: Date

    public init(title: String, body: String = "", lane: Lane? = nil, day: Date? = nil) {
        self.id = UUID(); self.title = title; self.body = body; self.lane = lane; self.day = day; self.updated = Date()
    }
}

/// A repeating check-off on chosen weekdays (1 = Sunday … 7 = Saturday), with a streak.
@Model public final class Habit {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var lane: Lane?
    public var weekdays: [Int]
    public var doneDays: [Date]
    public var archived: Bool
    /// The user's order (drag to rearrange). The default lets stores from before 0.4.2 open: they start at 0, by name.
    public var sortIndex: Double = 0

    public init(title: String, weekdays: [Int], lane: Lane? = nil) {
        self.id = UUID(); self.title = title; self.weekdays = weekdays; self.lane = lane; self.doneDays = []; self.archived = false
    }
}

public struct UpcomingDay: Identifiable {
    public let day: Date
    public let items: [Item]
    public var id: Date { day }
}

public enum SearchHit: Identifiable {
    case item(Item), note(Note), lane(Lane), habit(Habit)
    public var id: String {
        switch self {
        case .item(let i): "i\(i.id)"
        case .note(let n): "n\(n.id)"
        case .lane(let l): "l\(l.persistentModelID.hashValue)"
        case .habit(let h): "h\(h.id)"
        }
    }
}

extension PlannerStore {
    private var cal: Calendar { .current }

    // MARK: Habits

    public func allHabits() -> [Habit] {
        ((try? context.fetch(FetchDescriptor<Habit>())) ?? []).filter { !$0.archived }.sorted { ($0.sortIndex, $0.title) < ($1.sortIndex, $1.title) }
    }

    /// Puts `h` where `target` is now; the others close up around it.
    public func moveHabit(_ h: Habit, to target: Habit) {
        var order = allHabits()
        guard let from = order.firstIndex(of: h), let to = order.firstIndex(of: target), from != to else { return }
        order.insert(order.remove(at: from), at: to)
        for (i, habit) in order.enumerated() { habit.sortIndex = Double(i) }
    }

    @discardableResult
    public func addHabit(title: String, weekdays: [Int], lane: Lane? = nil) -> Habit {
        let h = Habit(title: title, weekdays: weekdays.sorted(), lane: lane)
        h.sortIndex = (allHabits().map(\.sortIndex).max() ?? -1) + 1 // new habits go last
        context.insert(h)
        return h
    }

    public func habits(on day: Date) -> [Habit] {
        let wd = cal.component(.weekday, from: day)
        return allHabits().filter { $0.weekdays.contains(wd) }
    }

    public func isDone(_ h: Habit, on day: Date) -> Bool {
        let d = cal.startOfDay(for: day)
        return h.doneDays.contains { cal.isDate($0, inSameDayAs: d) }
    }

    public func toggle(_ h: Habit, on day: Date) {
        let d = cal.startOfDay(for: day)
        if isDone(h, on: d) { h.doneDays.removeAll { cal.isDate($0, inSameDayAs: d) } } else { h.doneDays.append(d) }
    }

    /// Consecutive due days done, ending at `upTo`. Today not done yet doesn't break the streak.
    public func streak(_ h: Habit, upTo: Date) -> Int {
        var day = cal.startOfDay(for: upTo)
        var count = 0
        for step in 0..<400 {
            if h.weekdays.contains(cal.component(.weekday, from: day)) {
                if isDone(h, on: day) { count += 1 } else if step > 0 { break }
            }
            day = cal.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    // MARK: Upcoming, tasks, notes, search

    /// Each day from `from` for `days` days: graded work and tasks due that day.
    public func upcoming(from: Date, days: Int) -> [UpcomingDay] {
        (0..<days).map { offset in
            let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: from))!
            let items = items(dueIn: cal.dateInterval(of: .day, for: day)!)
                .filter { $0.kind != .section && $0.parent == nil && $0.scope == .day }
            return UpcomingDay(day: day, items: items)
        }
    }

    /// Every to-do (and, when asked, graded work), soonest first, optionally for one lane.
    public func tasks(laneCode: String?, includeDone: Bool, includeGraded: Bool = false) -> [Item] {
        allItems().filter { i in
            (i.kind == .task || (includeGraded && i.kind.isGraded)) && i.parent == nil && (includeDone || !i.isDone)
                && (laneCode == nil || i.lane?.code == laneCode)
        }
        .sorted { ($0.due ?? .distantFuture, $0.sortIndex) < ($1.due ?? .distantFuture, $1.sortIndex) }
    }

    public func allNotes() -> [Note] {
        ((try? context.fetch(FetchDescriptor<Note>())) ?? []).filter { $0.day == nil }.sorted { $0.updated > $1.updated }
    }

    @discardableResult
    public func addNote(title: String, body: String = "", lane: Lane? = nil) -> Note {
        let n = Note(title: title, body: body, lane: lane)
        context.insert(n)
        return n
    }

    /// The Today page's note for a day, created on first use.
    public func dayNote(_ day: Date) -> Note {
        let d = cal.startOfDay(for: day)
        if let n = ((try? context.fetch(FetchDescriptor<Note>())) ?? []).first(where: { $0.day.map { cal.isDate($0, inSameDayAs: d) } ?? false }) {
            return n
        }
        let n = Note(title: TimeCopy.format(d, "EEEE, MMM d"), day: d)
        context.insert(n)
        return n
    }

    /// Case- and accent-insensitive search over tasks, notes, courses and habits (⌘K).
    public func search(_ query: String, limit: Int = 30) -> [SearchHit] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        let match: (String) -> Bool = { $0.range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
        let laneQ = CourseCode.normalize(q)
        var hits: [SearchHit] = []
        hits += allLanes().filter { match($0.code) || match($0.name) || $0.code == laneQ }.map(SearchHit.lane)
        hits += allItems().filter { match($0.title) || match($0.code) && !$0.code.isEmpty }.prefix(limit).map(SearchHit.item)
        hits += ((try? context.fetch(FetchDescriptor<Note>())) ?? []).filter { match($0.title) || match($0.body) }.map(SearchHit.note)
        hits += allHabits().filter { match($0.title) }.map(SearchHit.habit)
        return Array(hits.prefix(limit))
    }
}
