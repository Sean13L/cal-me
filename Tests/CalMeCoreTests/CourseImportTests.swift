import Testing
import Foundation
import SwiftData
@testable import CalMeCore

@MainActor
@Suite struct CourseImportTests {
    private func ev(_ title: String, _ start: String, minutes: Double = 50) -> CalEvent {
        CalEvent(id: UUID().uuidString, title: title, start: d(start), end: d(start).addingTimeInterval(minutes * 60), isAllDay: false, calendarName: "UW")
    }

    @Test func detectsCoursesAndMeetingTimes() {
        let events = [
            ev("MATH137 - LEC 005", "2027-01-11 10:30"), ev("MATH137 - LEC 005", "2027-01-13 10:30"),
            ev("MATH137 - LEC 005", "2027-01-15 10:30"), ev("MATH137 - TUT 101", "2027-01-14 11:30"),
            ev("CS135 - LEC 008", "2027-01-12 13:00"), ev("Gym", "2027-01-12 18:00"),
        ]
        let found = CourseDetector.detect(events)
        #expect(found.map(\.code) == ["CS 135", "MATH 137"])
        #expect(found[1].meeting == "Lecture Mon Wed Fri 10:30 am · Tutorial Thu 11:30 am")
        #expect(found[0].meeting == "Lecture Tue 1 pm")
    }

    /// Regression: a course that only has seminars and labs (Sean's MTHEL 298) was not detected.
    @Test func detectsSeminarAndLabOnlyCourse() {
        let events = [ev("MTHEL298 - SEM 003", "2027-01-12 13:00"), ev("MTHEL298 - SEM 003", "2027-01-19 13:00"),
                      ev("MTHEL298 - LAB 103", "2027-01-15 13:00"), ev("CS135 - TST 201", "2027-02-10 19:00")]
        let found = CourseDetector.detect(events)
        #expect(found == [DetectedCourse(code: "MTHEL 298", meeting: "Seminar Tue 1 pm · Lab Fri 1 pm")])
        #expect(events[0].displayTitle == "MTHEL298 seminar")
        #expect(events[3].classKind == .other)
        #expect(CourseCode.normalize("CS136L - LAB 101") == "CS 136L")
        #expect(CourseCode.normalize("CS135 A09 Q1") == "CS 135")
        #expect(CourseCode.normalize("MATH137Quiz") == "MATH 137")
    }

    @Test func parsesFencedReplyAndAppliesWithoutDuplicates() throws {
        let reply = """
        Here you go:
        ```json
        [{"code": "math138", "name": "Calculus 2", "weights": [{"name": "Final", "percent": 50}],
          "assessments": [{"title": "Quiz 1", "kind": "quiz", "due": "2027-01-20 17:30", "weight": "2%"},
                          {"title": "Final exam", "kind": "final"}]}]
        ```
        """
        let courses = try SyllabusImport.parse(reply)
        #expect(courses.count == 1)
        let store = try emptyStore()
        let term = Term(name: "Winter 2027", start: d("2027-01-03"), readingWeek: 6, examWeek: 13)
        store.context.insert(term)
        let lane = SyllabusImport.apply(courses[0], term: term, store: store, colorHex: "#7FB7A4")
        SyllabusImport.apply(courses[0], term: term, store: store, colorHex: "#7FB7A4") // a second run updates
        #expect(lane.code == "MATH 138" && lane.name == "Calculus 2" && lane.term === term)
        #expect(lane.grades == [GradePart(name: "Final", percent: 50)])
        let items = store.allItems().filter { $0.lane === lane }
        #expect(items.count == 2)
        let quiz = items.first { $0.title == "Quiz 1" }
        #expect(quiz?.kind == .quiz && quiz?.dueHasTime == true && quiz?.due == d("2027-01-20 17:30"))
        #expect(items.first { $0.title == "Final exam" }?.due == nil)
        #expect(term.lanes.filter { $0.kind == .course }.count == 1)
    }

    @Test func courseLinksParseAndDecode() {
        let a = CourseLink.parse("Stewart Calculus textbook https://example.com/stewart.pdf")
        #expect(a?.title == "Stewart Calculus textbook" && a?.url.absoluteString == "https://example.com/stewart.pdf")
        #expect(CourseLink.parse("learn.uwaterloo.ca/d2l/home")?.title == "learn.uwaterloo.ca")
        #expect(CourseLink.parse("www.math.uwaterloo.ca")?.url.absoluteString == "https://www.math.uwaterloo.ca")
        #expect(CourseLink.parse("just some words") == nil)
        #expect(CourseLink.parse("javascript:alert(1)") == nil) // only web links
        #expect(CourseLink.decode(a!.stored) == a)
        #expect(CourseLink.decode("https://www.notion.so/page")?.title == "notion.so") // older bare-URL entries
    }

    @Test func noJSONIsAClearError() {
        #expect(throws: SyllabusImport.ImportError.self) { try SyllabusImport.parse("Sorry, I can't read that.") }
    }
}
