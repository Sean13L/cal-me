import Testing
import Foundation
@testable import CalMeCore

@MainActor
struct WodayTests {
    @Test func habitDueOnItsWeekdaysOnly() throws {
        let store = try emptyStore()
        let h = store.addHabit(title: "Review lecture notes", weekdays: [2, 3, 4, 5, 6]) // Mon–Fri
        #expect(store.habits(on: d("2026-11-30")).contains(h))   // Monday
        #expect(!store.habits(on: d("2026-11-29")).contains(h))  // Sunday
    }

    @Test func habitsKeepTheOrderTheyAreDraggedInto() throws {
        let store = try emptyStore()
        let (c, a, b) = (store.addHabit(title: "C", weekdays: [1]), store.addHabit(title: "A", weekdays: [1]), store.addHabit(title: "B", weekdays: [1]))
        #expect(store.allHabits() == [c, a, b])          // added order, not by name
        store.moveHabit(b, to: c)                         // later onto earlier: takes its spot
        #expect(store.allHabits() == [b, c, a])
        store.moveHabit(b, to: a)                         // earlier onto later: takes its spot
        #expect(store.allHabits() == [c, a, b])
        let d = store.addHabit(title: "D", weekdays: [1])
        #expect(store.allHabits().last == d)
    }

    @Test func habitStreakCountsConsecutiveDueDays() throws {
        let store = try emptyStore()
        let h = store.addHabit(title: "Gym", weekdays: [1, 2, 3, 4, 5, 6, 7])
        for day in ["2026-11-27", "2026-11-28", "2026-11-29"] { store.toggle(h, on: d(day)) }
        #expect(store.streak(h, upTo: d("2026-11-29")) == 3)
        store.toggle(h, on: d("2026-11-28")) // untick the middle day
        #expect(store.streak(h, upTo: d("2026-11-29")) == 1)
        #expect(store.isDone(h, on: d("2026-11-29")))
    }

    @Test func streakSkipsDaysTheHabitIsNotDue() throws {
        let store = try emptyStore()
        let h = store.addHabit(title: "Lecture review", weekdays: [2, 4]) // Mon, Wed
        store.toggle(h, on: d("2026-11-23")); store.toggle(h, on: d("2026-11-25")); store.toggle(h, on: d("2026-11-30"))
        #expect(store.streak(h, upTo: d("2026-11-30")) == 3)
    }

    @Test func upcomingGroupsByDay() throws {
        let store = try seededStore()
        addItem(store, "MATH135 10.3", due: "2026-11-30")
        let days = store.upcoming(from: d("2026-11-29 11:00"), days: 3)
        #expect(days.map(\.day) == [d("2026-11-29"), d("2026-11-30"), d("2026-12-01")])
        #expect(days[1].items.map(\.title).contains("MATH135 10.3"))
        #expect(days[1].items.map(\.code).contains("Q9"))
    }

    @Test func tasksFilterByLaneAndStatus() throws {
        let store = try seededStore()
        let t = addItem(store, "MATH137 4.7", due: "2026-11-29")
        t.lane = store.lane(code: "MATH 137")
        let done = addItem(store, "MATH137 4.6", due: "2026-11-28", status: .done)
        done.lane = store.lane(code: "MATH 137")
        let open = store.tasks(laneCode: "MATH 137", includeDone: false)
        #expect(open.map(\.title) == ["MATH137 4.7"])
        #expect(store.tasks(laneCode: "MATH 137", includeDone: true).count == 2)
        let withGraded = store.tasks(laneCode: "MATH 137", includeDone: true, includeGraded: true)
        #expect(withGraded.contains { $0.kind == .quiz })
        #expect(!withGraded.contains { $0.kind == .section })
    }

    @Test func dayNoteIsOnePerDay() throws {
        let store = try emptyStore()
        let a = store.dayNote(d("2026-11-29"))
        a.body = "Plan: finish A09"
        #expect(store.dayNote(d("2026-11-29 18:00")) === a)
        #expect(store.dayNote(d("2026-11-30")) !== a)
    }

    @Test func searchFindsItemsNotesAndCourses() throws {
        let store = try seededStore()
        let n = store.addNote(title: "L'Hôpital tricks", body: "0/0 and ∞/∞ forms")
        let hits = store.search("hôpital")
        #expect(hits.contains { if case .note(let x) = $0 { return x === n } else { return false } })
        #expect(hits.contains { if case .item(let i) = $0 { return i.title.contains("Hôpital") } else { return false } })
        #expect(store.search("math 137").contains { if case .lane(let l) = $0 { return l.code == "MATH 137" } else { return false } })
    }
}

@Suite struct GradePartTests {
    @Test func parsesWeightsAndRoundTrips() {
        let parts = GradePart.parse("Assignments 20%, Midterm 30, Final exam 50%, notes")
        #expect(parts == [GradePart(name: "Assignments", percent: 20), GradePart(name: "Midterm", percent: 30), GradePart(name: "Final exam", percent: 50)])
        #expect(GradePart.parse(GradePart.format(parts)) == parts)
        #expect(GradePart.parse("Quiz 150%").isEmpty)
    }
}
