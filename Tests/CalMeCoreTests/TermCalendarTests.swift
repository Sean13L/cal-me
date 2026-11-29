import Testing
import Foundation
@testable import CalMeCore

struct TermCalendarTests {
    let term = TermCalendar(start: d("2026-09-06"), readingWeek: 5, examWeek: 14)

    @Test func weekZeroIsSep6() {
        #expect(term.weekIndex(of: d("2026-09-06 00:00")) == 0)
        #expect(term.weekIndex(of: d("2026-09-12 23:59")) == 0)
    }

    @Test func nov29IsWeek12() {
        #expect(term.weekIndex(of: d("2026-11-29 11:00")) == 12)
    }

    @Test func weekLabel12() {
        #expect(term.weekLabel(12) == "Nov 29 to Dec 5")
    }

    @Test func weekLabelAcrossMonths() {
        #expect(term.weekLabel(7) == "Oct 25 to 31")
    }

    @Test func timeCopy() {
        #expect(TimeCopy.time(d("2026-11-30 21:00")) == "9 pm")
        #expect(TimeCopy.time(d("2026-11-30 17:30")) == "5:30 pm")
        #expect(TimeCopy.dayHead(d("2026-11-29")) == "Sun 29")
        #expect(TimeCopy.shortDay(d("2026-11-30")) == "Mon")
    }

    @Test func itemKindGraded() {
        #expect(ItemKind.quiz.isGraded)
        #expect(!ItemKind.task.isGraded)
        #expect(!ItemKind.section.isGraded)
    }
}
