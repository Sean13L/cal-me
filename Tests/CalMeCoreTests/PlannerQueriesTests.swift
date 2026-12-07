import Testing
import Foundation
import SwiftData
@testable import CalMeCore

@MainActor
func emptyStore() throws -> PlannerStore {
    let container = try makeContainer(inMemory: true)
    retainedContainers.append(container)
    return PlannerStore(context: ModelContext(container))
}

@MainActor
@discardableResult
func addItem(_ store: PlannerStore, _ title: String, due: String?, time: Bool = false,
             scope: Scope = .day, status: Status = .todo) -> Item {
    let item = Item(title: title, due: due.map(d), dueHasTime: time, scope: scope, status: status)
    store.insert(item)
    return item
}

@MainActor
struct PlannerQueriesTests {
    @Test func comingUpOrder() throws {
        let store = try seededStore()
        // Q10 (Mon Dec 7) lands before DATSC Case Study 3 (Tue Dec 8).
        #expect(store.comingUp(from: d("2026-11-29 12:00")).map(\.code) == ["Q9", "A09", "W10", "Q10"])
    }

    @Test func rolloverFindsYesterday() throws {
        let store = try emptyStore()
        addItem(store, "MATH137 4.7", due: "2026-11-28")
        addItem(store, "CS135 A09 Q1, Q2", due: "2026-11-28")
        #expect(store.rolloverCandidates(today: d("2026-11-29 09:00")).count == 2)
    }

    @Test func rolloverIgnoresWeekScopeAndDone() throws {
        let store = try emptyStore()
        addItem(store, "week thing", due: "2026-11-28", scope: .week)
        addItem(store, "done thing", due: "2026-11-28", status: .done)
        addItem(store, "too old", due: "2026-11-10")
        #expect(store.rolloverCandidates(today: d("2026-11-29 09:00")).isEmpty)
    }

    @Test func moveKeepsTime() throws {
        let store = try emptyStore()
        let item = addItem(store, "A09", due: "2026-11-28 21:00", time: true)
        store.moveToDay([item], day: d("2026-11-29"))
        #expect(item.due == d("2026-11-29 21:00"))
    }

    @Test func moveToDayTakesBlockAlong() throws {
        let store = try emptyStore()
        let item = addItem(store, "essay", due: "2026-11-30 21:00", time: true)
        item.blockStart = d("2026-11-30 14:00")
        let undated = addItem(store, "someday", due: nil)
        store.moveToDay([item, undated], day: d("2026-12-06"))
        #expect(item.due == d("2026-12-06 21:00"))
        #expect(item.blockStart == d("2026-12-06 14:00"))
        #expect(undated.due == d("2026-12-06"))
    }

    @Test func progressCounts() throws {
        let store = try emptyStore()
        for i in 0..<7 { addItem(store, "t\(i)", due: "2026-11-29", status: i < 3 ? .done : .todo) }
        addItem(store, "other day", due: "2026-11-30")
        let p = store.progress(day: d("2026-11-29"))
        #expect(p.done == 3 && p.total == 7)
    }

    /// The side panel's week: seven days from the day landed on, tasks and subtasks alike, each subtask under its task.
    @Test func weekAheadFromLandedDay() throws {
        let store = try emptyStore()
        let study = addItem(store, "MATH137 Final Study", due: nil, scope: .someday)
        let sub = addItem(store, "2.7-2.9", due: nil, scope: .someday)
        sub.parent = study
        store.schedule(id: sub.id, start: d("2026-12-11 10:30"), minutes: 150)
        let later = addItem(store, "3.1-3.4", due: "2026-12-09") // dated earlier, but second in the task's own order
        later.parent = study; later.sortIndex = sub.sortIndex + 1
        addItem(store, "ECON101 Chapter 14", due: "2026-12-09")
        addItem(store, "Filed last Sunday", due: "2026-12-06", scope: .week) // its week reaches into the window
        addItem(store, "A day too late", due: "2026-12-16")
        addItem(store, "Later week", due: "2026-12-20", scope: .week)
        let quiz = addItem(store, "MATH137 Quiz 10", due: "2026-12-10"); quiz.kind = .quiz // in Coming up instead

        let groups = store.weekAhead(from: d("2026-12-09 15:00"))
        // All three start the window (3.1-3.4 brings its task there); ties keep the list's own order.
        #expect(groups.map(\.task.title) == ["MATH137 Final Study", "ECON101 Chapter 14", "Filed last Sunday"])
        #expect(groups.first?.subtasks.map(\.title) == ["2.7-2.9", "3.1-3.4"])
    }

