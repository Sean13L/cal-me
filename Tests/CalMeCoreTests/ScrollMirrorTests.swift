import Testing
import Foundation
@testable import CalMeCore

@MainActor struct ScrollMirrorTests {
    /// The fix for the jumping calendar: a resize must not move the origin day, so no scroll has to follow.
    @Test func resizeKeepsTheOriginDayStill() {
        let m = ScrollMirror()
        m.resize(150)
        m.place(at: 371, x: 1_484_000)
        m.update(1_484_000)
        #expect(m.first == 371)
        m.resize(120) // a side panel opens: the columns narrow, the offset stays
        #expect(m.first == 371)
        #expect(m.dayX(371, colWidth: 120) == 1_484_000)
        #expect(m.dayX(372, colWidth: 120) == 1_484_120)
    }

    @Test func reoriginChangesNothingOnScreen() {
        let m = ScrollMirror()
        m.resize(100)
        m.place(at: 10, x: 5_000)
        m.update(5_300) // scrolled three days on
        #expect(m.first == 13)
        let before = (0..<30).map { m.dayX($0, colWidth: 100) }
        m.reorigin(at: m.first)
        #expect((0..<30).map { m.dayX($0, colWidth: 100) } == before)
        m.resize(80) // now day 13 is the one that stays put
        #expect(m.dayX(13, colWidth: 80) == 5_300)
        #expect(m.first == 13)
    }

    @Test func aHairUnderADayEdgeCountsAsThatDay() {
        let m = ScrollMirror()
        m.resize(100)
        m.update(299.99999)
        #expect(m.first == 3)
    }

    /// A flick from Nov 20 to Dec 10 stops on Dec 1; back the other way it stops on Dec 1 again, then Nov 1.
    @Test func flicksStopOnTheFirstOfAMonth() {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "UTC")!
        let base = cal.date(from: DateComponents(year: 2026, month: 11, day: 1))! // day 0 = Nov 1, day 30 = Dec 1
        #expect(ScrollMirror.monthStop(from: 19, to: 39, base: base, calendar: cal) == 30)
        #expect(ScrollMirror.monthStop(from: 39, to: 19, base: base, calendar: cal) == 30)
        #expect(ScrollMirror.monthStop(from: 30, to: 20, base: base, calendar: cal) == nil) // already on Dec 1: free to go back
        #expect(ScrollMirror.monthStop(from: 29.9999, to: 37, base: base, calendar: cal) == nil) // float noise on Dec 1
        #expect(ScrollMirror.monthStop(from: 30, to: -5, base: base, calendar: cal) == 0) // next stop back is Nov 1
        #expect(ScrollMirror.monthStop(from: 3, to: 10, base: base, calendar: cal) == nil)
    }
}
