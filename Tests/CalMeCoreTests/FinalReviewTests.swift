import Testing
import Foundation
@testable import CalMeCore

@MainActor
struct FinalReviewTests {
    let now = d("2026-11-29 11:00") // Sunday

    @Test func impossibleTimeDoesNotCrashOrVanish() {
        let r = QuickAddParser.parse("call home sun 13pm", now: now, knownLanes: [])
        #expect(r.title.contains("13pm"))
        #expect(r.due == d("2026-11-29"))
    }

    @Test func sectionRangeIsNotADate() {
        let r = QuickAddParser.parse("MATH137 4.5 - 4.7 Chapter Problems", now: now, knownLanes: ["MATH 137"])
        #expect(r.title == "MATH137 4.5 - 4.7 Chapter Problems")
        #expect(r.due == nil)
    }

    @Test func reimportKeepsLocalNotesAndLane() throws {
        let store = try emptyStore()
        let folder = Bundle.module.url(forResource: "Fixtures", withExtension: nil)!.appending(path: "notion")
        _ = try NotionImporter.importExport(folder: folder, into: store)
        let a09 = try #require(store.allItems().first { $0.title == "Assignment A09 Due" })
        a09.notes = "my own notes"; a09.weight = "15% total"; a09.kind = .task
        _ = try NotionImporter.importExport(folder: folder, into: store)
        #expect(a09.notes == "my own notes")
        #expect(a09.weight == "15% total")
        #expect(a09.kind == .task)
    }

    @Test func repeatedTitlesStaySeparate() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: "calme-rep-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try "Task name,Due date,Status\nWeekly reading,\"November 23, 2026\",Done\nWeekly reading,\"November 30, 2026\",Not started\n"
            .write(to: dir.appending(path: "Todo List x_all.csv"), atomically: true, encoding: .utf8)
        let store = try emptyStore()
        let r1 = try NotionImporter.importExport(folder: dir, into: store)
        let r2 = try NotionImporter.importExport(folder: dir, into: store)
        #expect(r1.created == 2)
        #expect(r2.created == 0)
        #expect(store.allItems().filter { $0.title == "Weekly reading" }.count == 2)
    }

    @Test func updateProposalListsChanges() async throws {
        let store = try emptyStore()
        let item = addItem(store, "A09", due: "2026-11-30")
        let tools = AssistantTools(store: store, classes: FakeClasses(), now: { d("2026-11-29 11:00") })
        let args = try JSONSerialization.data(withJSONObject: ["id": item.id.uuidString, "due": "2026-12-01T21:00", "notes": "x", "status": "todo"])
        guard case .proposed(let c) = try await tools.call("update_item", arguments: args, mode: .propose) else { Issue.record("no proposal"); return }
        #expect(c.summary == "Update \"A09\": due Tue Dec 1 9 pm, status todo, notes replaced")
    }
}
