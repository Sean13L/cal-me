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
