import CryptoKit
import Foundation

public struct NotionImportReport: Equatable, Sendable {
    public var created = 0
    public var updated = 0
    public var skipped = 0
}

/// Imports a Notion "Markdown & CSV" export of the Student Planner. Re-runnable: it never
/// moves a status backward and never touches blocks scheduled in CalMe.
public enum NotionImporter {
    @MainActor
    /// `aliases` renames courses (old code: new code, or nil to drop that course). None by default: one person's
    /// renames would rename or hide other people's real courses.
    public static func importExport(folder: URL, into store: PlannerStore, today: Date = Date(),
                                    aliases: [String: String?] = [:]) throws -> NotionImportReport {
        var report = NotionImportReport()
        var seen: [String: Int] = [:] // repeated titles in one export stay separate items
        let files = (FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)?.allObjects as? [URL]) ?? []

        for csv in preferredCSVs(files) {
            let rows = CSV.parse(try String(contentsOf: csv, encoding: .utf8))
            guard let header = rows.first.map({ Set($0.keys) }) else { continue }
            if header.contains("Course") && header.contains("Type") {
                for row in rows { importDeadline(row, store: store, report: &report, seen: &seen, aliases: aliases) }
            } else if header.contains("Task name") {
                for row in rows { importTodo(row, store: store, report: &report, seen: &seen, today: today, aliases: aliases) }
            }
        }
        for md in files where md.pathExtension == "md" { importCoursePage(md, store: store) }
        try store.save()
        return report
    }

    /// Unpacks an export zip into a fresh temporary folder.
    public static func unzip(_ zip: URL) throws -> URL {
        let out = FileManager.default.temporaryDirectory.appending(path: "calme-notion-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        p.arguments = ["-x", "-k", zip.path, out.path]
        try p.run(); p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw CocoaError(.fileReadCorruptFile) }
        return out
    }

    // MARK: Rows

    @MainActor
    private static func importDeadline(_ row: [String: String], store: PlannerStore, report: inout NotionImportReport, seen: inout [String: Int],
                                       aliases: [String: String?]) {
        let title = (row["Name"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, let laneCode = resolveLane(row["Course"] ?? "", aliases: aliases) else { report.skipped += 1; return }
        let due = parseDate(row["Date"] ?? "")
        let kind = kindFor(row["Type"] ?? "")
        let status = statusFor(row["Status"] ?? "")

        // Same graded item already on the term map: update it instead of duplicating.
        if kind.isGraded, let due, let match = store.allItems().first(where: {
            $0.source == "termmap" && $0.kind.isGraded && $0.lane?.code == laneCode
                && ($0.due.map { abs($0.timeIntervalSince(due.date)) < 86_400 } ?? false)
        }) {
            advance(match, to: status)
            if match.notes.isEmpty { match.notes = row["Notes"] ?? "" }
            report.updated += 1
            return
        }

        upsert(title: title, laneCode: laneCode, store: store, report: &report, seen: &seen) { item in
            item.kind = kind
            item.weight = row["Weight"] ?? ""
            item.notes = row["Notes"] ?? ""
            item.due = due?.date; item.dueHasTime = due?.hasTime ?? false
            item.scope = .day
            advance(item, to: status)
        }
    }

    @MainActor
    private static func importTodo(_ row: [String: String], store: PlannerStore, report: inout NotionImportReport, seen: inout [String: Int], today: Date,
                                   aliases: [String: String?]) {
        let title = (row["Task name"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { report.skipped += 1; return }
        let due = parseDate(row["Due date"] ?? "")
        upsert(title: title, laneCode: CourseCode.normalize(title).flatMap { resolveLane($0, aliases: aliases) }, store: store, report: &report, seen: &seen) { item in
            item.kind = .task
            // Undated Notion to-dos land in this week's checklist.
            item.due = due?.date ?? Calendar.current.startOfDay(for: today); item.dueHasTime = due?.hasTime ?? false
            item.scope = due == nil ? .week : .day
            advance(item, to: statusFor(row["Status"] ?? ""))
        }
    }

    @MainActor
    private static func upsert(title: String, laneCode: String?, store: PlannerStore,
                               report: inout NotionImportReport, seen: inout [String: Int], apply: (Item) -> Void) {
        let base = "\(title.lowercased())|\(laneCode ?? "")"
        let n = seen[base, default: 0]
        seen[base] = n + 1
        let keyText = n == 0 ? base : "\(base)|\(n)"
        let key = "notion:" + SHA256.hash(data: Data(keyText.utf8)).map { String(format: "%02x", $0) }.joined()
        var created = false
        store.upsert(externalId: key, source: "notion", make: { created = true; return Item(title: title) }) { item in
            if created {
                item.title = title
                item.lane = laneCode.flatMap(store.lane(code:))
                apply(item)
                return
            }
            // Re-import: the user's edits win. Status only moves forward; empty fields get filled; nothing else changes.
            let old = (item.title, item.lane, item.kind, item.weight, item.notes, item.due, item.dueHasTime,
                       item.blockStart, item.blockMinutes, item.scope)
            apply(item)
            item.title = old.0
            item.lane = old.1 ?? laneCode.flatMap(store.lane(code:))
            item.kind = old.2
            if !old.3.isEmpty { item.weight = old.3 }
            if !old.4.isEmpty { item.notes = old.4 }
            (item.due, item.dueHasTime, item.blockStart, item.blockMinutes, item.scope) = (old.5, old.6, old.7, old.8, old.9)
        }
        if created { report.created += 1 } else { report.updated += 1 }
    }

    /// "MATH 137 Calculus…" course pages: their body becomes the lane's rules.
    @MainActor
    private static func importCoursePage(_ url: URL, store: PlannerStore) {
        guard let text = try? String(contentsOf: url, encoding: .utf8),
              let line = text.split(separator: "\n").first(where: { $0.hasPrefix("Course Code:") }),
              let code = CourseCode.normalize(String(line.dropFirst("Course Code:".count))),
              let lane = store.lane(code: code) else { return }
        let body = text.components(separatedBy: "\n")
            .drop { !$0.hasPrefix("## ") }
            .joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty, !lane.rules.contains(body) else { return }
        lane.rules = lane.rules.isEmpty ? body : lane.rules + "\n\n" + body
    }

    // MARK: Mapping helpers

    /// Prefer Notion's "_all.csv" (every row) over the per-view CSV of the same database.
    static func preferredCSVs(_ files: [URL]) -> [URL] {
        let csvs = files.filter { $0.pathExtension == "csv" }
        let alls = Set(csvs.filter { $0.lastPathComponent.hasSuffix("_all.csv") }
            .map { $0.lastPathComponent.replacingOccurrences(of: "_all.csv", with: ".csv") })
        return csvs.filter { !alls.contains($0.lastPathComponent) }
    }

    static func resolveLane(_ raw: String, aliases: [String: String?] = [:]) -> String? {
        guard let code = CourseCode.normalize(raw) else { return nil }
        if let alias = aliases[code] { return alias }
        return code
    }

    static func kindFor(_ type: String) -> ItemKind {
        switch type {
        case "Assignment", "Project": .assignment
        case "Quiz": .quiz
        case "Midterm": .midterm
        case "Final Exam": .final
        default: .task
        }
    }

    static func statusFor(_ s: String) -> Status {
        switch s { case "Done": .done; case "In progress": .doing; default: .todo }
    }

    static func advance(_ item: Item, to status: Status) {
        let rank: [Status: Int] = [.todo: 0, .doing: 1, .done: 2]
        if rank[status]! > rank[item.status]! { item.status = status }
    }

    /// ISO-8601 (UTC or offset, converted to local), or Notion's "November 30, 2026 5:30 PM" / "November 30, 2026".
    /// A range ("A → B") uses its start.
    static func parseDate(_ raw: String) -> (date: Date, hasTime: Bool)? {
        let s = raw.components(separatedBy: "→")[0].trimmingCharacters(in: .whitespaces)
        guard !s.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        if let date = iso.date(from: s) { return (date, true) }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        for (pattern, hasTime) in [("MMMM d, yyyy h:mm a", true), ("MMMM d, yyyy", false),
                                   ("yyyy-MM-dd'T'HH:mm", true), ("yyyy-MM-dd", false)] {
            f.dateFormat = pattern
            if let date = f.date(from: s) { return (date, hasTime) }
        }
        return nil
    }
}

public enum AllDayConverter {
    /// All-day events used as day to-dos ("CS135 A09 Q1,2" on Sat) become day tasks.
    public static func tasks(from events: [CalEvent], knownLanes: Set<String>) -> [QuickAddResult] {
        events.compactMap { e in
            guard e.isAllDay, let code = e.courseCode, knownLanes.contains(code) else { return nil }
            return QuickAddResult(title: e.title, laneCode: code, due: Calendar.current.startOfDay(for: e.start),
                                  dueHasTime: false, blockMinutes: nil, scope: .day, priority: 0)
        }
    }
}
