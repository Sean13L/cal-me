import Testing
import Foundation
@testable import CalMeCore

struct QuickAddParserTests {
    let now = d("2026-11-29 11:00") // Sunday
    let lanes: Set<String> = ["MATH 137", "MATH 135", "CS 135", "DATSC 101", "ECON 101", "wat.ai"]

    @Test func fullExample() {
        let r = QuickAddParser.parse("CS135 A09 Q3 tue 2pm 1h", now: now, knownLanes: lanes)
        #expect(r.title == "CS135 A09 Q3")
        #expect(r.laneCode == "CS 135")
        #expect(r.due == d("2026-12-01 14:00"))
        #expect(r.dueHasTime)
        #expect(r.blockMinutes == 60)
        #expect(r.scope == .day)
    }

    @Test func unknownPrefixGoesToInbox() {
        let r = QuickAddParser.parse("buy groceries tomorrow", now: now, knownLanes: lanes)
        #expect(r.title == "buy groceries")
        #expect(r.laneCode == nil)
        #expect(r.due == d("2026-11-30"))
        #expect(!r.dueHasTime)
    }

    @Test func sameWeekdayPastTimeMeansNextWeek() {
        let r = QuickAddParser.parse("call home sun 9am", now: now, knownLanes: lanes)
        #expect(r.due == d("2026-12-06 09:00"))
        #expect(r.title == "call home")
    }

    @Test func weekScope() {
        let r = QuickAddParser.parse("MATH135 10.5 this week !!", now: now, knownLanes: lanes)
        #expect(r.scope == .week)
        #expect(r.priority == 2)
        #expect(r.laneCode == "MATH 135")
        #expect(r.title == "MATH135 10.5")
    }

    @Test func emptyInput() {
        let r = QuickAddParser.parse("", now: now, knownLanes: lanes)
        #expect(r == QuickAddResult(title: "", laneCode: nil, due: nil, dueHasTime: false, blockMinutes: nil, scope: .day, priority: 0))
    }

    @Test func clubLaneByFirstWord() {
        let r = QuickAddParser.parse("WAT.AI showcase prep fri 90m", now: now, knownLanes: lanes)
        #expect(r.laneCode == "wat.ai")
        #expect(r.blockMinutes == 90)
        #expect(r.due == d("2026-12-04"))
    }

    @Test func timeOfDayReadsShortForms() {
        for (text, h, m) in [("4:30p", 16, 30), ("4pm", 16, 0), ("16:30", 16, 30), ("12am", 0, 0), ("noon", 12, 0), ("9:05 AM", 9, 5)] {
            let t = QuickAddParser.timeOfDay(text)
            #expect(t?.hour == h && t?.minute == m, "\(text)")
        }
        #expect(QuickAddParser.timeOfDay("fri") == nil)
        #expect(QuickAddParser.timeOfDay("call mom 4pm") == nil)
    }
}
