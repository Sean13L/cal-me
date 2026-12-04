import SwiftUI
import CalMeCore

/// ⌘K, Woday-style: find anything (to-dos, events, notes, courses, habits), run a command (a leading ">" lists only
/// commands), make a to-do from what you typed, or ask AI. ↑↓ pick a row, Return runs it, Tab shows a to-do's actions.
struct CommandPalette: View {
    @Environment(AppModel.self) private var model
    @AppStorage("recentSearches") private var recentStore = ""
    @State private var query = ""
    @State private var selection = 0
    @State private var actionsFor: Item?
    @State private var events: [CalEvent] = []
    @FocusState private var focused: Bool

    struct Row: Identifiable {
        let id: String
        let icon: String
        let title: String
        var detail = ""
        /// What Return does, shown in the badge at the end of the field.
        var verb = "Open"
        /// Set for to-dos, which have Tab actions.
        var item: Item? = nil
        let run: () -> Void
    }
    struct Section: Identifiable { let title: String?; let rows: [Row]; var id: String { title ?? rows.first?.id ?? "" } }
    struct Command { let title, icon, keywords: String; let run: () -> Void }

    var body: some View {
        let _ = model.revision
        let input = PaletteInput(query)
        let sections = actionsFor.map { [Section(title: "Actions for “\($0.title)”", rows: actions(for: $0))] } ?? sections(for: input)
        let rows = sections.flatMap(\.rows)
        let sel: Int? = rows.isEmpty ? nil : max(0, min(selection, rows.count - 1))
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Ink.muted)
                TextField("Search, > for commands, or add a to-do", text: $query)
                    .textFieldStyle(.plain).font(.body(16)).focused($focused)
                    .onSubmit { if let sel { run(rows[sel], input: input) } }
                    .onKeyPress(.downArrow) { if let sel { selection = min(sel + 1, rows.count - 1) }; return .handled }
                    .onKeyPress(.upArrow) { if let sel { selection = max(sel - 1, 0) }; return .handled }
                    .onKeyPress(.tab) {
                        guard actionsFor == nil, let sel, let item = rows[sel].item else { return .ignored }
                        actionsFor = item; selection = 0
                        return .handled
                    }
                    .onKeyPress(.escape) {
                        // In actions, Esc backs out; otherwise it falls through and MainWindow closes ⌘K.
                        guard actionsFor != nil else { return .ignored }
                        actionsFor = nil; selection = 0
                        return .handled
                    }
                if let sel {
                    Text("\(rows[sel].verb) ↩").font(.body(11, bold: true)).foregroundStyle(Ink.accent)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill(Ink.accent.opacity(0.15)))
                        .accessibilityLabel("Return will \(rows[sel].verb)")
                }
            }
            .padding(14)
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(sections) { section in
                            if let title = section.title {
                                Text(title).font(.body(11, bold: true)).foregroundStyle(Ink.muted).lineLimit(1)
                                    .padding(.horizontal, 8).padding(.top, 8).padding(.bottom, 2)
                                    .accessibilityAddTraits(.isHeader)
                            }
                            ForEach(section.rows) { row in
                                rowView(row, selected: sel.map { rows[$0].id == row.id } ?? false, input: input).id(row.id)
                            }
                        }
                        if rows.isEmpty {
                            Text("No commands match.").font(.body(13)).foregroundStyle(Ink.muted).padding(8)
                        }
                    }
                    .padding(8)
                }
                .onChange(of: sel) { if let sel { proxy.scrollTo(rows[sel].id) } }
            }
            Divider()
            Text(actionsFor == nil ? "↑↓ pick  ·  ↩ run  ·  Tab: actions on a to-do  ·  > commands only" : "↑↓ pick  ·  ↩ run  ·  Esc: back to results")
                .font(.body(11)).foregroundStyle(Ink.muted).padding(.horizontal, 14).padding(.vertical, 7)
        }
        .frame(width: 560)
        .onAppear { focused = true }
        .onChange(of: query) { selection = 0; actionsFor = nil }
        .task {
            let now = Date()
            events = await model.classes.events(in: DateInterval(start: now.addingTimeInterval(-7 * 86_400), end: now.addingTimeInterval(60 * 86_400)))
        }
    }

    // MARK: What to show

    private func sections(for input: PaletteInput) -> [Section] {
        let cmds = commands().filter { PaletteInput.matches(input.text, title: $0.title, keywords: $0.keywords) }.map(commandRow)
        if input.commandsOnly { return [Section(title: "Commands", rows: cmds)] }
        if input.text.isEmpty { return emptyState() }
        let found = results(input.text)
        let create = Row(id: "create", icon: "plus.circle", title: "Create to-do: \(input.text)",
                         detail: "Reads dates, times and course codes", verb: "Create") { create(input.text) }
        let ask = Row(id: "ask", icon: "sparkles", title: "Ask AI: \(input.text)", detail: "Reads your planner and calendar", verb: "Ask AI") {
            dismiss(); model.ask(input.text)
        }
        // Return does the most likely thing: a question asks, a match opens, anything else becomes a to-do.
        let first = input.isQuestion ? [ask] : found.isEmpty ? [create] : []
        let last = input.isQuestion ? [create] : found.isEmpty ? [ask] : [create, ask]
        var out: [Section] = []
        if !first.isEmpty { out.append(Section(title: nil, rows: first)) }
        if !found.isEmpty { out.append(Section(title: "Results", rows: found)) }
        if !cmds.isEmpty { out.append(Section(title: "Commands", rows: Array(cmds.prefix(5)))) }
        out.append(Section(title: nil, rows: last))
        return out
    }

    private func emptyState() -> [Section] {
        let now = Date()
        let recent = recentSearches.map { q in
            Row(id: "recent:\(q)", icon: "clock.arrow.circlepath", title: q, verb: "Search") {
                query = q; focused = true  // a click takes focus from the field; give it back so typing and ↑↓ still work
            }
        }
        let today = model.store.dayList(now).filter { !$0.isDone }.prefix(5).map { itemRow($0, group: "today") }
        let graded = model.store.comingUp(from: now, limit: 3).map { itemRow($0, group: "graded") }
        let next = events.filter { $0.end >= now }.prefix(3).map { eventRow($0, group: "next") }
        let notes = model.store.allNotes().prefix(3).map { noteRow($0, group: "notes") }
        let suggested = commands().filter { ["New To-do", "New Note", "Go to Calendar"].contains($0.title) }.map(commandRow)
        return [Section(title: "Recent searches", rows: recent), Section(title: "Today", rows: Array(today)),
                Section(title: "Graded coming up", rows: graded), Section(title: "Next on your calendar", rows: Array(next)),
                Section(title: "Recent notes", rows: Array(notes)), Section(title: "Suggested", rows: suggested)]
            .filter { !$0.rows.isEmpty }
    }

    private func results(_ text: String) -> [Row] {
        let planner: [Row] = model.store.search(text).map { hit in
            switch hit {
            case .item(let i): itemRow(i, group: "hit")
            case .note(let n): noteRow(n, group: "hit")
            case .lane(let l): Row(id: "lane:\(l.persistentModelID.hashValue)", icon: "book.closed", title: l.code, detail: l.name) { dismiss(); model.openCourse = l }
            case .habit(let h): Row(id: "habit:\(h.id)", icon: "repeat", title: h.title, detail: "Habit") { dismiss(); model.page = .today }
            }
        }
        let match: (String) -> Bool = { $0.range(of: text, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
        let cal = events.filter { match($0.displayTitle) || match($0.calendarName) }.prefix(6).map { eventRow($0, group: "hit") }
        return planner + cal
    }

    // MARK: Rows

    private func itemRow(_ i: Item, group: String) -> Row {
        Row(id: "\(group):item:\(i.id)", icon: i.kind.isGraded ? "exclamationmark.circle" : "checkmark.circle", title: i.title,
            detail: [i.lane?.code, i.due.map { TimeCopy.format($0, "EEE MMM d") }].compactMap { $0 }.joined(separator: ", "),
            item: i) { dismiss(); model.inspecting = i }
    }

    private func noteRow(_ n: Note, group: String) -> Row {
        Row(id: "\(group):note:\(n.id)", icon: "note.text", title: n.title.isEmpty ? "Untitled note" : n.title, detail: "Note") {
            dismiss(); model.selectedNote = n; model.page = .notes
        }
    }

    private func eventRow(_ e: CalEvent, group: String) -> Row {
        let when = TimeCopy.format(e.start, "EEE MMM d") + (e.isAllDay ? "" : ", " + TimeCopy.time(e.start))
        // A repeating event's occurrences share one EventKit id, so the start makes each row unique.
        return Row(id: "\(group):event:\(e.id)@\(e.start.timeIntervalSince1970)", icon: "calendar", title: e.displayTitle, detail: when) {
            dismiss(); model.openCalendar(.day, at: e.start); model.selectedEventID = "ev:\(e.id)"; model.selectedTimes = (e.start, e.end)
        }
    }

    private func commandRow(_ c: Command) -> Row { Row(id: "cmd:\(c.title)", icon: c.icon, title: c.title, verb: "Run", run: c.run) }

    private func actions(for item: Item) -> [Row] {
        let cal = Calendar.current
        let tomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: Date()))!
        return [
            Row(id: "act:open", icon: "arrow.up.forward.square", title: "Open") { dismiss(); model.inspecting = item },
            Row(id: "act:done", icon: item.isDone ? "circle" : "checkmark.circle", title: item.isDone ? "Mark as Not Done" : "Mark as Done", verb: "Run") {
                if !item.isDone { Haptics.tick() }
                item.setDone(!item.isDone); model.changed(); dismiss()
            },
            Row(id: "act:today", icon: "sun.max", title: "Move to Today", verb: "Run") { model.store.moveToDay([item], day: Date()); model.changed(); dismiss() },
            Row(id: "act:tomorrow", icon: "sunrise", title: "Move to Tomorrow", verb: "Run") { model.store.moveToDay([item], day: tomorrow); model.changed(); dismiss() },
            Row(id: "act:trash", icon: "trash", title: "Move to Trash", detail: "Restore it from the Trash page", verb: "Run") { dismiss(); model.delete(item) },
        ]
    }

    private func commands() -> [Command] {
        func go(_ action: @escaping () -> Void) -> () -> Void { { dismiss(); action() } }
        func appearance(_ mode: String) -> () -> Void { go { UserDefaults.standard.set(mode, forKey: "appearance"); AppModel.applyAppearance() } }
        var list: [Command] = [
            Command(title: "New To-do", icon: "plus.circle", keywords: "add create task", run: go { model.newTodo() }),
            Command(title: "New Note", icon: "note.text.badge.plus", keywords: "add create write", run: go {
                model.selectedNote = model.store.addNote(title: ""); model.page = .notes; model.changed()
            }),
            Command(title: "Ask AI", icon: "sparkles", keywords: "assistant chat plan", run: go { model.page = .assistant }),
            Command(title: "Calendar: Day", icon: "calendar.day.timeline.left", keywords: "view", run: go { model.openCalendar(.day) }),
            Command(title: "Calendar: Week", icon: "calendar", keywords: "view", run: go { model.openCalendar(.week) }),
            Command(title: "Calendar: Month", icon: "calendar", keywords: "view", run: go { model.openCalendar(.month) }),
            Command(title: "Refresh Calendar", icon: "arrow.clockwise", keywords: "sync reload apple events", run: go { Task { await model.reloadClasses() } }),
            Command(title: "Appearance: Light", icon: "sun.max", keywords: "theme mode", run: appearance("light")),
            Command(title: "Appearance: Dark", icon: "moon", keywords: "theme mode", run: appearance("dark")),
            Command(title: "Appearance: Match System", icon: "circle.lefthalf.filled", keywords: "theme mode auto", run: appearance("system")),
            Command(title: model.sidebarHidden ? "Show Sidebar" : "Hide Sidebar", icon: "sidebar.left", keywords: "toggle", run: go { model.sidebarHidden.toggle() }),
        ]
        list += AppModel.Page.destinations.map { p in Command(title: "Go to \(p.rawValue)", icon: p.icon, keywords: "open page", run: go { model.page = p }) }
        // One per Settings section; the page scrolls to it.
        list += ["Appearance", "General", "Calendars", "AI apps", "Data"].map { s in
            Command(title: "Settings: \(s)", icon: "gearshape", keywords: "preferences", run: go { model.settingsFocus = s; model.page = .settings })
        }
        return list
    }

    // MARK: Running

    private var recentSearches: [String] { recentStore.split(separator: "\n").map(String.init) }

    private func run(_ row: Row, input: PaletteInput) {
        // Remember searches that found something to open; not to-dos made, commands or questions.
        if row.verb == "Open", actionsFor == nil, !input.commandsOnly, !input.text.isEmpty {
            recentStore = PaletteInput.pushRecent(input.text, into: recentSearches).joined(separator: "\n")
        }
        row.run()
    }

    private func rowView(_ row: Row, selected: Bool, input: PaletteInput) -> some View {
        Button { run(row, input: input) } label: {
            HStack(spacing: 10) {
                Image(systemName: row.icon).frame(width: 18).foregroundStyle(selected ? Ink.accent : Ink.muted)
                Text(row.title).font(.body(14)).lineLimit(1)
                Spacer()
                Text(row.detail).font(.body(12)).foregroundStyle(Ink.muted).lineLimit(1)
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 6).fill(selected ? Ink.accent.opacity(0.15) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 6)).hoverHighlight(6)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func dismiss() { model.showingPalette = false }

    private func create(_ text: String) {
        model.lastError = nil
        _ = model.quickAdd(text)
        dismiss()
    }
}

