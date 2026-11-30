import Foundation

public enum ToolMode: Sendable { case apply, propose }

/// A change an AI wants to make, held until Sean approves it.
public struct ProposedChange: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let tool: String
    public let args: Data
    public let summary: String
}

public enum ToolOutcome: Sendable {
    case result(Data)
    case proposed(ProposedChange)
}

public enum ToolError: Error, Equatable, LocalizedError {
    case unknownTool(String)
    case invalidArgument(String, String)
    case notFound(String)

    public var errorDescription: String? {
        switch self {
        case .unknownTool(let n): "There is no tool called \(n)."
        case .invalidArgument(let a, let why): "Argument \"\(a)\": \(why)"
        case .notFound(let what): "Not found: \(what)."
        }
    }
}

/// The planner tools every AI uses: Apple Intelligence in-app, and Claude/Codex/ChatGPT over MCP.
/// Reads always run. Writes run in `.apply` mode, or come back as a `ProposedChange` in `.propose` mode.
@MainActor public final class AssistantTools {
    let store: PlannerStore
    let classes: ClassProvider
    let now: () -> Date

    public init(store: PlannerStore, classes: ClassProvider, now: @escaping () -> Date = Date.init) {
        self.store = store; self.classes = classes; self.now = now
    }

    static let writeTools: Set<String> = ["create_item", "update_item", "complete_item", "schedule_block"]

    public func specs() -> [[String: Any]] {
        func spec(_ name: String, _ description: String, _ props: [String: [String: Any]], _ required: [String]) -> [String: Any] {
            ["name": name, "description": description,
             "inputSchema": ["type": "object", "properties": props, "required": required]]
        }
        let date: [String: Any] = ["type": "string", "description": "Local date YYYY-MM-DD"]
        let dateTime: [String: Any] = ["type": "string", "description": "Local date YYYY-MM-DD or date-time YYYY-MM-DDTHH:MM"]
        let id: [String: Any] = ["type": "string", "description": "Item id from list_items or get_day"]
        return [
            spec("get_day", "The user's classes, timed blocks, day tasks and graded work for one day.", ["date": date], ["date"]),
            spec("list_events", "Apple Calendar events between two dates (inclusive, up to 180 days): classes, tests, club and personal events, with their calendar. Optional query matches titles, like \"MTHEL\" or \"midterm\".",
                 ["from": date, "to": date, "query": ["type": "string", "description": "Words to find in event titles"]], ["from", "to"]),
            spec("list_items", "Tasks and graded items due between two dates (inclusive), optionally for one course like \"MATH 101\".",
                 ["from": date, "to": date, "lane": ["type": "string"]], ["from", "to"]),
            spec("get_course", "A course's meeting times, grade weights, rules, and upcoming graded items.", ["code": ["type": "string"]], ["code"]),
            spec("create_item", "Add a task. Without a due date it goes on today's to-dos.",
                 ["title": ["type": "string"], "lane": ["type": "string"], "due": dateTime,
                  "scope": ["type": "string", "enum": Scope.allCases.map(\.rawValue)],
                  "kind": ["type": "string", "enum": ItemKind.allCases.map(\.rawValue)]], ["title"]),
            spec("update_item", "Change an item's title, due date, status or notes.",
                 ["id": id, "title": ["type": "string"], "due": dateTime,
                  "status": ["type": "string", "enum": Status.allCases.map(\.rawValue)], "notes": ["type": "string"]], ["id"]),
            spec("complete_item", "Tick an item off.", ["id": id], ["id"]),
            spec("schedule_block", "Block time for an item on the calendar grid.",
                 ["id": id, "start": dateTime, "minutes": ["type": "integer", "minimum": 15, "maximum": 480]], ["id", "start", "minutes"]),
            spec("find_free_time", "Free stretches of at least `minutes` on a day, between 8 am and 9 pm, around classes and blocks.",
                 ["date": date, "minutes": ["type": "integer", "minimum": 15, "maximum": 480]], ["date", "minutes"]),
        ]
    }

    public func call(_ name: String, arguments: Data, mode: ToolMode) async throws -> ToolOutcome {
        guard specs().contains(where: { $0["name"] as? String == name }) else { throw ToolError.unknownTool(name) }
        let a = try Args(arguments)
        if mode == .propose && Self.writeTools.contains(name) {
            return .proposed(ProposedChange(id: UUID(), tool: name, args: arguments, summary: try summary(name, a)))
        }
        return .result(try JSON.encode(try await run(name, a)))
    }

    public func apply(_ change: ProposedChange) async throws -> Data {
        let a = try Args(change.args)
        return try JSON.encode(try await run(change.tool, a))
    }

    // MARK: Tools