    /// Codex review: a block carried past midnight counts; sub-subtasks join the top task once; a waiting task hides its subtasks.
    @Test func weekAheadEdgeCases() throws {
        let store = try emptyStore()
        let late = addItem(store, "Late study", due: "2026-12-08")
        store.schedule(id: late.id, start: d("2026-12-08 23:00"), minutes: 120) // into Wednesday 1 am
        let project = addItem(store, "Project", due: "2026-12-10")
        let chapter = addItem(store, "Chapter", due: "2026-12-10"); chapter.parent = project
        let exercise = addItem(store, "Exercise", due: "2026-12-11"); exercise.parent = chapter
        let waiting = addItem(store, "On hold", due: nil, scope: .someday); waiting.waitUntil = .distantFuture
        let child = addItem(store, "Child of on hold", due: "2026-12-10"); child.parent = waiting

        let groups = store.weekAhead(from: d("2026-12-09"))
        #expect(groups.map(\.task.title) == ["Late study", "Project"])
        #expect(groups.last?.subtasks.map(\.title) == ["Chapter", "Exercise"])
    }

    @Test func weekListExcludesSections() throws {
        let store = try seededStore()
        addItem(store, "MATH135 10.1 to 10.4 problems", due: "2026-12-01", scope: .week)
        #expect(store.weekList(weekOf: d("2026-11-29")).map(\.title) == ["MATH135 10.1 to 10.4 problems"])
    }

    @Test func freeTimeMonday() {
        let busy = [("10:30", "11:20"), ("14:30", "15:20"), ("17:30", "18:50")].map {
            DateInterval(start: d("2026-11-30 \($0.0)"), end: d("2026-11-30 \($0.1)"))
        }
        let slots = FreeTime.slots(day: d("2026-11-30"), busy: busy, minutes: 60)
        #expect(slots.first == DateInterval(start: d("2026-11-30 08:00"), end: d("2026-11-30 10:30")))
        #expect(slots.allSatisfy { s in busy.allSatisfy { !s.intersects($0) || s.end == $0.start || s.start == $0.end } })
        #expect(slots.allSatisfy { $0.duration >= 3600 })
    }
}

@MainActor
struct GradedSeparationTests {
    @Test func rolloverIgnoresGraded() throws {
        let store = try seededStore()
        // Quiz W9 (Wed Nov 25) and A08 (Tue Nov 24) are past graded items, not leftovers.
        #expect(store.rolloverCandidates(today: d("2026-11-29 09:00")).isEmpty)
    }

    @Test func reorderMovesBothWaysAndKeepsSortValues() throws {
        let store = try emptyStore()
        let day = "2026-11-30"
        for t in ["A", "B", "C"] { addItem(store, t, due: day) }
        let before = Set(store.dayList(d(day)).map(\.sortIndex))
        var list = store.dayList(d(day))
        store.reorder(list[0], toGap: 3, in: list) // A below C
        #expect(store.dayList(d(day)).map(\.title) == ["B", "C", "A"])
        list = store.dayList(d(day))
        store.reorder(list[2], toGap: 1, in: list) // A between B and C
        #expect(store.dayList(d(day)).map(\.title) == ["B", "A", "C"])
        list = store.dayList(d(day))
        store.reorder(list[1], toGap: 0, in: list) // A above B
        #expect(store.dayList(d(day)).map(\.title) == ["A", "B", "C"])
        list = store.dayList(d(day))
        store.reorder(list[1], toGap: 2, in: list) // B just below itself: no change
        #expect(store.dayList(d(day)).map(\.title) == ["A", "B", "C"])
        #expect(Set(store.dayList(d(day)).map(\.sortIndex)) == before)
    }

