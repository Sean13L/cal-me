import Foundation
import Observation
import SwiftUI
import SwiftData
import CalMeCore

/// App-wide state: the store, the class source, and what the window is showing.
@MainActor @Observable final class AppModel {
    /// Sidebar pages. Everything opens here, in the window; nothing drops down as a sheet.
    enum Page: String, CaseIterable, Identifiable {
        case today = "Today", calendar = "Calendar", term = "Term map", tasks = "Tasks", notes = "Notes"
        case folder = "Folder", courses = "Courses & terms", assistant = "Ask AI", settings = "Settings"
        var id: Self { self }
        /// Pages you can go to directly (a folder page needs a folder).
        static var destinations: [Page] { allCases.filter { $0 != .folder } }
        var icon: String {
            switch self {
            case .today: "sun.max"; case .calendar: "calendar"; case .term: "square.grid.3x3"
            case .tasks: "checklist"; case .notes: "note.text"; case .folder: "folder"; case .courses: "graduationcap"
            case .assistant: "sparkles"; case .settings: "gearshape"
            }
        }
    }
    /// Calendar modes.
    enum Tab: String, CaseIterable, Identifiable { case day = "Day", week = "Week", month = "Month"; var id: Self { self } }

    let container: ModelContainer
    let store: PlannerStore
    let classes: CalendarSource
    /// Reopens on the last page and calendar mode used.
    var page: Page = Page.destinations.first { $0.rawValue == UserDefaults.standard.string(forKey: "page") } ?? .today {
        // A folder page isn't restored (the folder itself isn't remembered), so it isn't saved either.
        didSet { if page != .folder { UserDefaults.standard.set(page.rawValue, forKey: "page") } }
    }
    var selectedTab: Tab = Tab(rawValue: UserDefaults.standard.string(forKey: "selectedTab") ?? "") ?? .week {
        didSet { UserDefaults.standard.set(selectedTab.rawValue, forKey: "selectedTab") }
    }
    var showingPalette = false
    var selectedNote: Note?
    var anchorDate = Date()
    var railFolded = false
    /// The day the rail's checklist follows (click a day heading to pick it).
    var selectedDay = Date()
    /// An Apple Calendar event being added or edited.
    var eventDraft: EventDraft?
    /// The selected block on the grid ("ev:<id>" or "block:<uuid>"); Delete removes it.
    var selectedEventID: String?
    /// Something that went wrong, shown in the header until dismissed.
    var lastError: String?
    /// Bumped by ⌘N and the top bar's +; Today opens a new to-do line when it changes.
    var newTodoRequest = 0
    var inspecting: Item?
    /// The course or folder whose page is showing.
    var openCourse: Lane? {
        didSet { page = openCourse == nil ? (page == .folder ? .today : page) : .folder }
    }
    var calendarAccess: CalendarSource.Access = .unknown
    var isLoadingClasses = false
    /// Events for the visible range, deduplicated.
    private(set) var events: [CalEvent] = []
    /// Bumped on every data change so views re-read the store.
    var revision = 0
    /// Changes an AI proposed in CalMe's own panel, waiting for Apply or Dismiss.
    var pendingProposals: [ProposedChange] = []
    /// Why external AI clients can't connect, if they can't (shown in Settings › Data).
    var mcpError: String?
    private var socketHost: SocketHost?
    let tools: AssistantTools

    init(container: ModelContainer) {
        self.container = container
        self.store = PlannerStore(context: container.mainContext)
        self.classes = CalendarSource()
        self.tools = AssistantTools(store: store, classes: classes)
        if store.terms().isEmpty { try? SeedImporter.importBundledSeed(into: store) }
        store.ensureDefaultLanes()
        try? store.save()
        let host = SocketHost { [unowned self] in
            MCPHandler(tools: self.tools, mode: .apply,
                       onPropose: { self.pendingProposals.append($0) },
                       onWrite: { self.revision += 1 })
        }
        mcpError = host.start()
        socketHost = host
    }

    var term: Term? { store.currentTerm(now: anchorDate) }

    var visibleInterval: DateInterval {
        switch selectedTab {
        case .day: return Calendar.current.dateInterval(of: .day, for: anchorDate)!
        case .month: return Calendar.current.dateInterval(of: .month, for: anchorDate)!
        default: return store.weekInterval(of: anchorDate)
        }
    }

    func reloadClasses() async {
        isLoadingClasses = true
        defer { isLoadingClasses = false }
        if calendarAccess != .granted { calendarAccess = await classes.requestAccess() }
        let week = store.weekInterval(of: anchorDate)
        let month = Calendar.current.dateInterval(of: .month, for: anchorDate)!
        events = await classes.events(in: week.union(month))
    }

