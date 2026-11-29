import Foundation
import Observation
import SwiftData
import CalMeCore

/// App-wide state: the store, the class source, and what the window is showing.
@MainActor @Observable final class AppModel {
    enum Tab: String, CaseIterable, Identifiable { case today = "Today", week = "Week", month = "Month", term = "Term"; var id: Self { self } }

    let container: ModelContainer
    let store: PlannerStore
    let classes: CalendarSource
    /// Reopens on the last tab used.
    var selectedTab: Tab = Tab(rawValue: UserDefaults.standard.string(forKey: "selectedTab") ?? "") ?? .week {
        didSet { UserDefaults.standard.set(selectedTab.rawValue, forKey: "selectedTab") }
    }
    var anchorDate = Date()
    var railFolded = false
    var showingAI = false
    var showingSettings = false
    /// The day the rail's checklist follows (click a day heading to pick it).
    var selectedDay = Date()
    /// An Apple Calendar event being added or edited.
    var eventDraft: EventDraft?
    /// The add form, open for a kind of thing.
    var adding: AddKind?
    /// Bumped by ⌘N; the top bar focuses quick add when it changes.
    var quickAddFocusRequest = 0
    var inspecting: Item?
    var openCourse: Lane?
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
        case .today: return Calendar.current.dateInterval(of: .day, for: anchorDate)!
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
        let unit: Calendar.Component = switch selectedTab {
        case .today: .day
        case .week, .term: .weekOfYear
        case .month: .month
        }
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
