import Testing
import Foundation
@testable import CalMeCore

@MainActor
struct GoalTests {
    /// A goal with one done and one trashed task, and a sub-goal with one open task.
    private func seed(_ store: PlannerStore) throws -> Goal {
        let root = Goal(title: "Co-op"), sub = Goal(title: "Applications")
        store.insert(root); store.insert(sub)
        sub.parent = root
        let done = addItem(store, "Resume", due: nil, status: .done)
        let trashed = addItem(store, "Old", due: nil)
        let open = addItem(store, "Reference", due: nil)
        done.goal = root; trashed.goal = root; open.goal = sub
        store.trash([trashed])
        try store.save()
        return root
    }

    @Test func progressCountsSubGoalsAndSkipsTrash() throws {
        let store = try emptyStore()
        let root = try seed(store)
        #expect(root.progress == (done: 1, total: 2))
        #expect(root.liveTasks.map(\.title) == ["Resume"])
        #expect(store.rootGoals().map(\.title) == ["Co-op"])
        #expect(root.subgoals.first?.path == "Co-op › Applications")
        #expect(Goal(title: "Empty").progress == (done: 0, total: 0))
    }

    @Test func crossingOffLeavesTasksAndIsExported() throws {
        let store = try emptyStore()
        let root = try seed(store)
        root.completedAt = d("2026-12-26 09:00")
        #expect(root.isDone && root.progress == (done: 1, total: 2))
        let json = try JSONSerialization.jsonObject(with: Exporter.json(store: store)) as! [String: Any]
        #expect((json["goals"] as! [[String: Any]]).filter { $0["completedAt"] != nil }.count == 1)
    }

    @Test func deletingGoalKeepsTasks() throws {
        let store = try emptyStore()
        store.delete(try seed(store))
        try store.save()
        #expect(store.allGoals().isEmpty)
        #expect(store.everyItem().count == 3)
        store.purgeTrash(now: Date().addingTimeInterval(40 * 86400))
        try store.save()
        #expect(store.everyGoal().isEmpty)
        #expect(store.everyItem().allSatisfy { $0.goal == nil })
    }

    @Test func undoRestoresDeletedGoal() throws {
        let store = try emptyStore()
        let undo = UndoManager()
        undo.groupsByEvent = false
        store.context.undoManager = undo
        let root = try seed(store)
        let sub = try #require(root.subgoals.first)
        store.delete(root); try store.save()
        #expect(root.deletedAt != nil && sub.deletedAt != nil)
        undo.undo(); try store.save()
        // Held objects, as in UndoTests: a fresh fetch doesn't show undone values under `swift test`.
        #expect(root.deletedAt == nil && sub.deletedAt == nil)
    }

    @Test func exportAndDeleteAllIncludeGoals() throws {
        let store = try emptyStore()
        _ = try seed(store)
        let json = try JSONSerialization.jsonObject(with: Exporter.json(store: store)) as! [String: Any]
        let goals = json["goals"] as! [[String: Any]]
        #expect(Set(goals.compactMap { $0["title"] as? String }) == ["Co-op", "Applications"])
        #expect(goals.filter { $0["parent"] != nil }.count == 1)
        #expect((json["items"] as! [[String: Any]]).filter { $0["goal"] != nil }.count == 3)
        try Exporter.deleteAll(store: store)
        #expect(store.allGoals().isEmpty)
    }
}
