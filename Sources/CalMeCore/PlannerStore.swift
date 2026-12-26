import Foundation
import SwiftData

/// The app's one door to its data. Small data set (hundreds of items), so most queries
/// fetch and filter in Swift instead of relying on SwiftData predicates over enums.
@MainActor public final class PlannerStore {
    public let context: ModelContext

    public init(context: ModelContext) { self.context = context }

    // MARK: Terms and lanes

    public func terms() -> [Term] {
        (try? context.fetch(FetchDescriptor<Term>(sortBy: [SortDescriptor(\.start)]))) ?? []
    }

    /// The live term containing `now`; otherwise the most recent one that isn't archived.
    public func currentTerm(now: Date) -> Term? {
        let live = terms().filter { !$0.archived }
        return live.first { t in
            let cal = t.calendar
            let w = cal.weekIndex(of: now)
            return w >= 0 && w <= t.examWeek
        } ?? live.last
    }

    public func lanes(in term: Term) -> [Lane] { term.lanes.sorted { $0.code < $1.code } }

    public func allLanes() -> [Lane] { (try? context.fetch(FetchDescriptor<Lane>())) ?? [] }

    /// Courses of the current term first, then non-course lanes.
    public func lane(code: String) -> Lane? {
        let all = allLanes().filter { $0.code.caseInsensitiveCompare(code) == .orderedSame }
        return all.first { $0.term?.archived == false } ?? all.first
    }

    // MARK: Items

    /// Everything the lists show: not in the Trash, not waiting.
    public func allItems(now: Date = Date()) -> [Item] {
        everyItem().filter { $0.deletedAt == nil && ($0.waitUntil ?? .distantPast) <= now }
    }

    /// Every item, Trash and waiting included (export, the Trash, the Waiting list, sync).
    public func everyItem() -> [Item] { (try? context.fetch(FetchDescriptor<Item>())) ?? [] }

    public func item(id: UUID) -> Item? {
        var fd = FetchDescriptor<Item>(predicate: #Predicate { $0.id == id })
        fd.fetchLimit = 1
        return try? context.fetch(fd).first
    }

    public func items(dueIn interval: DateInterval) -> [Item] {
        allItems().filter { i in i.due.map { $0 >= interval.start && $0 < interval.end } ?? false }
            .sorted { ($0.due ?? .distantPast, $0.sortIndex) < ($1.due ?? .distantPast, $1.sortIndex) }
    }

    public func items(blockedIn interval: DateInterval) -> [Item] {
        // Any of its blocks in the interval; ordered by the first of those.
        let first = { (i: Item) in i.allBlocks.map(\.start).filter(interval.contains).min() }
        return allItems().compactMap { i in first(i).map { (i, $0) } }.sorted { $0.1 < $1.1 }.map(\.0)
    }

    public func sections(term: Term, week: Int) -> [Item] {
        let laneIDs = Set(term.lanes.map(\.persistentModelID))
        return allItems().filter { $0.kind == .section && $0.week == week && $0.lane.map { laneIDs.contains($0.persistentModelID) } == true }
            .sorted { ($0.lane?.code ?? "", $0.sortIndex) < ($1.lane?.code ?? "", $1.sortIndex) }
    }

    @discardableResult
    public func upsert(externalId: String, source: String, make: () -> Item, update: (Item) -> Void) -> Item {
        var fd = FetchDescriptor<Item>(predicate: #Predicate { $0.externalId == externalId })
        fd.fetchLimit = 1
        if let existing = try? context.fetch(fd).first {
            update(existing)
            return existing
        }
        let item = make()
        item.externalId = externalId
        item.source = source
        context.insert(item)
        update(item)
        return item
    }

    public func insert(_ item: Item) { context.insert(item) }

    public func save() throws { try context.save() }

    // MARK: Goals

    public func everyGoal() -> [Goal] { (try? context.fetch(FetchDescriptor<Goal>(sortBy: [SortDescriptor(\.sortIndex)]))) ?? [] }
    public func allGoals() -> [Goal] { everyGoal().filter { $0.deletedAt == nil } }
    public func rootGoals() -> [Goal] { allGoals().filter { $0.parent == nil } }
    public func insert(_ goal: Goal) { context.insert(goal) }
    /// Sub-goals go with it; its tasks stay.
    public func delete(_ goal: Goal, now: Date = Date()) {
        goal.deletedAt = now
        goal.subgoals.forEach { delete($0, now: now) }
    }
}

extension PlannerStore {
    /// Runs writes that aren't the user's (sync ids) outside ⌘Z, so undo never spends a press on them.
    public func withoutUndo(_ body: () -> Void) {
        try? context.save() // first record the user's own pending edits, which stay undoable
        context.undoManager?.disableUndoRegistration()
        body()
        try? context.save() // SwiftData records undo when it saves, so the save must happen while paused
        context.undoManager?.enableUndoRegistration()
    }
}
