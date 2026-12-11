import Testing
import Foundation
@testable import CalMeCore

private func ev(_ title: String, _ s: String, _ e: String, allDay: Bool = false) -> CalEvent {
    CalEvent(id: title + s, title: title, start: d(s), end: d(e), isAllDay: allDay, calendarName: "Calendar")
}

@MainActor
struct BoardLayoutTests {
    @Test func duplicateAddsABlockToTheSameTask() throws {
        let store = try emptyStore()
        let item = addItem(store, "MATH135 10.4", due: "2026-12-02")
        store.schedule(id: item.id, start: d("2026-12-02 11:30"), minutes: 90)
        store.addBlock(to: item, start: d("2026-12-03 14:00"), minutes: 60)
        #expect(store.allItems().count == 1)
        #expect(item.allBlocks.map(\.start) == [d("2026-12-02 11:30"), d("2026-12-03 14:00")])
        // Each day draws its own block, both pointing at the one task.
        let thu = BoardLayout.blocks(day: d("2026-12-03"), events: [], items: [item])
        #expect(thu.map(\.blockIndex) == [1] && thu.first?.itemID == item.id)
        // Moving the extra leaves the task's day; removing the first moves the extra up.
        store.schedule(id: item.id, start: d("2026-12-03 15:00"), minutes: 30, block: 1)
        #expect(item.extraBlocks.first?.minutes == 30 && item.due == d("2026-12-02"))
        store.unschedule(id: item.id)
        #expect(item.blockStart == d("2026-12-03 15:00") && item.blockMinutes == 30 && item.extraBlocks.isEmpty)
        #expect(store.firstFreeStart(day: d("2026-12-03"), events: [], minutes: 60, after: d("2026-12-03 15:00")) == d("2026-12-03 15:30"))
    }

    /// A block past midnight shows on both days, keeping its real times (the grid clips each piece to its day).
    @Test func blockPastMidnightShowsOnBothDays() throws {
        let store = try emptyStore()
        let item = addItem(store, "CS135 Final Study", due: "2026-12-05")
        store.schedule(id: item.id, start: d("2026-12-05 21:30"), minutes: 210)
        let late = ev("Club", "2026-12-05 23:00", "2026-12-06 00:30")
        for day in ["2026-12-05", "2026-12-06"] {
            let blocks = BoardLayout.blocks(day: d(day), events: [late], items: [item])
            #expect(blocks.map(\.title) == ["CS135 Final Study", "Club"], "on \(day)")
            #expect(blocks.first?.end == d("2026-12-06 01:00"))
        }
        #expect(BoardLayout.blocks(day: d("2026-12-07"), events: [late], items: [item]).isEmpty)
    }

    @Test func gradedReplacesSameCourseTutorial() throws {
        let store = try seededStore()
        let day = d("2026-11-30")
        let events = [ev("MATH137 - LEC 005", "2026-11-30 10:30", "2026-11-30 11:20"),
                      ev("MATH137 - TUT 105", "2026-11-30 17:30", "2026-11-30 18:50")]
        let blocks = BoardLayout.blocks(day: day, events: events, items: store.items(dueIn: DateInterval(start: day, duration: 86_400)))
        #expect(blocks.map(\.kind) == [.classSession, .graded])
        #expect(blocks.last?.title == "MATH137 Quiz 9")
        #expect(blocks.last?.end == d("2026-11-30 18:50")) // takes the slot it replaced
    }

    @Test func calendarQuizDuplicateDropped() throws {
        let store = try seededStore()
        let day = d("2026-11-30")
        let blocks = BoardLayout.blocks(day: day, events: [ev("MATH 137: Quiz 9", "2026-11-30 17:30", "2026-11-30 18:20")],
                                        items: store.items(dueIn: DateInterval(start: day, duration: 86_400)))
        #expect(blocks.map(\.kind) == [.graded])
        #expect(blocks[0].end == d("2026-11-30 18:20")) // as long as the calendar copy, not a fixed hour
    }

    /// A length the user set wins, and moving or resizing on the grid sets both the due time and the length.
    @Test func gradedTakesTheUsersLength() throws {
        let store = try seededStore()
        let day = d("2026-11-30")
        let items = { store.items(dueIn: DateInterval(start: day, duration: 86_400)) }
        let quiz = try #require(items().first { $0.title == "Quiz 9" })
        quiz.durationMinutes = 90
        var g = BoardLayout.blocks(day: day, events: [ev("MATH 137: Quiz 9", "2026-11-30 17:30", "2026-11-30 18:20")], items: items())
        #expect(g.first { $0.kind == .graded }?.end == d("2026-11-30 19:00"))
        store.retimeGraded(id: quiz.id, start: d("2026-11-30 17:00"), end: d("2026-11-30 19:00"))
        g = BoardLayout.blocks(day: day, events: [], items: items())
        #expect(quiz.due == d("2026-11-30 17:00") && quiz.durationMinutes == 120)
        #expect(g.first { $0.kind == .graded }?.end == d("2026-11-30 19:00"))
    }

