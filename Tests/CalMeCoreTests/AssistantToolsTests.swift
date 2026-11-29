import Testing
import Foundation
@testable import CalMeCore

struct FakeClasses: ClassProvider {
    var events: [CalEvent] = []
    func events(in interval: DateInterval) async -> [CalEvent] {
        events.filter { $0.start >= interval.start && $0.start < interval.end }
    }
}

private func args(_ o: [String: Any]) -> Data { try! JSONSerialization.data(withJSONObject: o) }
private func object(_ outcome: ToolOutcome) -> Any? {
    if case .result(let data) = outcome { return try? JSONSerialization.jsonObject(with: data) }
    return nil
}

@MainActor
struct AssistantToolsTests {
    func tools(_ store: PlannerStore, events: [CalEvent] = []) -> AssistantTools {
        AssistantTools(store: store, classes: FakeClasses(events: events), now: { d("2026-11-29 11:00") })
    }

    @Test func listEventsSearchesAnyRange() async throws {
        let events = [CalEvent(id: "1", title: "MTHEL298 - SEM 003", start: d("2027-01-12 13:00"), end: d("2027-01-12 14:20"), isAllDay: false, calendarName: "UW Flow schedule"),
                      CalEvent(id: "2", title: "Gym", start: d("2027-01-12 18:00"), end: d("2027-01-12 19:00"), isAllDay: false, calendarName: "Calendar")]
        let t = AssistantTools(store: try emptyStore(), classes: FakeClasses(events: events), now: { d("2026-11-29 11:00") })
        guard case .result(let data) = try await t.call("list_events", arguments: Data(#"{"from":"2027-01-01","to":"2027-02-28","query":"mthel 298"}"#.utf8), mode: .propose)
        else { Issue.record("expected a result"); return }
        let rows = try JSONSerialization.jsonObject(with: data) as! [[String: Any]]
        #expect(rows.count == 1)
        #expect(rows[0]["course"] as? String == "MTHEL 298" && rows[0]["type"] as? String == "seminar" && rows[0]["calendar"] as? String == "UW Flow schedule")
        await #expect(throws: ToolError.self) {
            _ = try await t.call("list_events", arguments: Data(#"{"from":"2027-01-01","to":"2028-01-01"}"#.utf8), mode: .propose)
        }
    }

    @Test func specsListNineTools() throws {
        let names = tools(try emptyStore()).specs().compactMap { $0["name"] as? String }
        #expect(names == ["get_day", "list_events", "list_items", "get_course", "create_item", "update_item", "complete_item", "schedule_block", "find_free_time"])
    }

    @Test func proposeModeDoesNotWrite() async throws {
        let store = try emptyStore()
        let item = addItem(store, "CS135 A09", due: "2026-11-30")
        let outcome = try await tools(store).call("schedule_block", arguments: args(["id": item.id.uuidString, "start": "2026-11-30T09:00", "minutes": 120]), mode: .propose)
        guard case .proposed(let change) = outcome else { Issue.record("expected a proposal"); return }
        #expect(change.summary == "Block Mon 9 am to 11 am for CS135 A09")
        #expect(item.blockStart == nil)
    }

    @Test func applyWrites() async throws {
        let store = try emptyStore()
        let item = addItem(store, "CS135 A09", due: "2026-11-30")
        let t = tools(store)
        guard case .proposed(let change) = try await t.call("schedule_block", arguments: args(["id": item.id.uuidString, "start": "2026-11-30T09:00", "minutes": 120]), mode: .propose) else { return }
        _ = try await t.apply(change)
        #expect(item.blockStart == d("2026-11-30 09:00"))
        #expect(item.blockMinutes == 120)
    }

    @Test func invalidDateRejected() async throws {
        await #expect(throws: ToolError.invalidArgument("date", "Use YYYY-MM-DD, like 2026-11-30.")) {
            try await tools(try emptyStore()).call("get_day", arguments: args(["date": "tomorrowish"]), mode: .apply)
        }
    }

    @Test func unknownToolRejected() async throws {
        await #expect(throws: ToolError.unknownTool("delete_everything")) {
            try await tools(try emptyStore()).call("delete_everything", arguments: args([:]), mode: .apply)
        }
    }

    @Test func listItemsFiltersLane() async throws {
        let store = try seededStore()
        let out = object(try await tools(store).call("list_items", arguments: args(["from": "2026-11-29", "to": "2026-12-13", "lane": "MATH 137"]), mode: .apply))
        let codes = (out as? [[String: Any]])?.compactMap { $0["code"] as? String }
        #expect(codes == ["Q9", "Q10", "FIN"])
    }

    @Test func getDayIncludesClassesAndGraded() async throws {
        let store = try seededStore()
        let lec = CalEvent(id: "1", title: "MATH137 - LEC 005", start: d("2026-11-30 10:30"), end: d("2026-11-30 11:20"), isAllDay: false, calendarName: "Calendar")
        let out = object(try await tools(store, events: [lec]).call("get_day", arguments: args(["date": "2026-11-30"]), mode: .apply)) as? [String: Any]
        #expect((out?["classes"] as? [[String: Any]])?.first?["title"] as? String == "MATH137 lecture")
        #expect((out?["graded"] as? [[String: Any]])?.first?["code"] as? String == "Q9")
    }

    @Test func findFreeTimeReturnsSlots() async throws {
        let store = try emptyStore()
        let lec = CalEvent(id: "1", title: "MATH137 - LEC 005", start: d("2026-11-30 10:30"), end: d("2026-11-30 11:20"), isAllDay: false, calendarName: "Calendar")
        let out = object(try await tools(store, events: [lec]).call("find_free_time", arguments: args(["date": "2026-11-30", "minutes": 60]), mode: .apply)) as? [[String: Any]]
        #expect(out?.first?["start"] as? String == "2026-11-30T08:00")
        #expect(out?.first?["end"] as? String == "2026-11-30T10:30")
    }

    @Test func createItemInProposeModeThenApply() async throws {
        let store = try seededStore()
        let t = tools(store)
        guard case .proposed(let change) = try await t.call("create_item", arguments: args(["title": "Review 4.8 L'Hôpital", "lane": "MATH 137", "due": "2026-12-01"]), mode: .propose) else { Issue.record("no proposal"); return }
        #expect(change.summary == "Add \"Review 4.8 L'Hôpital\" on Tue Dec 1")
        _ = try await t.apply(change)
        #expect(store.allItems().contains { $0.title == "Review 4.8 L'Hôpital" && $0.lane?.code == "MATH 137" })
    }
}
