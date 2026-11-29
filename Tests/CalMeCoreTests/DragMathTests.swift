import Testing
import Foundation
@testable import CalMeCore

struct DragMathTests {
    let h: Double = 46 // points per hour

    @Test func moveSnapsToQuarterHourAndKeepsLength() {
        let r = DragMath.moved(start: d("2026-11-30 10:30"), end: d("2026-11-30 11:20"), dy: 46 * 1.1, dayDelta: 0, hourHeight: h)
        #expect(r.start == d("2026-11-30 11:30"))
        #expect(r.end == d("2026-11-30 12:20"))
    }

    @Test func moveAcrossDays() {
        let r = DragMath.moved(start: d("2026-11-30 10:30"), end: d("2026-11-30 11:20"), dy: 0, dayDelta: 2, hourHeight: h)
        #expect(r.start == d("2026-12-02 10:30"))
    }

    @Test func resizeBottomEdgeNeverBelowFifteenMinutes() {
        #expect(DragMath.resized(start: d("2026-11-30 10:00"), end: d("2026-11-30 11:00"), dy: 46 * 0.5, edge: .bottom, hourHeight: h).end == d("2026-11-30 11:30"))
        #expect(DragMath.resized(start: d("2026-11-30 10:00"), end: d("2026-11-30 11:00"), dy: -46 * 5, edge: .bottom, hourHeight: h).end == d("2026-11-30 10:15"))
    }

    @Test func resizeTopEdgeMovesStart() {
        let r = DragMath.resized(start: d("2026-11-30 10:00"), end: d("2026-11-30 11:00"), dy: -46 * 0.75, edge: .top, hourHeight: h)
        #expect(r.start == d("2026-11-30 09:15"))
        #expect(r.end == d("2026-11-30 11:00"))
    }

    @Test func dragToCreateOrdersAndSnaps() {
        let r = DragMath.range(day: d("2026-11-30"), fromY: 46 * 14.6, toY: 46 * 13.1, hourHeight: h)
        #expect(r.start == d("2026-11-30 13:00"))
        #expect(r.end == d("2026-11-30 14:45"))
    }

    @Test func clickCreatesOneHourAtTheHalfHourBelow() {
        let r = DragMath.range(day: d("2026-11-30"), fromY: 46 * 14.7, toY: 46 * 14.7, hourHeight: h)
        #expect(r.start == d("2026-11-30 14:30"))
        #expect(r.end == d("2026-11-30 15:30"))
    }
}
