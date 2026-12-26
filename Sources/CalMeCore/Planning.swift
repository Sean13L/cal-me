import Foundation

/// Trash, Someday, Waiting, time estimates and the monthly review.
extension PlannerStore {
    private var cal: Calendar { .current }

    // MARK: Trash

    /// Moves items (and their subtasks) to the Trash; `restore` brings them back.
    public func trash(_ items: [Item], now: Date = Date()) {
        for item in items { item.deletedAt = now; item.liveChildren.forEach { $0.deletedAt = now } }
    }

    public func restore(_ item: Item) {
        let when = item.deletedAt
        item.deletedAt = nil
        // Subtasks trashed along with it come back with it.
        item.children.filter { $0.deletedAt == when }.forEach { $0.deletedAt = nil }
    }

    /// Top-level items in the Trash, most recently deleted first.
    public func trashed() -> [Item] {
        everyItem().filter { $0.deletedAt != nil && $0.parent?.deletedAt == nil }
            .sorted { $0.deletedAt! > $1.deletedAt! }
    }

    /// Deletes for good whatever has been in the Trash longer than `days`.
    public func purgeTrash(olderThan days: Int = 30, now: Date = Date()) {
        let cutoff = cal.date(byAdding: .day, value: -days, to: now)!
        everyItem().filter { ($0.deletedAt ?? .distantFuture) < cutoff }.forEach(context.delete)
        everyGoal().filter { ($0.deletedAt ?? .distantFuture) < cutoff }.forEach(context.delete)
    }

    // MARK: Someday and Waiting

    /// No date, no pressure: off every dated list until you give it a day.
    public func moveToSomeday(_ items: [Item]) {
        for item in items { item.due = nil; item.dueHasTime = false; item.scope = .someday; item.blockStart = nil; item.extraBlocks = []; item.waitUntil = nil }
    }

    /// Hidden everywhere until `day`, then it shows up on that day's list.
    public func wait(_ items: [Item], until day: Date) {
        moveToDay(items, day: day)
        for item in items { item.waitUntil = cal.startOfDay(for: day); if item.scope == .someday { item.scope = .day } }
    }

    public func waiting(now: Date = Date()) -> [Item] {
        everyItem().filter { $0.deletedAt == nil && ($0.waitUntil ?? .distantPast) > now && $0.parent == nil }
            .sorted { $0.waitUntil! < $1.waitUntil! }
    }

    // MARK: Estimates

    /// Blocks `item` for its estimate (an hour if it has none) in the first free stretch of `day`, after `after`.
    @discardableResult
    public func autoBlock(_ item: Item, day: Date, events: [CalEvent], after: Date) -> Date? {
        let minutes = item.blockMinutes > 0 ? item.blockMinutes : 60
        guard let start = firstFreeStart(day: day, events: events, minutes: minutes, after: after) else { return nil }
        item.blockStart = start
        item.blockMinutes = minutes
        return start
    }

    // MARK: Monthly review

    public struct MonthStats: Equatable, Sendable {
        public var created = 0, completed = 0, gradedDone = 0, blockedMinutes = 0, habitChecks = 0, habitSlots = 0
        public var habitRate: Double { habitSlots == 0 ? 0 : Double(habitChecks) / Double(habitSlots) }
    }

    /// What got done in the month containing `date`, counted up to `now` for the month in progress.
    public func monthStats(_ date: Date, now: Date = Date()) -> MonthStats {
        guard let month = cal.dateInterval(of: .month, for: date) else { return MonthStats() }
        let end = min(month.end, now)
        var s = MonthStats()
        let items = everyItem().filter { $0.deletedAt == nil && $0.kind != .section }
        // Items carry no creation date; sortIndex is set to the creation time.
        s.created = items.filter { month.contains(Date(timeIntervalSince1970: $0.sortIndex)) }.count
        let done = items.filter { i in i.isDone && (i.completedAt ?? i.due).map { month.contains($0) } == true }
        s.completed = done.count
        s.gradedDone = done.filter { $0.kind.isGraded }.count
        s.blockedMinutes = items.flatMap(\.allBlocks).filter { $0.start >= month.start && $0.start < end }.reduce(0) { $0 + $1.minutes }
        var day = month.start
        while day < end {
            let wd = cal.component(.weekday, from: day)
            for habit in allHabits() where habit.weekdays.contains(wd) {
                s.habitSlots += 1
                if isDone(habit, on: day) { s.habitChecks += 1 }
            }
            day = cal.date(byAdding: .day, value: 1, to: day)!
        }
        return s
    }
}
