import Foundation
import SwiftData

/// Export everything as JSON, or erase everything (Settings › Data).
public enum Exporter {
    @MainActor
    public static func json(store: PlannerStore) throws -> Data {
        let iso = ISO8601DateFormatter()
        let terms = store.terms().map { t -> [String: Any] in
            ["name": t.name, "start": iso.string(from: t.start), "readingWeek": t.readingWeek,
             "examWeek": t.examWeek, "archived": t.archived]
        }
        let lanes = store.allLanes().map { l -> [String: Any] in
            ["kind": l.kind.rawValue, "code": l.code, "name": l.name, "color": l.colorHex, "term": l.term?.name ?? "",
             "meeting": l.meeting, "rules": l.rules, "links": l.links,
             "grades": l.grades.map { ["name": $0.name, "percent": $0.percent] }]
        }
        let items = store.everyItem().map { i -> [String: Any] in
            var o: [String: Any] = [
                "id": i.id.uuidString, "kind": i.kind.rawValue, "title": i.title, "code": i.code,
                "lane": i.lane?.code ?? "", "weight": i.weight, "coverage": i.coverage,
                "dueHasTime": i.dueHasTime, "scope": i.scope.rawValue, "status": i.status.rawValue,
                "priority": i.priority, "notes": i.notes, "source": i.source, "blockMinutes": i.blockMinutes,
            ]
            if let due = i.due { o["due"] = iso.string(from: due) }
            if let b = i.blockStart { o["blockStart"] = iso.string(from: b) }
            if !i.extraBlocks.isEmpty {
                o["extraBlocks"] = i.extraBlocks.map { ["start": iso.string(from: $0.start), "minutes": $0.minutes] }
            }
            if let p = i.parent { o["parent"] = p.id.uuidString }
            if let g = i.goal, g.deletedAt == nil { o["goal"] = g.id.uuidString }
            if let w = i.week { o["week"] = w; o["group"] = i.group }
            return o
        }
        let goals = store.allGoals().map { g -> [String: Any] in
            var o: [String: Any] = ["id": g.id.uuidString, "title": g.title]
            if let t = g.target { o["target"] = iso.string(from: t) }
            if let c = g.completedAt { o["completedAt"] = iso.string(from: c) }
            if let p = g.parent { o["parent"] = p.id.uuidString }
            return o
        }
        let root: [String: Any] = ["app": "CalMe", "version": CalMeCore.version, "terms": terms, "lanes": lanes, "items": items, "goals": goals]
        return try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
    }

    /// Permanently removes every term, lane, item and goal.
    @MainActor
    public static func deleteAll(store: PlannerStore) throws {
        // One by one: SwiftData's batch delete refuses the Lane↔Term relationship.
        store.everyItem().forEach(store.context.delete)
        store.everyGoal().forEach(store.context.delete)
        store.allLanes().forEach(store.context.delete)
        store.terms().forEach(store.context.delete)
        try store.save()
    }
}

extension PlannerStore {
    /// Creates an item from quick add (or a converted calendar event). With `externalId` it is re-runnable.
    @discardableResult
    public func addTask(_ r: QuickAddResult, externalId: String? = nil, today: Date = Date()) -> Item {
        let apply: (Item) -> Void = { item in
            item.title = r.title
            item.lane = r.laneCode.flatMap(self.lane(code:))
            // No date given: it belongs to today's to-dos (there is no Inbox).
            item.due = r.due ?? Calendar.current.startOfDay(for: today)
            item.dueHasTime = r.dueHasTime
            item.scope = r.scope == .someday ? .day : r.scope
            item.priority = r.priority
            if let minutes = r.blockMinutes, r.dueHasTime, let due = r.due {
                item.blockStart = due
                item.blockMinutes = PlannerStore.snapMinutes(minutes)
            }
        }
        if let externalId {
            return upsert(externalId: externalId, source: "calendar", make: { Item(title: r.title) }, update: { item in
                if item.status == .todo && item.blockStart == nil { apply(item) }
            })
        }
        let item = Item(title: r.title)
        insert(item)
        apply(item)
        return item
    }
}

extension PlannerStore {
    /// Lanes beyond courses (spec): clubs, personal, work. They span terms, so they have no term.
    public func ensureDefaultLanes() {
        let existing = Set(allLanes().filter { $0.kind != .course }.map(\.kind))
        let defaults: [(LaneKind, String, String)] = [(.club, "Clubs", "#A66CF0"), (.personal, "Personal", "#3D8BFF"), (.work, "Work", "#F08A24")]
        for (kind, name, color) in defaults where !existing.contains(kind) {
            insert(Lane(kind: kind, code: name, name: name, colorHex: color))
        }
    }

    public func insert(_ lane: Lane) { context.insert(lane) }
}