    @Test func dropFromThisWeekIntoTodayAtAGap() throws {
        let store = try emptyStore()
        let day = "2026-12-02"
        for t in ["A", "B"] { addItem(store, t, due: day) }
        let weekly = addItem(store, "W", due: "2026-11-29", scope: .week)
        let today = store.dayList(d(day)) // the list as it was when the row was dropped on it
        store.moveToDay([weekly], day: d(day)) // what the drop's adopt does
        store.reorder(weekly, toGap: 1, in: today)
        #expect(store.dayList(d(day)).map(\.title) == ["A", "W", "B"])
        #expect(store.weekList(weekOf: d(day)).isEmpty)
        store.moveToWeek(weekly, weekOf: d(day)) // and back
        #expect(store.weekList(weekOf: d(day)).map(\.title) == ["W"])
        #expect(store.dayList(d(day)).map(\.title) == ["A", "B"])
    }

    @Test func dayListExcludesGraded() throws {
        let store = try seededStore()
        addItem(store, "MATH135 10.3", due: "2026-11-30")
        #expect(store.dayList(d("2026-11-30")).map(\.title) == ["MATH135 10.3"])
    }

    @Test func shortTitleUsesAssignmentCode() throws {
        let store = try seededStore()
        let a09 = try #require(store.allItems().first { $0.lane?.code == "CS 135" && $0.code == "A09" })
        #expect(a09.shortTitle == "A09")
        let q9 = try #require(store.allItems().first { $0.lane?.code == "MATH 137" && $0.code == "Q9" })
        #expect(q9.shortTitle == "Quiz 9")
    }
}

@MainActor
struct FreeStartTests {
    @Test func firstFreeStartSkipsClassesAndNow() throws {
        let store = try emptyStore()
        let classes = [CalEvent(id: "1", title: "MATH137 - LEC 005", start: d("2026-11-30 10:30"), end: d("2026-11-30 11:20"), isAllDay: false, calendarName: "Calendar")]
        // At 9:40 the next whole free hour starts 11:30 (9:45–10:30 is too short).
        #expect(store.firstFreeStart(day: d("2026-11-30"), events: classes, minutes: 60, after: d("2026-11-30 09:40")) == d("2026-11-30 11:30"))
    }

    @Test func firstFreeStartRespectsBlocks() throws {
        let store = try emptyStore()
        let a = addItem(store, "A", due: "2026-11-30"); a.blockStart = d("2026-11-30 08:00"); a.blockMinutes = 120
        #expect(store.firstFreeStart(day: d("2026-11-30"), events: [], minutes: 60, after: d("2026-11-30 07:00")) == d("2026-11-30 10:00"))
    }

    @Test func noRoomReturnsNil() throws {
        let store = try emptyStore()
        #expect(store.firstFreeStart(day: d("2026-11-30"), events: [], minutes: 60, after: d("2026-11-30 20:30")) == nil)
    }
}

@MainActor
struct SubtaskOrderTests {
    @Test func subtasksKeepAddOrderAndReorder() throws {
        let store = try emptyStore()
        let parent = addItem(store, "A09", due: "2026-12-04")
        for (k, t) in ["Q1", "Q2", "Q3"].enumerated() {
            let c = addItem(store, t, due: "2026-12-04")
            c.sortIndex = Double(k) // added one after another
            c.parent = parent
        }
        #expect(parent.liveChildren.map(\.title) == ["Q1", "Q2", "Q3"])
        store.reorder(parent.liveChildren[2], toGap: 0, in: parent.liveChildren)
        #expect(parent.liveChildren.map(\.title) == ["Q3", "Q1", "Q2"])
    }
}
