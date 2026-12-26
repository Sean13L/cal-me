import Foundation
import Observation
import SwiftUI
import SwiftData
import CalMeCore

/// App-wide state: the store, the class source, and what the window is showing.
@MainActor @Observable final class AppModel {
    /// Sidebar pages. Everything opens here, in the window; nothing drops down as a sheet.
    enum Page: String, CaseIterable, Identifiable {
        case today = "Today", upcoming = "Upcoming", calendar = "Calendar", term = "Term map", tasks = "Tasks", goals = "Goals", notes = "Notes"
        case folder = "Folder", courses = "Courses & terms", review = "Monthly review", assistant = "Ask AI", settings = "Settings", trash = "Trash"
        var id: Self { self }
        /// Pages you can go to directly (a folder page needs a folder).
        static var destinations: [Page] { allCases.filter { $0 != .folder } }
        var icon: String {
            switch self {
            case .today: "sun.max"; case .calendar: "calendar"; case .term: "square.grid.3x3"
            case .tasks: "checklist"; case .goals: "target"; case .notes: "note.text"; case .folder: "folder"; case .courses: "graduationcap"
            case .assistant: "sparkles"; case .settings: "gearshape"
            case .upcoming: "calendar.day.timeline.left"; case .review: "chart.bar"; case .trash: "trash"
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
    /// `-showPalette YES` opens ⌘K at launch (for screenshots and scripts).
    var showingPalette = UserDefaults.standard.bool(forKey: "showPalette")
    var selectedNote: Note?
    var anchorDate = Date()
    /// The first day in view while the Week or Day strip scrolls (the title follows it); nil off the calendar.
    var scrolledDay: Date?
    var railFolded = false
    /// Set by keyboard navigation (⌘[ ⌘] ⌘T): the calendar jumps instead of gliding.
    @ObservationIgnored var instantNav = false
    /// The left sidebar, hidden with ⌃⌘S or the toolbar button; remembered between launches.
    var sidebarHidden = UserDefaults.standard.bool(forKey: "sidebarHidden") {
        didSet { UserDefaults.standard.set(sidebarHidden, forKey: "sidebarHidden") }
    }
    /// The day the rail's checklist follows (click a day heading to pick it).
    var selectedDay = Date()
    /// Tasks whose subtasks are folded away in the week lists (Today and the side panel share it).
    var foldedTasks: Set<UUID> = []
    /// The day the Today page plans (the strip and ‹ › change it); follows the clock past midnight.
    var todayDay = Date()
    /// An Apple Calendar event being added or edited.
    var eventDraft: EventDraft? { didSet { if oldValue?.id != eventDraft?.id { draftMarks.show(eventDraft?.id) } } }
    /// Which existing event's popover is open, per event: a block watches only its own (see Marks).
    let draftMarks = Marks()
    /// What ⌘C / ⌘X (or the right-click menu) took from the grid: an event's details or a task's block.
    struct Clip { var event: EventDraft?; var taskID: UUID?; var start: Date; var minutes: Int; var cut = false }
    var clipboard: Clip?
    /// Set to open a task's details with the subtask field ready to type in ("Add Subtasks…").
    var focusSubtasks = false
    /// The tasks whose "Block Time…" chooser is open, shown beside the row it was asked from.
    var blocking: [Item] = []
    /// The task row being dragged, so the calendar can draw where it would land (its title and length).
    @ObservationIgnored var dragging: Item?

    /// Breaks a task down: its details open on the subtask field.
    func addSubtasks(to item: Item) {
        inspecting = item
        focusSubtasks = true
    }
    /// The selected block's own times: a repeating event's stored dates are its first occurrence, not this one.
    @ObservationIgnored var selectedTimes: (start: Date, end: Date)?
    /// The half hour the pointer last rested on in the grid: where Paste puts things.
    @ObservationIgnored var pasteSpot: Date?
    /// The selected block on the grid ("ev:<id>" or "block:<uuid>"); Delete removes it.
    var selectedEventID: String? { didSet { if oldValue != selectedEventID { selectedMarks.show(selectedEventID) } } }
    let selectedMarks = Marks()
    /// Something that went wrong, shown in the header until dismissed.
    var lastError: String?
    /// A newer CalMe on GitHub, shown as a banner until downloaded, skipped or dismissed.
    var availableUpdate: AppRelease?
    /// The answer to Check for Updates when there's nothing to offer ("You're up to date", "Couldn't check").
    var updateNote: String?

    /// This build's version; nil when run outside the app bundle (swift run), which never checks.
    static var appVersion: String? { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String }

    /// Asks GitHub for the latest release. Automatic checks run at most once a day, stay silent on failure and
    /// respect Skip This Version; Check for Updates… always runs and always answers.
    /// GitHub sees only this request (the Mac's IP and "CalMe" as the client), nothing from the planner.
    func checkForUpdate(userInitiated: Bool = false) async {
        guard let current = Self.appVersion else { return }
        let defaults = UserDefaults.standard
        if !userInitiated, let last = defaults.object(forKey: "lastUpdateCheck") as? Date, Date().timeIntervalSince(last) < 86_400 { return }
        var request = URLRequest(url: UpdateCheck.latestReleaseURL, timeoutInterval: 10)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("CalMe", forHTTPHeaderField: "User-Agent")  // GitHub requires one; nothing identifying
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            defaults.set(Date(), forKey: "lastUpdateCheck")
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let release = status == 200 ? UpdateCheck.newer(than: current, json: data) : nil
            if let release, userInitiated || defaults.string(forKey: "skippedVersion") != release.version {
                availableUpdate = release; updateNote = nil
            } else if userInitiated {
                updateNote = status == 404 ? "No CalMe releases are published yet." : status == 200
                    ? "You're up to date (CalMe \(current))." : "Couldn't check for updates (GitHub answered \(status))."
            }
        } catch {
            if userInitiated { updateNote = "Couldn't check for updates: \(error.localizedDescription)" }
        }
    }
    /// Bumped by ⌘N and the top bar's +; Today opens a new to-do line when it changes.
    var newTodoRequest = 0
    var inspecting: Item? { didSet { if oldValue != inspecting { markRows() } } }
    /// Tasks shift-clicked together; the row menu then acts on all of them.
    var picked: Set<Item> = [] { didSet { if oldValue != picked { markRows() } } }
    /// Rows drawn highlighted (inspected or picked), per row.
    let rowMarks = Marks()
    private func markRows() { rowMarks.show(Set(picked.map(\.id.uuidString) + [inspecting?.id.uuidString].compactMap { $0 })) }
    /// The tasks a row's menu should act on: every picked task if this one is among them, else just this one.
    func targets(for item: Item) -> [Item] { picked.contains(item) ? Array(picked) : [item] }
    /// The course or folder whose page is showing.
    var openCourse: Lane? {
        didSet { page = openCourse == nil ? (page == .folder ? .today : page) : .folder }
    }
    var calendarAccess: CalendarSource.Access = .unknown
    /// Events for the visible range, deduplicated.
    private(set) var events: [CalEvent] = []
    /// Bumped on every data change so views re-read the store.
    var revision = 0
    /// Bumped on each Apple Calendar read, so pages with their own event fetch refetch even when the count is unchanged.
    var eventsLoaded = 0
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
        // A fresh install starts empty (Today shows setup); the sample term is in Settings › Data.
        store.ensureDefaultLanes()
        // Before palettes every colour came from the pastels (now "Soft"); move them to the saturated default once.
        if UserDefaults.standard.string(forKey: "lanePalette") == nil {
            for lane in store.allLanes() where lane.colorHex == "#B8C4D6" { lane.colorHex = "#3D8BFF" } // the old Personal default
            recolorLanes(from: .named("soft"), to: .named(LanePalette.defaultID))
        }
        try? store.save()
        let host = SocketHost { [unowned self] in
            MCPHandler(tools: self.tools, mode: .apply,
                       onPropose: { self.pendingProposals.append($0) },
                       onWrite: { self.revision += 1 })
        }
        store.purgeTrash()
        mcpError = host.start()
        socketHost = host
        Self.applyAppearance()
        // `-openCourse "MATH 137"` opens a course page at launch (used for screenshots and scripts).
        if let code = UserDefaults.standard.string(forKey: "openCourse") { openCourse = store.lane(code: code) }
        // macOS keeps a text field focused when you click empty space; Notes, Things and Finder end the edit.
        // So any click outside the focused field ends it (an inline + line then keeps what was typed).
        NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
            if let window = event.window, let editor = window.firstResponder as? NSTextView {
                let field = editor.isFieldEditor ? (editor.delegate as? NSView) : editor
                if let field, !field.bounds.contains(field.convert(event.locationInWindow, from: nil)) {
                    window.makeFirstResponder(nil)
                }
            }
            // A plain click anywhere drops the shift-picked tasks (a click on a task then picks just that one).
            if event.modifierFlags.isDisjoint(with: [.shift, .command]) { MainActor.assumeIsolated { self.picked = [] } }
            return event
        }
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { MainActor.assumeIsolated { self.picked = [] } } // Esc
            return event
        }
    }

    /// The term the term map shows: one picked there, else the one running now.
    var pickedTerm: Term?
    var term: Term? { pickedTerm.flatMap { $0.isDeleted ? nil : $0 } ?? store.currentTerm(now: Date()) }

    var visibleInterval: DateInterval {
        switch selectedTab {
        case .day: return Calendar.current.dateInterval(of: .day, for: anchorDate)!
        case .month: return Calendar.current.dateInterval(of: .month, for: anchorDate)!
        default: return store.weekInterval(of: anchorDate)
        }
    }

    func reloadClasses() async {
        if calendarAccess != .granted { calendarAccess = await classes.requestAccess(); syncBlocks() } // once at launch
        let week = store.weekInterval(of: anchorDate)
        let month = Calendar.current.dateInterval(of: .month, for: anchorDate)!
        // A week either side too, so the page sliding in during a swipe already has its events.
        let around = DateInterval(start: week.start.addingTimeInterval(-7 * 86_400), end: week.end.addingTimeInterval(7 * 86_400))
        events = await classes.events(in: around.union(month))
        eventsLoaded += 1
        eventCalendar = Dictionary(events.map { ($0.id, $0.calendarName) }, uniquingKeysWith: { a, _ in a })
        calendarColors = [:] // calendar colours can change in Calendar.app; re-read after each load
    }

    /// Bumped on each hour boundary: views with hour-level copy ("Good evening", the evening review) read it.
    /// Kept apart from `revision` so time passing doesn't refetch events or drop the store caches.
    var hour = 0
    @ObservationIgnored private var clock: Timer?
    /// One timer, at the next o'clock only (midnight is one), re-armed each time; wake and activation catch up between.
    func clockTick() {
        hour += 1
        dayChanged()
        clock?.invalidate()
        let next = Calendar.current.nextDate(after: Date(), matching: DateComponents(minute: 0, second: 0), matchingPolicy: .nextTime) ?? Date().addingTimeInterval(3600)
        let t = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.clockTick() } }
        t.tolerance = 5 // lets macOS batch the wake-up with others
        RunLoop.main.add(t, forMode: .common) // .common: still fires while scrolling or dragging
        clock = t
    }

    @ObservationIgnored private var eventReload: Task<Void, Never>?
    /// Apple Calendar changed (here, on the iPhone, a synced account): re-read the visible events. Debounced, as changes come in bursts.
    func scheduleEventReload() {
        eventReload?.cancel()
        eventReload = Task { try? await Task.sleep(for: .seconds(1)); if !Task.isCancelled { await reloadClasses() } }
    }

    @ObservationIgnored private var lastDay = Date()
    /// Past midnight (or woken after it): redraw everything that says "today", bring a calendar and checklist
    /// that were on yesterday along to today, and roll leftovers over. Cheap no-op on the same day.
    func dayChanged() {
        let now = Date(), cal = Calendar.current
        guard !cal.isDate(now, inSameDayAs: lastDay) else { return }
        if cal.isDate(anchorDate, inSameDayAs: lastDay) { anchorDate = now }
        if cal.isDate(selectedDay, inSameDayAs: lastDay) { selectedDay = now }
        if cal.isDate(todayDay, inSameDayAs: lastDay) { todayDay = now }
        lastDay = now
        revision += 1
        store.purgeTrash()
        applyAutoMove()
    }

    /// Settings › Auto-move: unfinished day items from the past week roll onto today by themselves.
    func applyAutoMove() {
        guard UserDefaults.standard.bool(forKey: "autoMove") else { return }
        let now = Date()
        store.moveToDay(store.rolloverCandidates(today: now), day: now)
        changed()
    }

    /// Previous / next day, week or month for the calendar.
    func step(_ direction: Int) {
        let mode: Calendar.Component = switch selectedTab {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        }
        anchorDate = Calendar.current.date(byAdding: mode, value: direction, to: anchorDate)!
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

    /// A question to send as soon as the Ask AI page opens ("Plan my day", "Ask about MATH 137", ⌘K).
    var pendingAsk: String?
    /// The Settings section to scroll to when Settings opens ("AI apps" from Ask AI).
    var settingsFocus: String? = UserDefaults.standard.string(forKey: "settingsFocus")

    func ask(_ prompt: String) {
        pendingAsk = prompt
        page = .assistant
    }

    /// For AIs without tools (Gemini, Ollama): the next two weeks of calendar, today's and tomorrow's plan,
    /// and graded work for the next month, as JSON. Read-only.
    func planSnapshot() async -> String {
        let cal = Calendar.current
        let f = { (d: Date) in TimeCopy.format(d, "yyyy-MM-dd") }
        let today = Date()
        let inTwoWeeks = cal.date(byAdding: .day, value: 14, to: today)!, inAMonth = cal.date(byAdding: .day, value: 30, to: today)!
        var parts: [String] = []
        for (label, name, args) in [("today", "get_day", #"{"date":"\#(f(today))"}"#),
                                    ("tomorrow", "get_day", #"{"date":"\#(f(cal.date(byAdding: .day, value: 1, to: today)!))"}"#),
                                    ("calendar_next_14_days", "list_events", #"{"from":"\#(f(today))","to":"\#(f(inTwoWeeks))"}"#),
                                    ("due_next_30_days", "list_items", #"{"from":"\#(f(today))","to":"\#(f(inAMonth))"}"#)] {
            if case .result(let data)? = try? await tools.call(name, arguments: Data(args.utf8), mode: .propose) {
                parts.append("\"\(label)\": " + String(decoding: data, as: UTF8.self))
            }
        }
        return "{" + parts.joined(separator: ", ") + "}"
    }

    /// The Tasks page's folder filter ("" = all), so a course page can open Tasks already filtered.
    var tasksFilter = ""

    /// Whether today is among the `count` days starting at the anchor.
    func showsToday(_ count: Int) -> Bool {
        let start = Calendar.current.startOfDay(for: anchorDate)
        return (0..<count).contains { Calendar.current.isDateInToday(Calendar.current.date(byAdding: .day, value: $0, to: start)!) }
            || (count == 7 && store.weekInterval(of: anchorDate).contains(Date()))
    }

    /// Calendar in a mode, at a date (today by default).
    func openCalendar(_ tab: Tab, at date: Date = Date()) {
        selectedTab = tab
        anchorDate = date
        selectedDay = date
        page = .calendar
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

    /// A new course in the term the term map shows, opened on its page to fill in. Returns false with no term.
    @discardableResult
    func addCourse(_ text: String) -> Bool {
        guard let term else { return false }
        let code = CourseCode.normalize(text) ?? text
        let lane = Lane(kind: .course, code: code, name: code, colorHex: Self.palette[store.allLanes().count % Self.palette.count], term: term)
        store.insert(lane)
        changed()
        openCourse = lane
        return true
    }

    /// A new term starting the Sunday after the last one ends (or this week), opened for its dates.
    func addTerm(_ name: String) {
        let last = store.terms().filter { !$0.archived }.max { $0.start < $1.start }
        let start = last.map { $0.calendar.weekInterval($0.examWeek).end } ?? store.weekInterval(of: Date()).start
        let t = Term(name: name, start: start, readingWeek: 6, examWeek: 13)
        store.context.insert(t)
        changed()
    }

    /// Finds the term's courses in Apple Calendar class events (and their meeting times), and turns all-day
    /// course events into to-dos. Safe to run again. Returns a one-line result.
    func importFromCalendar(into term: Term) async -> String {
        if calendarAccess != .granted { calendarAccess = await classes.requestAccess() }
        guard calendarAccess == .granted else { return "CalMe can't read your calendars yet. Allow it in System Settings › Privacy & Security › Calendars." }
        let tc = term.calendar
        let range = DateInterval(start: tc.weekInterval(0).start, end: tc.weekInterval(tc.examWeek).end)
        let events = await classes.events(in: range)
        var added = 0
        let detected = CourseDetector.detect(events)
        for c in detected {
            if let lane = term.lanes.first(where: { $0.kind == .course && $0.code == c.code }) {
                if lane.meeting.isEmpty { lane.meeting = c.meeting }
            } else {
                store.insert(Lane(kind: .course, code: c.code, name: c.code, colorHex: Self.palette[store.allLanes().count % Self.palette.count],
                                  term: term, meeting: c.meeting))
                added += 1
            }
        }
        let codes = Set(store.allLanes().map(\.code))
        var todos = 0
        for e in events where e.isAllDay {
            if let t = AllDayConverter.tasks(from: [e], knownLanes: codes).first { store.addTask(t, externalId: "allday:\(e.id)"); todos += 1 }
        }
        changed()
        let found = detected.count
        if found == 0 && todos == 0 {
            return "No classes with course codes (like \"MATH101 - LEC 001\") between \(TimeCopy.format(range.start, "MMM d")) and \(TimeCopy.format(range.end, "MMM d"))."
        }
        return "Found \(found) course\(found == 1 ? "" : "s") (\(added) new)" + (todos > 0 ? ", and \(todos) all-day course events as to-dos." : ".")
    }

    /// The colours new courses and folders take, from the palette picked in Settings › Appearance.
    static var palette: [String] { LanePalette.named(UserDefaults.standard.string(forKey: "lanePalette")).colors }

    /// Switches palettes: lanes on a colour of the old one move to the same slot in the new one.
    func usePalette(_ id: String) {
        recolorLanes(from: .named(UserDefaults.standard.string(forKey: "lanePalette")), to: .named(id))
        changed()
    }

    private func recolorLanes(from old: LanePalette, to new: LanePalette) {
        for lane in store.allLanes() {
            if let hex = LanePalette.remap(lane.colorHex, from: old, to: new) { lane.colorHex = hex }
        }
        UserDefaults.standard.set(new.id, forKey: "lanePalette")
    }

    /// A new folder (a list like "Applications" or "Gym"), opened on its page.
    func addFolder(_ name: String) {
        let lane = Lane(kind: .personal, code: name, name: name, colorHex: Self.palette[store.allLanes().count % Self.palette.count])
        store.insert(lane)
        changed()
        openCourse = lane
    }

    /// Course colour; otherwise the event's Apple Calendar colour; graded work with no course is red.
    /// Every lookup is cached: this runs for each block on every calendar render, including mid-scroll.
    func color(for b: BoardBlock) -> Color {
        if let hex = b.laneCode.flatMap({ laneColor(code: $0) }) { return Color(hex: hex) }
        if b.kind == .graded { return Ink.red }
        if b.id.hasPrefix("ev:"), let name = eventCalendar[String(b.id.dropFirst(3))], let hex = calendarColor(name) { return Color(hex: hex) }
        return Color(hex: "#A9B4C9")
    }

    /// The same colour an event has on the calendar, for lists of events (the Today page's schedule).
    func color(for e: CalEvent) -> Color {
        let hex = e.courseCode.flatMap { laneColor(code: $0) } ?? calendarColor(e.calendarName)
        return hex.map { Color(hex: $0) } ?? Color(hex: "#A9B4C9")
    }

    // MARK: Caches for the calendar (rebuilt once per data change, never per frame)

    @ObservationIgnored private var laneColors: (revision: Int, map: [String: String])?
    @ObservationIgnored private var dayItems: (revision: Int, due: [Date: [Item]], blocked: [Date: [Item]])?
    @ObservationIgnored private var calendarColors: [String: String?] = [:]
    @ObservationIgnored private var eventCalendar: [String: String] = [:]

    private func laneColor(code: String) -> String? {
        if laneColors?.revision != revision {
            var map: [String: String] = [:]
            // Same preference as store.lane(code:): a course in a live term wins.
            for lane in store.allLanes().sorted(by: { ($0.term?.archived == false ? 1 : 0) < ($1.term?.archived == false ? 1 : 0) }) {
                map[lane.code.lowercased()] = lane.colorHex
            }
            laneColors = (revision, map)
        }
        return laneColors?.map[code.lowercased()]
    }

    private func calendarColor(_ name: String) -> String? {
        if let hit = calendarColors[name] { return hit }
        let hex = classes.colorHex(calendarTitle: name)
        calendarColors[name] = hex
        return hex
    }

    /// Items due on a day, as store.items(dueIn:) would return them, from one fetch per data change.
    func itemsDue(on day: Date) -> [Item] { dayIndex().due[Calendar.current.startOfDay(for: day)] ?? [] }
    /// Items time-blocked on a day, as store.items(blockedIn:) would return them.
    func itemsBlocked(on day: Date) -> [Item] { dayIndex().blocked[Calendar.current.startOfDay(for: day)] ?? [] }

    private func dayIndex() -> (due: [Date: [Item]], blocked: [Date: [Item]]) {
        if let c = dayItems, c.revision == revision { return (c.due, c.blocked) }
        let cal = Calendar.current
        let all = store.allItems()
        let due = Dictionary(grouping: all.filter { $0.due != nil }) { cal.startOfDay(for: $0.due!) }
            .mapValues { $0.sorted { ($0.due!, $0.sortIndex) < ($1.due!, $1.sortIndex) } }
        // A task with blocks on several days is listed under each of them, past midnight included.
        let days = { (b: TimeBlock) -> [Date] in
            var out: [Date] = [], day = cal.startOfDay(for: b.start)
            repeat { out.append(day); day = cal.date(byAdding: .day, value: 1, to: day)! } while day < b.end
            return out
        }
        let blocked = Dictionary(grouping: all.flatMap { i in Set(i.allBlocks.flatMap(days)).map { ($0, i) } }) { $0.0 }
            .mapValues { $0.map(\.1).sorted { $0.blockStart ?? .distantPast < $1.blockStart ?? .distantPast } }
        dayItems = (revision, due, blocked)
        return (due, blocked)
    }

    /// Settings › General › Appearance: "system", "light" or "dark".
    static func applyAppearance() {
        NSApplication.shared.appearance = switch UserDefaults.standard.string(forKey: "appearance") {
        case "light": NSAppearance(named: .aqua)
        case "dark": NSAppearance(named: .darkAqua)
        default: nil
        }
    }

    /// Delete / ⌘⌫: removes the selected calendar event or time block, else the selected item (⌘Z brings it back).
    func deleteSelection() {
        guard let sel = selectedEventID else {
            if !picked.isEmpty { Array(picked).forEach(delete); picked = [] }
            else if let item = inspecting { delete(item) }
            return
        }
        if sel.hasPrefix("ev:") {
            let id = String(sel.dropFirst(3))
            guard classes.canEdit(id: id) else { return }
            do { try classes.delete(id: id) } catch { lastError = error.localizedDescription }
            Task { await reloadClasses() }
        } else if let (id, block) = Self.blockRef(sel) {
            store.unschedule(id: id, block: block)
            changed()
        }
        selectedEventID = nil
    }

    /// An event's details at one occurrence's times, ready to save as a new, non-repeating event.
    func eventCopy(id: String, start: Date, end: Date) -> EventDraft? {
        guard var d = classes.draft(id: id) else { return nil }
        d.id = nil; d.formID = UUID(); d.repeats = .never
        d.start = start; d.end = end
        return d
    }

    func saveEvent(_ d: EventDraft) {
        do { try classes.save(d) } catch { lastError = "Couldn't save to Apple Calendar: \(error.localizedDescription)" }
        Task { await reloadClasses() }
    }

    /// ⌘C / ⌘X on the grid. Cutting an event deletes it; cutting a task takes its block off (Paste puts it back).
    /// Returns false when no block is selected, so the keys can fall through to text.
    @discardableResult
    func copySelection(cut: Bool = false) -> Bool {
        guard let sel = selectedEventID, let times = selectedTimes else { return false }
        let minutes = Int(times.end.timeIntervalSince(times.start) / 60)
        if sel.hasPrefix("ev:") {
            let id = String(sel.dropFirst(3))
            guard let d = eventCopy(id: id, start: times.start, end: times.end) else { return false }
            clipboard = Clip(event: d, start: times.start, minutes: minutes)
            if cut { deleteSelection() }
        } else if let (id, _) = Self.blockRef(sel) {
            clipboard = Clip(taskID: id, start: times.start, minutes: minutes, cut: cut)
            if cut { deleteSelection() }
        } else { return false }
        return true
    }

    /// ⌘V: the clipboard at `start`, or where the pointer last was on the grid, or its own time on the selected day.
    /// A task's block, cut or copied, lands there as a block of the same task (never a second copy of the task).
    func paste(at start: Date? = nil) {
        guard var clip = clipboard else { return }
        let cal = Calendar.current
        let at = start ?? pasteSpot ?? cal.date(bySettingHour: cal.component(.hour, from: clip.start),
                                                 minute: cal.component(.minute, from: clip.start), second: 0, of: selectedDay)!
        if var d = clip.event {
            d.start = at; d.end = at.addingTimeInterval(TimeInterval(clip.minutes * 60)); d.allDay = false; d.formID = UUID()
            saveEvent(d)
        } else if let id = clip.taskID, let original = store.item(id: id) {
            store.addBlock(to: original, start: at, minutes: clip.minutes)
            clip.cut = false // pasting again makes copies, as in Calendar
            clipboard = clip
            changed()
        }
    }

    /// "block:<task id>" or "block:<task id>#k" (a BoardBlock id): the task and which of its blocks.
    static func blockRef(_ sel: String) -> (UUID, Int)? {
        guard sel.hasPrefix("block:") else { return nil }
        let parts = sel.dropFirst(6).split(separator: "#")
        guard let id = parts.first.flatMap({ UUID(uuidString: String($0)) }) else { return nil }
        return (id, parts.count > 1 ? Int(parts[1]) ?? 0 : 0)
    }

    /// Moves an item (and its subtasks) to the Trash; restore it from the Trash page, or ⌘Z.
    func delete(_ item: Item) {
        if inspecting == item { inspecting = nil }
        picked.remove(item)
        store.trash([item])
        changed()
    }

    /// Deletes for good, skipping the Trash: a blank new task closed without a title.
    func discard(_ item: Item) {
        if inspecting == item { inspecting = nil }
        picked.remove(item)
        store.context.delete(item)
        changed()
    }

    func changed() {
        try? store.save()
        revision += 1
        reminders.schedule(after: 2) { await self.syncReminders() }
        scheduleBlockSync()
    }

    func scheduleBlockSync(forgetting: Bool = false) {
        if forgetting { syncedBlocks = [:] } // something changed in Apple Calendar: check each mirror again
        blockSync?.cancel()
        blockSync = Task { try? await Task.sleep(for: .seconds(2)); if !Task.isCancelled { syncBlocks() } }
    }

    @ObservationIgnored private var blockSync: Task<Void, Never>?
    /// What each block last looked like when written ("task id#k"), so a pass skips EventKit for blocks that haven't moved.
    @ObservationIgnored private var syncedBlocks: [String: String] = [:]
    /// Mirrors each of a task's time blocks into Apple Calendar as a "[Task] …" event; writes only what differs.
    /// A mirror no task block points at any more (a removed extra block, a trashed task) is deleted.
    func syncBlocks() {
        guard calendarAccess == .granted else { return }
        let calendar = classes.taskCalendar()
        let previous = classes.mirrorIDs.withLock { $0 }
        var live: Set<String> = []
        // The mirror ids it writes back are bookkeeping, not an edit: kept out of ⌘Z. (Not changed(): that would schedule another pass.)
        store.withoutUndo {
            for item in store.everyItem() {
                guard item.deletedAt == nil, !item.title.isEmpty, item.blockStart != nil else {
                    // Forgotten only once it's gone, so a failed delete is tried again next pass.
                    if let id = item.blockEventId, (try? classes.delete(id: id)) != nil {
                        item.blockEventId = nil; syncedBlocks["\(item.id)#0"] = nil
                    }
                    continue
                }
                let title = CalendarSource.taskMarker + item.title
                for (k, block) in item.allBlocks.enumerated() {
                    let key = "\(item.id)#\(k)"
                    let signature = "\(title)|\(block.start.timeIntervalSince1970)|\(block.end.timeIntervalSince1970)|\(block.eventId ?? "")"
                    var id = block.eventId
                    if syncedBlocks[key] != signature {
                        let old = block.eventId.flatMap { classes.draft(id: $0) }
                        if let old, old.title == title, old.start == block.start, old.end == block.end, old.calendarTitle == calendar {
                            syncedBlocks[key] = signature
                        } else {
                            do {
                                let saved = try classes.save(EventDraft(id: old?.id, title: title, start: block.start, end: block.end, calendarTitle: calendar))
                                if saved != block.eventId {
                                    if k == 0 { item.blockEventId = saved } else { item.extraBlocks[k - 1].eventId = saved }
                                }
                                id = saved
                                syncedBlocks[key] = "\(title)|\(block.start.timeIntervalSince1970)|\(block.end.timeIntervalSince1970)|\(saved)"
                            } catch { lastError = "Couldn't add a task block to Apple Calendar: \(error.localizedDescription)" }
                        }
                    }
                    if let id { live.insert(id) }
                }
            }
        }
        // shortcut: only mirrors seen since launch are compared, so one orphaned while the app was closed stays
        // (hidden in CalMe, in the CalMe Tasks calendar); keep a persisted list if that comes up.
        for orphan in previous.subtracting(live) { _ = try? classes.delete(id: orphan) }
        classes.mirrorIDs.withLock { $0 = live }
    }

    let reminders = RemindersSync()
    /// One Reminders pass; redraws only if it brought something in (so it doesn't schedule itself again).
    func syncReminders() async {
        if await reminders.sync(store) {
            try? store.save()
            revision += 1
        }
    }
}

private extension DateInterval {
    func union(_ other: DateInterval) -> DateInterval {
        DateInterval(start: min(start, other.start), end: max(end, other.end))
    }
}

