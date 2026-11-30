import Testing
import Foundation
@testable import CalMeCore

/// The fixture export's own course renames (a personal term), passed in the way any user's would be.
private let termAliases: [String: String?] = ["EC 120": "ECON 101", "BU 111": nil]
private var fixtureFolder: URL { Bundle.module.url(forResource: "Fixtures", withExtension: nil)!.appending(path: "notion") }

@MainActor
struct NotionImportTests {
    @Test func csvQuotedNewlines() {
        let rows = CSV.parse("\u{FEFF}a,b\n\"x, y\",\"line1\nline2\"\n\"say \"\"hi\"\"\",z\n")
        #expect(rows.count == 2)
        #expect(rows[0]["a"] == "x, y")
        #expect(rows[0]["b"] == "line1\nline2")
        #expect(rows[1]["a"] == "say \"hi\"")
    }

    @Test func utcDueBecomesLocalTuesday() throws {
        let store = try emptyStore()
        _ = try NotionImporter.importExport(folder: fixtureFolder, into: store, aliases: termAliases)
        let a09 = try #require(store.allItems().first { $0.title == "Assignment A09 Due" })
        #expect(a09.due == d("2026-12-01 21:00"))
        #expect(a09.dueHasTime)
        #expect(a09.lane == nil) // no lanes exist in an empty store
        #expect(a09.kind == .assignment)
    }

    @Test func textDateParsesLocal() throws {
        let store = try emptyStore()
        _ = try NotionImporter.importExport(folder: fixtureFolder, into: store, aliases: termAliases)
        let q9 = try #require(store.allItems().first { $0.title == "Quiz 9" })
        #expect(q9.due == d("2026-11-30 17:30"))
        #expect(q9.status == .doing)
    }

    @Test func todoUndatedGoesToThisWeek() throws {
        let store = try emptyStore()
        _ = try NotionImporter.importExport(folder: fixtureFolder, into: store, today: d("2026-11-29 11:00"), aliases: termAliases)
        #expect(store.weekList(weekOf: d("2026-11-29")).map(\.title).contains("MATH137 4.5 - 4.7 Chapter Problems"))
    }

    @Test func emptyTitleAndDroppedCourseSkipped() throws {
        let store = try emptyStore()
        let report = try NotionImporter.importExport(folder: fixtureFolder, into: store, aliases: termAliases)
        #expect(report.skipped == 2) // empty-title todo + BU111 row
        #expect(report.created == 5)
    }

    @Test func reimportKeepsLocalDoneAndBlock() throws {
        let store = try emptyStore()
        _ = try NotionImporter.importExport(folder: fixtureFolder, into: store, aliases: termAliases)
        let a09 = try #require(store.allItems().first { $0.title == "Assignment A09 Due" })
        a09.status = .done
        a09.blockStart = d("2026-11-30 09:00"); a09.blockMinutes = 120
        let second = try NotionImporter.importExport(folder: fixtureFolder, into: store, aliases: termAliases)
        #expect(second.created == 0)
        #expect(a09.status == .done)
        #expect(a09.blockStart == d("2026-11-30 09:00") && a09.blockMinutes == 120)
    }

    @Test func mergesWithTermMapItem() throws {
        let store = try seededStore()
        let before = store.allItems().count
        _ = try NotionImporter.importExport(folder: fixtureFolder, into: store, aliases: termAliases)
        let q9 = try #require(store.allItems().first { $0.lane?.code == "MATH 137" && $0.code == "Q9" })
        #expect(q9.status == .doing)
        // Quiz 9, A09 and Term Test 3 merge into the seed; only the 2 todos are new.
        #expect(store.allItems().count == before + 2)
    }

    @Test func coursePageRulesImported() throws {
        let store = try seededStore()
        _ = try NotionImporter.importExport(folder: fixtureFolder, into: store, aliases: termAliases)
        #expect(store.lane(code: "MATH 137")?.rules.contains("no documentation means a mark of zero") == true)
    }

    @Test func allDayConversion() {
        let events = [
            CalEvent(id: "1", title: "CS135 A09 Q1,2", start: d("2026-11-28"), end: d("2026-11-29"), isAllDay: true, calendarName: "UW Flow schedule"),
            CalEvent(id: "2", title: "wat.ai EOT Showcase", start: d("2026-12-01 17:00"), end: d("2026-12-01 20:00"), isAllDay: false, calendarName: "Calendar"),
        ]
        let out = AllDayConverter.tasks(from: events, knownLanes: ["CS 135"])
        #expect(out.count == 1)
        #expect(out.first?.laneCode == "CS 135")
        #expect(out.first?.due == d("2026-11-28"))
        #expect(out.first?.dueHasTime == false)
    }
}