/// Menu-bar quick add: works while CalMe is in the background.
struct MenuBarPanel: View {
    @Environment(AppModel.self) private var model
    @State private var text = ""
    @State private var confirmation = ""

    var body: some View {
        let _ = model.revision
        VStack(alignment: .leading, spacing: 8) {
            TextField("Add a to-do, like CS101 A1 Q1 tue 2pm", text: $text)
                .textFieldStyle(.roundedBorder)
                .onSubmit { confirmation = model.quickAdd(text); text = "" }
            if !confirmation.isEmpty { Text(confirmation).font(.body(11)).foregroundStyle(Ink.muted) }
            Text("Today").font(.body(12, bold: true))
            let todos = model.store.dayList(Date())
            if todos.isEmpty { Text("Nothing yet.").font(.body(12)).foregroundStyle(Ink.muted) }
            ForEach(todos) { CheckRow(item: $0, size: 13) }
            if let next = model.store.comingUp(from: Date(), limit: 1).first {
                Text("Next graded: \(next.lane?.code ?? "") \(next.shortTitle)").font(.body(12)).foregroundStyle(Ink.red)
            }
            Divider()
            Button("Open CalMe") { NSApp.activate(ignoringOtherApps: true) }
        }
        .padding(12)
        .frame(width: 300)
    }
}