    @Test func subtaskBlockNamesItsParent() throws {
        let store = try emptyStore()
        let parent = addItem(store, "CS135 A09", due: "2026-12-02")
        let child = addItem(store, "Q1", due: "2026-12-02")
        child.parent = parent
        store.schedule(id: child.id, start: d("2026-12-02 15:00"))
        store.schedule(id: parent.id, start: d("2026-12-02 17:00"))
        let titles = BoardLayout.blocks(day: d("2026-12-02"), events: [], items: [child, parent]).map(\.title)
        #expect(titles == ["CS135 A09 · Q1", "CS135 A09"])
    }

    @Test func blocksCarryNotes() throws {
        let store = try emptyStore()
        let task = addItem(store, "Read ch. 3", due: "2026-12-02")
        task.notes = "pages 40-60"
        store.schedule(id: task.id, start: d("2026-12-02 15:00"))
        var event = ev("Club", "2026-12-02 10:00", "2026-12-02 11:00")
        event.notes = "Room 2034"
        let notes = BoardLayout.blocks(day: d("2026-12-02"), events: [event], items: [task]).map(\.notes)
        #expect(notes == ["Room 2034", "pages 40-60"])
    }

    @Test func studyBlockIsCalendarBlock() {
        let blocks = BoardLayout.blocks(day: d("2026-11-29"), events: [ev("MATH137 3.1, 3.2", "2026-11-29 13:45", "2026-11-29 15:00")], items: [])
        #expect(blocks.first?.kind == .calendarBlock)
        #expect(blocks.first?.laneCode == "MATH 137")
    }

    @Test func allDayExcluded() {
        let blocks = BoardLayout.blocks(day: d("2026-11-28"), events: [ev("CS135 A09 Q1,2", "2026-11-28", "2026-11-29", allDay: true)], items: [])
        #expect(blocks.isEmpty)
    }

    @Test func overlapsSplitColumns() throws {
        let store = try emptyStore()
        let a = addItem(store, "A", due: "2026-11-29"); a.blockStart = d("2026-11-29 10:00"); a.blockMinutes = 120
        let b = addItem(store, "B", due: "2026-11-29"); b.blockStart = d("2026-11-29 11:00"); b.blockMinutes = 60
        let c = addItem(store, "C", due: "2026-11-29"); c.blockStart = d("2026-11-29 14:00"); c.blockMinutes = 60
        let blocks = BoardLayout.blocks(day: d("2026-11-29"), events: [], items: [a, b, c])
        #expect(blocks.map(\.columns) == [2, 2, 1])
        #expect(blocks.map(\.column) == [0, 1, 0])
    }

    @Test func scheduleSnapsAndDefaults() throws {
        let store = try emptyStore()
        let item = addItem(store, "MATH137 4.7", due: "2026-11-29")
        store.schedule(id: item.id, start: d("2026-11-30 13:07"))
        #expect(item.blockStart == d("2026-11-30 13:00"))
        #expect(item.blockMinutes == 60)
        #expect(item.due == d("2026-11-30")) // the task moves to the day it was blocked on
        store.schedule(id: item.id, start: d("2026-11-30 09:00"), minutes: 100)
        #expect(item.blockMinutes == 105) // snapped to 15
        store.resize(id: item.id, minutes: 5)
        #expect(item.blockMinutes == 15)
    }
}

@MainActor
struct AllDayRowTests {
    @Test func allDayRowHasAllDayEventsAndUntimedGraded() throws {
        let store = try emptyStore()
        let cs3 = addItem(store, "Case Study 3", due: "2026-12-08")
        cs3.kind = .assignment
        let quiz = addItem(store, "Quiz 10", due: "2026-12-08 17:30", time: true)
        quiz.kind = .quiz
        let holiday = CalEvent(id: "h", title: "Holiday", start: d("2026-12-08"), end: d("2026-12-09"), isAllDay: true, calendarName: "Holidays")
        let row = BoardLayout.allDay(day: d("2026-12-08"), events: [holiday], items: [cs3, quiz])
        #expect(row.map(\.title) == ["Holiday", "Case Study 3"])
        #expect(row.map(\.kind) == [.calendarBlock, .graded])
    }
}