    private func run(_ name: String, _ a: Args) async throws -> Any {
        switch name {
        case "get_day":
            let day = try a.date("date")
            let interval = Calendar.current.dateInterval(of: .day, for: day)!
            let events = await classes.events(in: interval)
            return [
                "date": JSON.day(day),
                "classes": events.filter { !$0.isAllDay && $0.classKind != .other }.map(JSON.event),
                "otherEvents": events.filter { !$0.isAllDay && $0.classKind == .other }.map(JSON.event),
                "tasks": store.dayList(day).map(JSON.item),
                "graded": store.graded(in: interval).map(JSON.item),
                "blocks": store.items(blockedIn: interval).map(JSON.item),
            ]
        case "list_events":
            let from = Calendar.current.startOfDay(for: try a.date("from"))
            let to = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: try a.date("to")))!
            guard from < to else { throw ToolError.invalidArgument("to", "Must be on or after \"from\".") }
            guard to.timeIntervalSince(from) <= 181 * 86_400 else { throw ToolError.invalidArgument("to", "At most 180 days at a time.") }
            // Spaces ignored, so "MTHEL 298" finds "MTHEL298 - SEM 003".
            let squash = { (t: String) in t.lowercased().filter { !$0.isWhitespace } }
            let q = a.string("query").map(squash) ?? ""
            return await classes.events(in: DateInterval(start: from, end: to))
                .filter { q.isEmpty || squash($0.title).contains(q) }
                .sorted { $0.start < $1.start }
                .map(JSON.eventDetail)
        case "list_items":
            let from = Calendar.current.startOfDay(for: try a.date("from"))
            let to = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: try a.date("to")))!
            guard from < to else { throw ToolError.invalidArgument("to", "Must be on or after \"from\".") }
            let lane = a.string("lane").map { CourseCode.normalize($0) ?? $0 }
            return store.items(dueIn: DateInterval(start: from, end: to))
                .filter { $0.kind != .section && (lane == nil || $0.lane?.code == lane) }
                .map(JSON.item)
        case "get_course":
            let code = try a.required("code")
            guard let lane = store.lane(code: CourseCode.normalize(code) ?? code) else { throw ToolError.notFound("course \(code)") }
            return [
                "code": lane.code, "name": lane.name, "meeting": lane.meeting, "rules": lane.rules,
                "grades": lane.grades.map { ["name": $0.name, "percent": $0.percent] },
                "upcoming": store.comingUp(from: now(), limit: 20).filter { $0.lane == lane }.map(JSON.item),
            ]
        case "create_item":
            let title = try a.required("title")
            let due = try a.optionalDateTime("due")
            let r = QuickAddResult(title: title, laneCode: a.string("lane").map { CourseCode.normalize($0) ?? $0 },
                                   due: due?.date, dueHasTime: due?.hasTime ?? false, blockMinutes: nil,
                                   scope: try a.enumValue("scope", Scope.self) ?? .day, priority: 0)
            let item = store.addTask(r)
            if let kind = try a.enumValue("kind", ItemKind.self) { item.kind = kind }
            try store.save()
            return JSON.item(item)
        case "update_item":
            let item = try find(a)
            if let title = a.string("title") { item.title = title }
            if let due = try a.optionalDateTime("due") { item.due = due.date; item.dueHasTime = due.hasTime }
            if let status = try a.enumValue("status", Status.self) { item.status = status; item.completedAt = status == .done ? Date() : nil }
            if let notes = a.string("notes") { item.notes = notes }
            try store.save()
            return JSON.item(item)
        case "complete_item":
            let item = try find(a)
            item.setDone(true)
            try store.save()
            return JSON.item(item)
        case "schedule_block":
            let item = try find(a)
            store.schedule(id: item.id, start: try a.dateTime("start").date, minutes: try a.minutes())
            try store.save()
            return JSON.item(item)
        case "find_free_time":
            let day = try a.date("date")
            let interval = Calendar.current.dateInterval(of: .day, for: day)!
            var busy = await classes.events(in: interval).filter { !$0.isAllDay }.map { DateInterval(start: $0.start, end: $0.end) }
            busy += store.items(blockedIn: interval).map { DateInterval(start: $0.blockStart!, duration: TimeInterval($0.blockMinutes * 60)) }
            return FreeTime.slots(day: day, busy: busy, minutes: try a.minutes())
                .map { ["start": JSON.dateTime($0.start), "end": JSON.dateTime($0.end)] }
        default:
            throw ToolError.unknownTool(name)
        }
    }

    private func find(_ a: Args) throws -> Item {
        let raw = try a.required("id")
        guard let id = UUID(uuidString: raw), let item = store.item(id: id) else { throw ToolError.notFound("item \(raw)") }
        return item
    }

    private func summary(_ name: String, _ a: Args) throws -> String {
        switch name {
        case "create_item":
            let title = try a.required("title")
            if let due = try a.optionalDateTime("due") { return "Add \"\(title)\" on \(TimeCopy.format(due.date, "EEE MMM d"))" }
            return "Add \"\(title)\" to today's to-dos"
        case "update_item":
            // Spell out every change so approving never hides an overwrite.
            var changes: [String] = []
            if let t = a.string("title") { changes.append("title to \"\(t)\"") }
            if let due = try a.optionalDateTime("due") {
                changes.append("due \(TimeCopy.format(due.date, "EEE MMM d"))\(due.hasTime ? " " + TimeCopy.time(due.date) : "")")
            }
            if let st = try a.enumValue("status", Status.self) { changes.append("status \(st.rawValue)") }
            if a.string("notes") != nil { changes.append("notes replaced") }
            return "Update \"\(try find(a).title)\"" + (changes.isEmpty ? "" : ": " + changes.joined(separator: ", "))
        case "complete_item": return "Tick off \"\(try find(a).title)\""
        case "schedule_block":
            let item = try find(a)
            let start = PlannerStore.snap(try a.dateTime("start").date)
            let end = start.addingTimeInterval(TimeInterval(PlannerStore.snapMinutes(try a.minutes()) * 60))
            return "Block \(TimeCopy.shortDay(start)) \(TimeCopy.time(start)) to \(TimeCopy.time(end)) for \(item.title)"
        default: return name
        }
    }
}

