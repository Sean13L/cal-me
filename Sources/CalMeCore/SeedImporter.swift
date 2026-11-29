import Foundation

/// Loads the bundled Fall 2026 term map (courses, graded items, lecture sections). Safe to run repeatedly.
public enum SeedImporter {
    struct Seed: Decodable {
        struct TermDTO: Decodable { let name: String; let start: String; let readingWeek: Int; let examWeek: Int }
        struct LaneDTO: Decodable {
            let code, name, color, meeting, rules: String
            let grades: [GradePart]
            let links: [String]
        }
        struct ItemDTO: Decodable { let lane, kind, code, title, due, weight, coverage, notes: String }
        struct SectionDTO: Decodable { let lane: String; let week: Int; let group, code, title: String; let estimated: Bool }
        let term: TermDTO
        let lanes: [LaneDTO]
        let items: [ItemDTO]
        let sections: [SectionDTO]
    }

    @MainActor
    public static func importBundledSeed(into store: PlannerStore) throws {
        let url = try require(CalMeCore.bundle.url(forResource: "fall2026", withExtension: "json"))
        let seed = try JSONDecoder().decode(Seed.self, from: Data(contentsOf: url))
        try apply(seed, to: store)
    }

    @MainActor
    static func apply(_ seed: Seed, to store: PlannerStore) throws {
        let term = store.terms().first { $0.name == seed.term.name } ?? {
            let t = Term(name: seed.term.name, start: localDate(seed.term.start)!.date,
                         readingWeek: seed.term.readingWeek, examWeek: seed.term.examWeek)
            store.context.insert(t)
            return t
        }()

        var lanes: [String: Lane] = [:]
        for dto in seed.lanes {
            let lane = term.lanes.first { $0.code == dto.code } ?? {
                let l = Lane(kind: .course, code: dto.code, name: dto.name, colorHex: dto.color)
                store.context.insert(l)
                l.term = term
                return l
            }()
            lane.name = dto.name; lane.colorHex = dto.color; lane.meeting = dto.meeting
            lane.grades = dto.grades; lane.rules = dto.rules; lane.links = dto.links
            lanes[dto.code] = lane
        }

        for dto in seed.items {
            let due = localDate(dto.due)
            store.upsert(externalId: "termmap:\(dto.lane):\(dto.code)", source: "termmap",
                         make: { Item(title: dto.title) }) { item in
                item.lane = lanes[dto.lane]
                item.kind = ItemKind(rawValue: dto.kind) ?? .task
                item.code = dto.code; item.title = dto.title
                item.weight = dto.weight; item.coverage = dto.coverage; item.notes = dto.notes
                item.due = due?.date; item.dueHasTime = due?.hasTime ?? false
                item.scope = .day
            }
        }

        for (index, dto) in seed.sections.enumerated() {
            store.upsert(externalId: "termmap:\(dto.lane):w\(dto.week):\(dto.code)", source: "termmap",
                         make: { Item(kind: .section, title: dto.title) }) { item in
                item.lane = lanes[dto.lane]
                item.kind = .section
                item.code = dto.code; item.title = dto.title
                item.week = dto.week; item.group = dto.group
                item.scope = .week
                item.due = term.calendar.weekInterval(dto.week).start
                item.sortIndex = Double(index)
            }
        }
        try store.save()
    }

    /// "2026-11-30T17:30" (local, with time) or "2026-11-30" (date only).
    static func localDate(_ s: String) -> (date: Date, hasTime: Bool)? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        let hasTime = s.contains("T")
        f.dateFormat = hasTime ? "yyyy-MM-dd'T'HH:mm" : "yyyy-MM-dd"
        return f.date(from: s).map { ($0, hasTime) }
    }
}

private func require<T>(_ value: T?) throws -> T {
    guard let value else { throw CocoaError(.fileNoSuchFile) }
    return value
}