    /// Settings › Auto-move: unfinished day items from the past week roll onto today by themselves.
    func applyAutoMove() {
        guard UserDefaults.standard.bool(forKey: "autoMove") else { return }
        let now = Date()
        store.moveToDay(store.rolloverCandidates(today: now), day: now)
        changed()
    }

    /// Previous / next day, week or month for the current tab (weeks in Term).
    func step(_ direction: Int) {
        let mode: Calendar.Component = switch selectedTab {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        }
        let unit = page == .term ? Calendar.Component.weekOfYear : mode
        anchorDate = Calendar.current.date(byAdding: unit, value: direction, to: anchorDate)!
    }

    /// Quick add: parse one line and create the item. Returns a short confirmation.
    func quickAdd(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return "" }
        let r = QuickAddParser.parse(trimmed, now: Date(), knownLanes: Set(store.allLanes().map(\.code)))
        let item = store.addTask(r)
        changed()
        if let due = item.due {
            return "Added to \(TimeCopy.format(due, "EEE MMM d"))\(item.blockStart != nil ? ", blocked at \(TimeCopy.time(due))" : "")"
        }
        return "Added to today's to-dos"
    }

    /// A new to-do line on Today.
    func newTodo() {
        page = .today
        newTodoRequest += 1
    }

    /// Adds what was typed on an inline + line. A course code in the text ("MATH137 …") files it in that course.
    /// Assessments open their details right away so the date and weight can be set there.
    @discardableResult
    func add(_ text: String, _ kind: AddKind) -> Item {
        let cal = Calendar.current
        let item = Item(title: text)
        store.insert(item)
        item.lane = CourseCode.normalize(text).flatMap(store.lane(code:))
        switch kind {
        case .todo(let day, let lane):
            item.due = day.map { cal.startOfDay(for: $0) }; item.scope = .day
            if let lane { item.lane = lane }
        case .weekly(let day):
            item.due = cal.startOfDay(for: day); item.scope = .week
        case .assessment(let lane):
            let lower = text.lowercased()
            item.kind = [ItemKind.quiz, .midterm, .final, .test].first { lower.contains($0.rawValue) } ?? .assignment
            item.scope = .day
            if let lane { item.lane = lane }
            inspecting = item
        case .section(let lane, let week):
            item.kind = .section; item.week = week; item.scope = .week; item.lane = lane
            item.due = term?.calendar.weekInterval(week).start
        }
        changed()
        return item
    }

    /// A new folder (a list like "Applications" or "Gym"), opened on its page.
    func addFolder(_ name: String) {
        let palette = ["#7FB7A4", "#C9A98F", "#A9B4C9", "#D8A7B1", "#B7A6D9", "#9FC5D9"]
        let lane = Lane(kind: .personal, code: name, name: name, colorHex: palette[store.allLanes().count % palette.count])
        store.insert(lane)
        changed()
        openCourse = lane
    }

    /// Course colour; otherwise the event's Apple Calendar colour; graded work with no course is red.
    func color(for b: BoardBlock) -> Color {
        if let hex = b.laneCode.flatMap({ store.lane(code: $0)?.colorHex }) { return Color(hex: hex) }
        if b.kind == .graded { return Ink.red }
        if b.id.hasPrefix("ev:"), let e = events.first(where: { $0.id == String(b.id.dropFirst(3)) }),
           let hex = classes.colorHex(calendarTitle: e.calendarName) { return Color(hex: hex) }
        return Color(hex: "#A9B4C9")
    }

    /// Delete key: removes the selected event (from Apple Calendar) or the selected time block.
    func deleteSelection() {
        guard let sel = selectedEventID else { return }
        if sel.hasPrefix("ev:") {
            let id = String(sel.dropFirst(3))
            guard classes.canEdit(id: id) else { return }
            do { try classes.delete(id: id) } catch { lastError = error.localizedDescription }
            Task { await reloadClasses() }
        } else if sel.hasPrefix("block:"), let id = UUID(uuidString: String(sel.dropFirst(6))) {
            store.unschedule(id: id)
            changed()
        }
        selectedEventID = nil
    }

    /// Deletes an item (and its subtasks); ⌘Z brings it back.
    func delete(_ item: Item) {
        if inspecting == item { inspecting = nil }
        store.context.delete(item)
        changed()
    }

    func changed() {
        try? store.save()
        revision += 1
    }
}

private extension DateInterval {
    func union(_ other: DateInterval) -> DateInterval {
        DateInterval(start: min(start, other.start), end: max(end, other.end))
    }
}