/// Validated access to a tool's JSON arguments.
struct Args {
    let raw: [String: Any]

    init(_ data: Data) throws {
        if data.isEmpty { raw = [:]; return }
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ToolError.invalidArgument("arguments", "Send a JSON object.")
        }
        raw = o
    }

    func string(_ key: String) -> String? {
        (raw[key] as? String).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap { $0.isEmpty ? nil : $0 }
    }

    func required(_ key: String) throws -> String {
        guard let s = string(key) else { throw ToolError.invalidArgument(key, "Required.") }
        guard s.count <= 500 else { throw ToolError.invalidArgument(key, "Too long (500 characters at most).") }
        return s
    }

    func date(_ key: String) throws -> Date {
        guard let s = string(key), let parsed = SeedImporter.localDate(s), !parsed.hasTime else {
            throw ToolError.invalidArgument(key, "Use YYYY-MM-DD, like 2026-11-30.")
        }
        return parsed.date
    }

    func dateTime(_ key: String) throws -> (date: Date, hasTime: Bool) {
        guard let s = string(key), let parsed = SeedImporter.localDate(s) else {
            throw ToolError.invalidArgument(key, "Use YYYY-MM-DD or YYYY-MM-DDTHH:MM, like 2026-11-30T14:00.")
        }
        return parsed
    }

    func optionalDateTime(_ key: String) throws -> (date: Date, hasTime: Bool)? {
        raw[key] == nil ? nil : try dateTime(key)
    }

    func minutes() throws -> Int {
        guard let m = (raw["minutes"] as? NSNumber)?.intValue, (15...480).contains(m) else {
            throw ToolError.invalidArgument("minutes", "A whole number from 15 to 480.")
        }
        return m
    }

    func enumValue<E: RawRepresentable>(_ key: String, _: E.Type) throws -> E? where E.RawValue == String {
        guard let s = string(key) else { return nil }
        guard let v = E(rawValue: s) else { throw ToolError.invalidArgument(key, "Unknown value \"\(s)\".") }
        return v
    }
}

enum JSON {
    static func encode(_ value: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
    }
    static func day(_ d: Date) -> String { TimeCopy.format(d, "yyyy-MM-dd") }
    static func dateTime(_ d: Date) -> String { TimeCopy.format(d, "yyyy-MM-dd'T'HH:mm") }

    static func item(_ i: Item) -> [String: Any] {
        var o: [String: Any] = ["id": i.id.uuidString, "title": i.title, "kind": i.kind.rawValue,
                                "status": i.status.rawValue, "scope": i.scope.rawValue]
        if let lane = i.lane?.code { o["lane"] = lane }
        if !i.code.isEmpty { o["code"] = i.code }
        if !i.weight.isEmpty { o["weight"] = i.weight }
        if !i.coverage.isEmpty { o["coverage"] = i.coverage }
        if let due = i.due { o["due"] = i.dueHasTime ? dateTime(due) : day(due) }
        if let b = i.blockStart { o["blockStart"] = dateTime(b); o["blockMinutes"] = i.blockMinutes }
        if !i.notes.isEmpty { o["notes"] = String(i.notes.prefix(400)) }
        return o
    }

    static func event(_ e: CalEvent) -> [String: Any] {
        ["title": e.displayTitle, "start": dateTime(e.start), "end": dateTime(e.end)]
    }

    static func eventDetail(_ e: CalEvent) -> [String: Any] {
        var o: [String: Any] = ["title": e.title, "start": e.isAllDay ? day(e.start) : dateTime(e.start),
                                "end": e.isAllDay ? day(e.end) : dateTime(e.end), "allDay": e.isAllDay, "calendar": e.calendarName]
        if let code = e.courseCode { o["course"] = code }
        if let c = e.component { o["type"] = c }
        return o
    }
}
