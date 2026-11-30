import Testing
import Foundation
import SwiftData
@testable import CalMeCore

/// The Fall 2026 term: personal data, kept with the tests and never shipped in the app.
let termFixture = Bundle.module.url(forResource: "Fixtures", withExtension: nil)!.appending(path: "fall2026.json")

@MainActor
func seededStore() throws -> PlannerStore {
    let container = try makeContainer(inMemory: true)
    let store = PlannerStore(context: ModelContext(container))
    try SeedImporter.importSeed(from: termFixture, into: store)
    retainedContainers.append(container)
    return store
}
/// ModelContext does not retain its container; keep test containers alive.
@MainActor var retainedContainers: [ModelContainer] = []

@MainActor
struct SeedTests {
    @Test func seedCounts() throws {
        let store = try seededStore()
        let term = try #require(store.currentTerm(now: d("2026-11-29")))
        #expect(store.lanes(in: term).filter { $0.kind == .course }.count == 5)
        #expect(store.allItems().filter { $0.source == "termmap" && $0.kind != .section }.count == 50)
        let m137 = store.sections(term: term, week: 12).filter { $0.lane?.code == "MATH 137" }
        #expect(m137.map(\.code) == ["4.8", "4.9"])
    }

    @Test func quiz9Facts() throws {
        let store = try seededStore()
        let q9 = try #require(store.allItems().first { $0.lane?.code == "MATH 137" && $0.code == "Q9" })
        #expect(q9.due == d("2026-11-30 17:30"))
        #expect(q9.dueHasTime)
        #expect(q9.weight == "part of 20%")
        #expect(q9.coverage == "4.5–4.7")
        #expect(q9.kind == .quiz)
    }

    @Test func finalsPresent() throws {
        let store = try seededStore()
        let finals = store.allItems().filter { $0.kind == .final }.compactMap(\.due).sorted()
        let days = finals.map { Calendar.current.component(.day, from: $0) }
        #expect(days == [12, 13, 14, 17, 18])
    }

    @Test func seedIsIdempotent() throws {
        let store = try seededStore()
        let before = store.allItems().count
        try SeedImporter.importSeed(from: termFixture, into: store)
        #expect(store.allItems().count == before)
        #expect(store.lanes(in: try #require(store.currentTerm(now: d("2026-11-29")))).count == 5)
    }
}
