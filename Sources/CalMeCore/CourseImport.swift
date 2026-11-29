import Foundation
import SwiftData

/// A course found in Apple Calendar class events ("MATH137 - LEC 005"), with when it meets.
public struct DetectedCourse: Equatable, Sendable {
    public var code: String
    public var meeting: String
}

public enum CourseDetector {
    /// Groups class events by course code and summarises the weekly pattern:
    /// "Lecture Mon Wed Fri 10:30 am · Tutorial Thu 11:30 am".
    public static func detect(_ events: [CalEvent], calendar: Calendar = .current) -> [DetectedCourse] {
        let classes = events.filter { !$0.isAllDay && $0.classKind != .other && $0.courseCode != nil }
        let byCode = Dictionary(grouping: classes) { $0.courseCode! }
        return byCode.keys.sorted().map { code in
            // Lectures first, then the rest in the order the components first appear.
            let components = byCode[code]!.sorted { $0.start < $1.start }.compactMap(\.component)
                .reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
                .sorted { ($0 == "lecture" ? 0 : 1) < ($1 == "lecture" ? 0 : 1) }
            let parts: [String] = components.compactMap { component in
                let label = component.prefix(1).uppercased() + component.dropFirst()
                let events = byCode[code]!.filter { $0.component == component }
                guard !events.isEmpty else { return nil }
                // time → weekdays it happens on, so different sections at different times stay separate
                var days: [String: Set<Int>] = [:]
                var firstAt: [String: Date] = [:]
                for e in events {
                    let t = TimeCopy.time(e.start)
                    days[t, default: []].insert(calendar.component(.weekday, from: e.start))
                    firstAt[t] = min(firstAt[t] ?? e.start, e.start)
                }
                let slots = days.keys.sorted { calendar.component(.hour, from: firstAt[$0]!) * 60 + calendar.component(.minute, from: firstAt[$0]!)
                    < calendar.component(.hour, from: firstAt[$1]!) * 60 + calendar.component(.minute, from: firstAt[$1]!) }
                    .map { t in days[t]!.sorted().map { calendar.shortWeekdaySymbols[$0 - 1] }.joined(separator: " ") + " " + t }
                return label + " " + slots.joined(separator: ", ")
            }
            return DetectedCourse(code: code, meeting: parts.joined(separator: " · "))
        }
    }
}

/// What an AI read out of a syllabus or course outline.
public struct ImportedCourse: Codable, Equatable, Sendable {
    public struct Assessment: Codable, Equatable, Sendable {
        public var title: String
        public var kind: String?
        /// "YYYY-MM-DD" or "YYYY-MM-DD HH:MM", local time.
        public var due: String?
        public var weight: String?
    }
    public struct Weight: Codable, Equatable, Sendable {
        public var name: String
        public var percent: Int
    }
    public var code: String
    public var name: String?
    public var meeting: String?
    public var weights: [Weight]?
    public var rules: String?
    public var assessments: [Assessment]?
}

public enum SyllabusImport {
    /// The instructions sent with the syllabus text. The reply must be JSON only.
    public static let instructions = """
    Read the course outline below and reply with JSON only, no prose and no code fences: an array with one object per course:
    [{"code": "MATH 137", "name": "Calculus 1", "meeting": "Lectures Mon Wed Fri 10:30 am, MC 2066",
      "weights": [{"name": "Assignments", "percent": 20}],
      "rules": "short policies worth remembering (missed work, late penalties, AI use)",
      "assessments": [{"title": "Quiz 1", "kind": "quiz", "due": "2027-01-20 17:30", "weight": "2%"}]}]
    kind is one of assignment, quiz, test, midterm, final. due is local time, "YYYY-MM-DD" or "YYYY-MM-DD HH:MM"; leave it out when the outline gives no date.
    Only include what the outline actually says. Do not use any tools.
    """

    /// Pulls the JSON out of a model's reply (tolerates code fences or a sentence around it).
    public static func parse(_ reply: String) throws -> [ImportedCourse] {
        guard let start = reply.firstIndex(where: { $0 == "[" || $0 == "{" }),
              let end = reply.lastIndex(where: { $0 == "]" || $0 == "}" }), start < end else {
            throw ImportError.noJSON
        }
        let data = Data(reply[start...end].utf8)
        if reply[start] == "{" { return [try JSONDecoder().decode(ImportedCourse.self, from: data)] }
        return try JSONDecoder().decode([ImportedCourse].self, from: data)
    }

    /// Adds (or updates) the course in `term` with its weights, rules and assessments. Running it again updates
    /// the same assessments instead of adding copies. Returns the course.
    @MainActor @discardableResult
    public static func apply(_ c: ImportedCourse, term: Term, store: PlannerStore, colorHex: String) -> Lane {
        let code = CourseCode.normalize(c.code) ?? c.code.trimmingCharacters(in: .whitespaces)
        let lane = term.lanes.first { $0.kind == .course && $0.code.caseInsensitiveCompare(code) == .orderedSame }
            ?? { let l = Lane(kind: .course, code: code, name: code, colorHex: colorHex, term: term); store.insert(l); return l }()
        if let name = c.name, !name.isEmpty { lane.name = name }
        if let meeting = c.meeting, !meeting.isEmpty { lane.meeting = meeting }
        if let weights = c.weights, !weights.isEmpty { lane.grades = weights.map { GradePart(name: $0.name, percent: $0.percent) } }
        if let rules = c.rules, !rules.isEmpty { lane.rules = rules }
        for a in c.assessments ?? [] where !a.title.isEmpty {
            store.upsert(externalId: "ai:\(code):\(a.title.lowercased())", source: "ai", make: { Item(title: a.title) }) { item in
                item.lane = lane
                item.kind = ItemKind(rawValue: a.kind?.lowercased() ?? "") ?? .assignment
                if item.kind == .task || item.kind == .section { item.kind = .assignment }
                item.weight = a.weight ?? item.weight
                item.scope = .day
                if let due = a.due.flatMap(date) { item.due = due; item.dueHasTime = a.due!.count > 10 }
            }
        }
        return lane
    }

    static func date(_ s: String) -> Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = s.count > 10 ? "yyyy-MM-dd HH:mm" : "yyyy-MM-dd"
        return f.date(from: s.replacingOccurrences(of: "T", with: " "))
    }

    public enum ImportError: LocalizedError {
        case noJSON
        public var errorDescription: String? { "The AI didn't return course details. Try again, or paste less text." }
    }
}
