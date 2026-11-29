import Testing
import Foundation
@testable import CalMeCore

private func ev(_ title: String, _ start: String, _ end: String, cal: String = "Calendar", allDay: Bool = false) -> CalEvent {
    CalEvent(id: UUID().uuidString, title: title, start: d(start), end: d(end), isAllDay: allDay, calendarName: cal)
}

struct CalEventTests {
    @Test func normalizeVariants() {
        for raw in ["MATH137", "MATH 137", "math137 - LEC 005", "MATH137 4.7, 4.5-6 Problems"] {
            #expect(CourseCode.normalize(raw) == "MATH 137", "\(raw)")
        }
        #expect(CourseCode.normalize("wat.ai EOT Showcase") == nil)
    }

    @Test func displayTitleNormalizesClasses() {
        #expect(ev("MATH137 - LEC 005", "2026-11-30 10:30", "2026-11-30 11:20").displayTitle == "MATH137 lecture")
        #expect(ev("CS135 - TUT 105", "2026-12-04 11:30", "2026-12-04 12:20").displayTitle == "CS135 tutorial")
        #expect(ev("wat.ai EOT Showcase", "2026-12-01 17:00", "2026-12-01 20:00").displayTitle == "wat.ai EOT Showcase")
        #expect(ev("MATH137 - LEC 005", "2026-11-30 10:30", "2026-11-30 11:20").classKind == .lecture)
    }

    @Test func dedupeCalendarAndUWFlowPair() {
        let a = ev("MATH137 - LEC 005", "2026-11-30 10:30", "2026-11-30 11:20", cal: "Calendar")
        let b = ev("MATH137 - LEC 005", "2026-11-30 10:30", "2026-11-30 11:20", cal: "UW Flow schedule")
        let out = EventDeduper.dedupe([a, b])
        #expect(out.count == 1)
        #expect(out.first?.calendarName == "Calendar")
    }

    @Test func dedupeCollapsesWhitespaceVariants() {
        let a = ev("CS135 - LEC 008", "2026-12-01 13:00", "2026-12-01 14:20")
        let b = ev("CS135  -  LEC 008", "2026-12-01 13:00", "2026-12-01 14:20", cal: "UW Flow schedule")
        #expect(EventDeduper.dedupe([a, b]).count == 1)
    }

    @Test func differentTimesKept() {
        let a = ev("CS135 - LEC 008", "2026-12-01 13:00", "2026-12-01 14:20")
        let b = ev("CS135 - LEC 008", "2026-12-03 13:00", "2026-12-03 14:20")
        #expect(EventDeduper.dedupe([a, b]).count == 2)
    }
}
