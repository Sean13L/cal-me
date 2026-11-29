import Testing
import Foundation
@testable import CalMeCore

@MainActor
struct ExporterTests {
    @Test func exportRoundTripCounts() throws {
        let store = try seededStore()
        let json = try JSONSerialization.jsonObject(with: Exporter.json(store: store)) as! [String: Any]
        #expect((json["items"] as! [Any]).count == store.allItems().count)
        #expect((json["lanes"] as! [Any]).count == store.allLanes().count)
    }

    @Test func deleteAllEmptiesStore() throws {
        let store = try seededStore()
        try Exporter.deleteAll(store: store)
        #expect(store.allItems().isEmpty)
        #expect(store.terms().isEmpty)
        #expect(store.allLanes().isEmpty)
    }

    @Test func quickAddCreatesBlock() throws {
        let store = try seededStore()
        let r = QuickAddParser.parse("CS135 A09 Q3 tue 2pm 1h", now: d("2026-11-29 11:00"), knownLanes: Set(store.allLanes().map(\.code)))
        let item = store.addTask(r)
        #expect(item.lane?.code == "CS 135")
        #expect(item.due == d("2026-12-01 14:00"))
        #expect(item.blockStart == d("2026-12-01 14:00"))
        #expect(item.blockMinutes == 60)
    }

    @Test func undatedQuickAddLandsToday() throws {
        let store = try emptyStore()
        let item = store.addTask(QuickAddParser.parse("email TA about regrade", now: d("2026-11-29 11:00"), knownLanes: []), today: d("2026-11-29 11:00"))
        #expect(item.scope == .day)
        #expect(store.dayList(d("2026-11-29")).contains(item))
    }

    @Test func convertAllDayIsIdempotent() throws {
        let store = try seededStore()
        let r = QuickAddResult(title: "CS135 A09 Q1,2", laneCode: "CS 135", due: d("2026-11-28"), dueHasTime: false, blockMinutes: nil, scope: .day, priority: 0)
        store.addTask(r, externalId: "allday:evt-1")
        store.addTask(r, externalId: "allday:evt-1")
        #expect(store.allItems().filter { $0.title == "CS135 A09 Q1,2" }.count == 1)
    }
}

@MainActor
@Test func defaultLanesCreatedOnce() throws {
    let store = try seededStore()
    store.ensureDefaultLanes()
    store.ensureDefaultLanes()
    let extra = store.allLanes().filter { $0.kind != .course }.map(\.code).sorted()
    #expect(extra == ["Clubs", "Personal", "Work"])
}
