import Testing
import Foundation
@testable import CalMeCore

@MainActor
struct PlanningTests {
    @Test func trashHidesAndRestoreBringsBack() throws {
        let store = try emptyStore()
        let item = addItem(store, "essay", due: "2026-11-30")
        let sub = Item(title: "outline"); store.insert(sub); sub.parent = item
        store.trash([item], now: d("2026-11-30 10:00"))
        #expect(store.dayList(d("2026-11-30")).isEmpty)
        #expect(store.trashed() == [item]) // the subtask rides along, not listed on its own
        store.restore(item)
        #expect(store.dayList(d("2026-11-30")) == [item])
        #expect(item.liveChildren == [sub])
    }

    @Test func purgeOnlyOldTrash() throws {
        let store = try emptyStore()
        let old = addItem(store, "old", due: nil), recent = addItem(store, "recent", due: nil)
        store.trash([old], now: d("2026-10-01"))
        store.trash([recent], now: d("2026-11-25"))
        store.purgeTrash(olderThan: 30, now: d("2026-11-30"))
        #expect(store.everyItem().map(\.title) == ["recent"])
    }

    @Test func waitingHidesUntilItsDay() throws {
        let store = try emptyStore()
        let item = addItem(store, "reply to TA", due: "2026-11-30")
        store.wait([item], until: d("2026-12-03"))
        #expect(store.allItems(now: d("2026-12-02 23:00")).isEmpty)
        #expect(store.waiting(now: d("2026-12-02")) == [item])
        #expect(store.allItems(now: d("2026-12-03 00:00")) == [item])
        #expect(item.due == d("2026-12-03"))
    }

    @Test func somedayClearsTheDate() throws {
        let store = try emptyStore()
        let item = addItem(store, "learn Rust", due: "2026-11-30")
        item.blockStart = d("2026-11-30 14:00")
        store.moveToSomeday([item])
        #expect(item.due == nil && item.scope == .someday && item.blockStart == nil)
    }

    @Test func movingASomedayItemToADayShowsItThere() throws {
        let store = try emptyStore()
        let item = addItem(store, "learn Rust", due: "2026-11-30")
        store.moveToSomeday([item])
        store.moveToDay([item], day: d("2026-12-01"))
        #expect(item.scope == .day && store.dayList(d("2026-12-01")).contains(item))
    }

    @Test func autoBlockUsesTheEstimate() throws {
        let store = try emptyStore()
        let item = addItem(store, "problem set", due: "2026-11-30")
        item.blockMinutes = 90
        let class1 = CalEvent(id: "1", title: "MATH137", start: d("2026-11-30 08:00"), end: d("2026-11-30 10:00"),
                              isAllDay: false, calendarName: "UW")
        let start = store.autoBlock(item, day: d("2026-11-30"), events: [class1], after: d("2026-11-30 07:00"))
        #expect(start == d("2026-11-30 10:00"))
        #expect(item.blockMinutes == 90)
    }

    @Test func monthStatsCountsTicksInTheMonth() throws {
        let store = try emptyStore()
        let a = addItem(store, "a", due: "2026-11-10"), b = addItem(store, "b", due: "2026-11-12")
        a.setDone(true, at: d("2026-11-10 12:00"))
        b.setDone(true, at: d("2026-12-01 12:00")) // ticked next month
        let s = store.monthStats(d("2026-11-15"), now: d("2026-11-30 23:00"))
        #expect(s.completed == 1)
        b.setDone(false)
        #expect(b.completedAt == nil)
    }

    @Test func typedDateAlone() {
        let r = QuickAddParser.parse("fri 3pm", now: d("2026-11-30 12:00"), knownLanes: [])
        #expect(r.due == d("2026-12-04 15:00") && r.dueHasTime)
        #expect(QuickAddParser.parse("tomorrow", now: d("2026-11-30 12:00"), knownLanes: []).due == d("2026-12-01"))
    }
}
