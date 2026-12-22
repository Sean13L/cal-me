import SwiftUI
import PDFKit
import CalMeCore

/// Today: one day page (to-dos, this week, and the day's note together), with the schedule, habits and what's graded next beside it.
struct TodayPage: View {
    @Environment(AppModel.self) private var model

    /// That day's calendar events; the shared list only covers the weeks around the calendar page.
    @State private var dayEvents: [CalEvent] = []

    var body: some View {
        let _ = (model.revision, model.hour) // hour: the evening review appears at 5 pm
        let now = model.todayDay // the day being planned; today unless picked on the strip
        let cal = Calendar.current
        let isToday = cal.isDateInToday(now)
        let interval = cal.dateInterval(of: .day, for: now)!
        let schedule = dayEvents.filter { !$0.isAllDay && interval.contains($0.start) }.sorted { $0.start < $1.start }
        let leftovers = isToday ? model.store.rolloverCandidates(today: now) : []
        let graded = model.store.graded(in: interval)
        let todos = model.store.dayList(now)
        let week = model.store.weekAhead(from: now) // the seven days from today, tasks and subtasks
        let note = model.store.dayNote(now)
        let toDay = { (i: Item) in model.store.moveToDay([i], day: now) }
        let toWeek = { (i: Item) in model.store.moveToWeek(i, weekOf: now) }

        ScrollView {
          VStack(alignment: .leading, spacing: 16) {
            TodayDayStrip()
            DaySummary(day: now, events: schedule.count,
                       habits: model.store.allHabits().filter { $0.weekdays.contains(cal.component(.weekday, from: now)) }.count,
                       graded: graded.filter { !$0.isDone }.count, todos: todos.filter { !$0.isDone }.count)
            if isToday && cal.component(.hour, from: Date()) >= 17 { EveningReview(day: now) }
            HabitStrip(day: now)
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 18) {
                    SetupSteps()
                    if !leftovers.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                sectionTitle("From earlier", color: Ink.accent)
                                Spacer()
                                Button("Move all to today") { model.store.moveToDay(leftovers, day: now); model.changed() }
                                    .buttonStyle(InkButtonStyle(primary: true))
                            }
                            ForEach(leftovers) { CheckRow(item: $0) }
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            sectionTitle("To-do") { model.tasksFilter = ""; model.page = .tasks }
                            Spacer()
                            Button {
                                model.ask("Plan today around my classes and events. Look at today's to-dos, this week's list and the graded work coming up, find my free time, and propose time blocks for what matters most. Keep it short.")
                            } label: { Label("Plan my day", systemImage: "sparkles") }
                            .buttonStyle(InkButtonStyle())
                            .help("Your AI reads today's calendar and to-dos and proposes time blocks for you to approve")
                        }
                        ForEach(graded) { CheckRow(item: $0) }
                        ForEach(todos) { item in
                            CheckRow(item: item).reorderDrop(item, in: todos, adopt: toDay)
                            let subs = item.liveChildren
                            ForEach(subs) { CheckRow(item: $0, size: 13).padding(.leading, 26).reorderDrop($0, in: subs) }
                        }
                        AddWithDetails(prompt: "Add a to-do", focusRequest: model.newTodoRequest) { model.add($0, .todo(day: now)) }
                    }
                    .listDrop(todos, adopt: toDay)
                    VStack(alignment: .leading, spacing: 2) {
                        sectionTitle("Week ahead") { model.page = .upcoming }
                        if week.isEmpty { Text("Nothing else planned this week.").font(.body(13)).foregroundStyle(Ink.muted).padding(.vertical, 2) }
                        ForEach(week, id: \.task.id) { TaskWithSubtasks(task: $0.task, subtasks: $0.subtasks) }
                        AddWithDetails(prompt: "Add something for this week") { model.add($0, .weekly(weekOf: now)) }
                    }
                    .listDrop(week.map(\.task), adopt: toWeek)
                    VStack(alignment: .leading, spacing: 4) {
                        sectionTitle("Notes")
                        TextEditor(text: Binding(get: { note.body }, set: { note.body = $0; note.updated = Date(); model.changed() }))
                            .font(.body(14)).scrollContentBackground(.hidden).frame(minHeight: 160)
                            .padding(.leading, -5) // the editor's own inset; this lines the text up under "Notes"
                            .overlay(alignment: .topLeading) {
                                if note.body.isEmpty {
                                    Text("Plans, reminders, how the day went.").font(.body(14)).foregroundStyle(Ink.muted)
                                        .padding(.leading, 5).allowsHitTesting(false)
                                }
                            }
                            .accessibilityLabel("Today's notes")
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .surface(12)
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Ink.line))

                VStack(spacing: 14) {
                    RailCard(title: "Schedule", open: { model.openCalendar(.day) }) {
                        if model.calendarAccess == .denied {
                            Text("Calendar access is off, so classes and events can't show here.").font(.body(13)).foregroundStyle(Ink.muted)
                            Button("Open Privacy Settings") {
                                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                            }
                            .buttonStyle(InkButtonStyle())
                        } else if schedule.isEmpty { Text("No classes or events today.").font(.body(13)).foregroundStyle(Ink.muted) }
                        ForEach(schedule) { e in
                            Button { model.openCalendar(.day, at: e.start) } label: {
                                HStack(spacing: 10) {
                                    Text("\(TimeCopy.time(e.start)) – \(TimeCopy.time(e.end))").font(.body(12)).foregroundStyle(Ink.muted)
                                        .frame(width: 104, alignment: .leading)
                                    RoundedRectangle(cornerRadius: 2).fill(model.color(for: e))
                                        .frame(width: 4, height: 18)
                                    Text(e.displayTitle).font(.body(13))
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 2).contentShape(Rectangle())
                            }
                            .buttonStyle(RowPressStyle(cornerRadius: 5)).hoverHighlight(5)
                            .accessibilityHint("Opens the calendar")
                        }
                    }
                    RailCard(title: "Coming up", open: { model.page = .term }) {
                        let coming = model.store.comingUp(from: now, limit: 5)
                        if coming.isEmpty { Text("No graded work coming up. Add assessments on a course page.").font(.body(13)).foregroundStyle(Ink.muted) }
                        VStack(spacing: 6) { ForEach(coming) { RedTicket(item: $0) } }
                    }
                }
                .frame(width: 340)
            }
          }
            .padding(20)
        }
        .task(id: "\(interval.start)-\(model.revision)-\(model.eventsLoaded)") {
            dayEvents = await model.classes.events(in: interval)
        }
    }

    @ViewBuilder private func sectionTitle(_ text: String, color: Color = Ink.fg, open: (() -> Void)? = nil) -> some View {
        if let open {
            LinkHeading(title: text, size: 15, color: color, action: open).padding(.bottom, 2)
        } else {
            Text(text).font(.body(15, bold: true)).foregroundStyle(color).accessibilityAddTraits(.isHeader).padding(.bottom, 2)
        }
    }
}

/// First run: three steps to a working planner, shown at the top of Today until done or skipped.
private struct SetupSteps: View {
    @Environment(AppModel.self) private var model
    @AppStorage("setupSkipped") private var skipped = false

    var body: some View {
        let hasTerm = model.term != nil
        let hasCourse = model.store.allLanes().contains { $0.kind == .course }
        let calendar = model.calendarAccess == .granted
        if !skipped && !(hasTerm && hasCourse) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Set up CalMe").font(.body(15, bold: true)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Skip for now") { withAnimation(Motion.standard) { skipped = true } }.buttonStyle(.plain).foregroundStyle(Ink.muted).font(.body(13))
                }
                step(1, "Name your term and when it starts", done: hasTerm, button: hasTerm ? nil : "Set up term") { model.page = .courses }
                step(2, "Add your courses", done: hasCourse, button: hasTerm && !hasCourse ? "Add courses" : nil) { model.page = .courses }
                step(3, calendar ? "Apple Calendar is connected" : "Let CalMe read your calendar for classes", done: calendar,
                     button: calendar ? nil : "Allow") { Task { await model.reloadClasses() } }
                Text("Everything else is optional: Settings › Data can import a Notion export, or load a sample term to look around.")
                    .font(.body(12)).foregroundStyle(Ink.muted)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 10).fill(Ink.amberSoft))
            .panelTransition()
        }
    }

    private func step(_ n: Int, _ text: String, done: Bool, button: String?, action: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            CheckBox(on: done, ink: Ink.accent).frame(width: 26)
            Text(text).font(.body(14)).foregroundStyle(done ? Ink.muted : Ink.fg).strikethrough(done)
            Spacer()
            if let button { Button(button, action: action).buttonStyle(InkButtonStyle(primary: true)) }
        }
        .frame(minHeight: 32)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(n): \(text)\(done ? ", done" : "")")
    }
}

/// Every to-do and graded item in one list, grouped by when it's due, filtered by folder. Add in place at the top.
struct TasksPage: View {
    @Environment(AppModel.self) private var model
    @State private var showDone = false

    var body: some View {
        let _ = model.revision
        @Bindable var model = model
        let laneCode = model.tasksFilter
        let tasks = model.store.tasks(laneCode: laneCode.isEmpty ? nil : laneCode, includeDone: showDone, includeGraded: true)
        let groups = {
            var g = Dictionary(grouping: tasks, by: bucket)
            // Waiting tasks are hidden from every other list; here they get a folded group of their own.
            let waiting = model.store.waiting().filter { laneCode.isEmpty || $0.lane?.code == laneCode }
            if !waiting.isEmpty { g["Waiting"] = waiting }
            return g
        }()
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }.sorted { $0.code < $1.code }
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                FolderFilter(selection: $model.tasksFilter, lanes: lanes)
                Toggle("Show done", isOn: $showDone).toggleStyle(.checkbox)
                Spacer()
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Self.order, id: \.self) { key in
                        if let items = groups[key] {
                            if Self.folded.contains(key) {
                                DisclosureGroup("\(key) (\(items.count))") {
                                    ForEach(items.reversed()) { ItemLine(item: $0) }
                                }
                                .font(.body(13, bold: true)).foregroundStyle(Ink.muted)
                            } else {
                                TaskGroup(key: key, items: items, lane: laneCode.isEmpty ? nil : model.store.lane(code: laneCode))
                            }
                        } else if Self.addable.contains(key) {
                            // The addable groups are always there to add to, even when empty.
                            TaskGroup(key: key, items: [], lane: laneCode.isEmpty ? nil : model.store.lane(code: laneCode))
                        }
                    }
                }
                .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading) // a ScrollView centres narrower content; keep it on the left edge
            }
        }
        .padding(20)
    }

    static let order = ["Overdue", "Today", "Tomorrow", "This week", "Later", "No date", "Someday", "Waiting", "Past graded work", "Done"]
    static let addable: Set<String> = ["Today", "Tomorrow", "This week", "Later", "No date", "Someday"]
    /// Folded by default: what's behind you shouldn't push today down the page.
    static let folded: Set<String> = ["Waiting", "Past graded work", "Done"]

    private func bucket(_ item: Item) -> String {
        if item.isDone { return "Done" }
        let cal = Calendar.current
        guard let due = item.due else { return item.scope == .someday ? "Someday" : "No date" }
        let today = cal.startOfDay(for: Date())
        // A weekly to-do belongs to its week, whichever day it was filed on.
        if item.scope == .week, model.store.weekInterval(of: Date()).contains(due) { return "This week" }
        // A graded item's date passing means the deadline is over, not that it's overdue.
        if due < today { return item.kind.isGraded ? "Past graded work" : "Overdue" }
        if cal.isDateInToday(due) { return "Today" }
        if cal.isDateInTomorrow(due) { return "Tomorrow" }
        if due < cal.date(byAdding: .day, value: 7, to: today)! { return "This week" }
        return "Later"
    }
}

/// A group of tasks with a Notion-style "+ New" that appears while the group is hovered; what's added there
/// gets the group's date (Today, Tomorrow, this week, or none).
private struct TaskGroup: View {
    @Environment(AppModel.self) private var model
    let key: String
    let items: [Item]
    let lane: Lane?
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(key).font(.body(13, bold: true)).foregroundStyle(key == "Overdue" ? Ink.red : Ink.muted)
                .accessibilityAddTraits(.isHeader)
            ForEach(items) { item in
                // "This week" and "Later" mix days, so they're sorted by date and only take drops as a whole.
                if let adopt, key != "This week", key != "Later" { ItemLine(item: item).reorderDrop(item, in: items, adopt: adopt) }
                else { ItemLine(item: item) }
            }
            if TasksPage.addable.contains(key) {
                AddWithDetails(prompt: "New", reveal: hovering) { text in
                    let cal = Calendar.current
                    switch key {
                    case "Today": return model.add(text, .todo(day: Date(), lane: lane))
                    case "Tomorrow": return model.add(text, .todo(day: cal.date(byAdding: .day, value: 1, to: Date())!, lane: lane))
                    case "Later": return model.add(text, .todo(day: TaskGroup.laterDay, lane: lane))
                    case "This week":
                        let item = model.add(text, .weekly(weekOf: Date()))
                        if let lane { item.lane = lane }
                        return item
                    case "Someday":
                        let item = model.add(text, .todo(day: nil, lane: lane))
                        item.scope = .someday
                        return item
                    default: return model.add(text, .todo(day: nil, lane: lane))
                    }
                }
            }
        }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .modifier(OptionalListDrop(list: items, adopt: adopt))
    }

    /// Later's first day: a week from today (anything sooner sorts into This week). Change the date in its details.
    static var laterDay: Date { Calendar.current.date(byAdding: .day, value: 7, to: Calendar.current.startOfDay(for: Date()))! }

    /// Dropping a task on this group gives it the group's date, as "+ New" does.
    private var adopt: ((Item) -> Void)? {
        let store = model.store, cal = Calendar.current
        switch key {
        case "Today": return { store.moveToDay([$0], day: Date()) }
        case "Tomorrow": return { store.moveToDay([$0], day: cal.date(byAdding: .day, value: 1, to: Date())!) }
        case "This week": return { store.moveToWeek($0, weekOf: Date()) }
        case "Later": return { store.moveToDay([$0], day: TaskGroup.laterDay) }
        case "No date", "Someday":
            let scope: Scope = key == "Someday" ? .someday : .day
            return { $0.due = nil; $0.dueHasTime = false; $0.scope = scope }
        default: return nil // Overdue and the folded groups are where things land, not where you put them
        }
    }
}

private struct OptionalListDrop: ViewModifier {
    let list: [Item]
    let adopt: ((Item) -> Void)?
    func body(content: Content) -> some View {
        if let adopt { content.listDrop(list, adopt: adopt) } else { content }
    }
}

/// Today's habits, across the top of the Today page: one tile each, ticked ones fill with colour.
struct HabitStrip: View {
    @Environment(AppModel.self) private var model
    let day: Date
    var body: some View {
        let habits = model.store.allHabits()
        let done = habits.filter { model.store.isDone($0, on: day) }.count
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("Habits").font(.title(20))
                if !habits.isEmpty {
                    Text("\(done) of \(habits.count) today").font(.body(13, bold: true))
                        .foregroundStyle(done == habits.count ? Ink.accent : Ink.muted)
                        .contentTransition(.numericText())
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(habits) { HabitTile(habit: $0, day: day) }
                InlineAdd(prompt: "Add a habit") { model.store.addHabit(title: $0, weekdays: Array(1...7)); model.changed() }
                    .padding(.horizontal, 10).frame(minHeight: 58)
                    .background(RoundedRectangle(cornerRadius: 12).strokeBorder(Ink.line, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            }
        }
    }
}

/// One habit: the round tick marks today, click the name to rename it, the flame counts the streak.
/// Right-click to change its days or remove it. Drag it onto another tile to take that tile's place.
struct HabitTile: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let habit: Habit
    let day: Date
    @State private var targeted = false
    static let flame = Color(light: "#E8590C", dark: "#FF9F0A")

    var body: some View {
        let cal = Calendar.current
        let done = model.store.isDone(habit, on: day)
        let streak = model.store.streak(habit, upTo: day)
        HStack(spacing: 10) {
            Button {
                if !done { Haptics.tick() }
                withAnimation(Motion.or(Motion.tick, reduce: reduceMotion)) { model.store.toggle(habit, on: day); model.changed() }
            } label: {
                ZStack {
                    Circle().strokeBorder(done ? Ink.accent : Ink.muted, lineWidth: 2)
                    Circle().fill(Ink.accent).scaleEffect(done || reduceMotion ? 1 : 0.8).opacity(done ? 1 : 0)
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)).foregroundStyle(Ink.onAccent)
                        .scaleEffect(done || reduceMotion ? 1 : 0.6).opacity(done ? 1 : 0)
                }
                .frame(width: 26, height: 26).contentShape(Circle())
            }
            .buttonStyle(RowPressStyle(cornerRadius: 13)).hoverHighlight(13)
            .accessibilityLabel(done ? "Mark \(habit.title) not done" : "Mark \(habit.title) done")
            // Click the name to rename it in place; an emptied name is ignored.
            TextField("Habit", text: Binding(get: { habit.title }, set: { if !$0.trimmingCharacters(in: .whitespaces).isEmpty { habit.title = $0; model.changed() } }))
                .textFieldStyle(.plain).font(.body(15, bold: true)).foregroundStyle(Ink.fg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .help(habit.title) // a long name still clips in a narrow window
            HStack(spacing: 3) {
                Image(systemName: streak > 0 ? "flame.fill" : "flame")
                Text("\(streak)").contentTransition(.numericText())
            }
            .font(.body(13, bold: true))
            .foregroundStyle(streak > 0 ? Self.flame : Ink.muted)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Capsule().fill(streak > 0 ? Self.flame.opacity(0.15) : Ink.surface2))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(streak) day streak")
        }
        .padding(.horizontal, 14).frame(minHeight: 58)
        .background(RoundedRectangle(cornerRadius: 12).fill(done ? Ink.accent.opacity(0.16) : Ink.surface))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(done ? Ink.accent.opacity(0.6) : Ink.line))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Ink.accent, lineWidth: 2).opacity(targeted ? 1 : 0))
        // "habit:" so task lists and the calendar, which take bare task ids, ignore it.
        .onDrag { NSItemProvider(object: "habit:\(habit.id)" as NSString) }
        .dropDestination(for: String.self) { texts, _ in
            guard let text = texts.first, text.hasPrefix("habit:"), let id = UUID(uuidString: String(text.dropFirst(6))),
                  let moving = model.store.allHabits().first(where: { $0.id == id }), moving != habit else { return false }
            withAnimation(Motion.or(.easeOut(duration: 0.2), reduce: reduceMotion)) { model.store.moveHabit(moving, to: habit); model.changed() }
            return true
        } isTargeted: { targeted = $0 }
        // Drag has no keyboard path: the same move from the menu and for VoiceOver.
        .accessibilityAction(named: "Move earlier") { step(-1) }
        .accessibilityAction(named: "Move later") { step(1) }
        .contextMenu {
            Button("Move Earlier") { step(-1) }
            Button("Move Later") { step(1) }
            Divider()
            ForEach(1...7, id: \.self) { wd in
                Toggle(cal.weekdaySymbols[wd - 1], isOn: Binding(
                    get: { habit.weekdays.contains(wd) },
                    set: { on in habit.weekdays = on ? (habit.weekdays + [wd]).sorted() : habit.weekdays.filter { $0 != wd }; model.changed() }))
            }
            Divider()
            Button("Remove habit", role: .destructive) { habit.archived = true; model.changed() }
        }
    }

    private func step(_ by: Int) {
        let all = model.store.allHabits()
        guard let i = all.firstIndex(of: habit), all.indices.contains(i + by) else { return }
        withAnimation(Motion.or(.easeOut(duration: 0.2), reduce: reduceMotion)) { model.store.moveHabit(habit, to: all[i + by]); model.changed() }
    }
}

/// Notes: a list grouped by folder on the left, the selected note on the right.
struct NotesPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let notes = model.store.allNotes()
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                InlineAdd(prompt: "New note") {
                    model.selectedNote = model.store.addNote(title: $0)
                    model.changed()
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Dictionary(grouping: notes) { $0.lane?.code ?? "" }.sorted { $0.key < $1.key }, id: \.key) { folder, notes in
                        Text(folder.isEmpty ? "Unfiled" : folder).font(.body(11, bold: true)).foregroundStyle(Ink.muted)
                            .padding(.horizontal, 8).padding(.top, 10)
                        ForEach(notes) { note in
                            Button { model.selectedNote = note } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(note.title.isEmpty ? "Untitled" : note.title).font(.body(13, bold: true)).lineLimit(1)
                                    Text(TimeCopy.format(note.updated, "MMM d")).font(.body(11)).foregroundStyle(Ink.muted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading).padding(8)
                                .background(RoundedRectangle(cornerRadius: 7).fill(model.selectedNote === note ? Ink.accent.opacity(0.15) : .clear))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(RowPressStyle(cornerRadius: 7)).hoverHighlight(7)
                        }
                        }
                    }
                }
            }
            .padding(14).frame(width: 240)
            Divider()
            if let note = model.selectedNote ?? notes.first {
                NoteEditor(note: note).id(note.id)
            } else {
                Text("No notes yet. Use New note.").font(.body(14)).foregroundStyle(Ink.muted).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

private struct NoteEditor: View {
    @Environment(AppModel.self) private var model
    @Bindable var note: Note
    var body: some View {
        let lanes = model.store.allLanes().sorted { $0.code < $1.code }
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Title", text: $note.title).font(.title(22)).textFieldStyle(.plain)
                Picker("Folder", selection: Binding(get: { note.lane?.code ?? "" }, set: { note.lane = $0.isEmpty ? nil : model.store.lane(code: $0); model.changed() })) {
                    Text("Unfiled").tag("")
                    ForEach(lanes) { Text($0.code).tag($0.code) }
                }
                .fixedSize()
                Button(role: .destructive) {
                    model.store.context.delete(note); model.selectedNote = nil; model.changed()
                } label: { Image(systemName: "trash") }.buttonStyle(.borderless).accessibilityLabel("Delete note")
            }
            TextEditor(text: $note.body).font(.body(14)).scrollContentBackground(.hidden)
                .onChange(of: note.body) { note.updated = Date(); model.changed() }
        }
        .padding(20)
    }
}

/// Terms and their courses: dates you can edit in place, + Add course, + New term, archive when a term ends.
struct CoursesPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let terms = model.store.terms().sorted { $0.start > $1.start }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if terms.isEmpty {
                    Text("A term holds your courses and its weeks: when it starts, the reading week, and the exam week. Name your first one to begin.")
                        .font(.body(14)).foregroundStyle(Ink.muted).frame(maxWidth: 560, alignment: .leading)
                }
                InlineAdd(prompt: terms.isEmpty ? "Name your term, like Winter 2027" : "New term, like Winter 2027") { model.addTerm($0) }
                    .frame(maxWidth: 560)
                ForEach(terms) { TermCard(term: $0) }
            }
            .padding(20)
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct TermCard: View {
    @Environment(AppModel.self) private var model
    @Bindable var term: Term
    @State private var aiImport = false
    @State private var calendarMessage = ""
    @State private var importingCalendar = false
    @State private var pickingStart = false

    var body: some View {
        let courses = term.lanes.filter { $0.kind == .course }.sorted { $0.code < $1.code }
        let current = model.term == term
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                TextField("Term name", text: $term.name).font(.title(20)).textFieldStyle(.plain)
                    .onSubmit { model.changed() }
                if current { Text("showing in the term map").font(.body(12)).foregroundStyle(Ink.accent) }
                if term.archived { Text("archived").font(.body(12)).foregroundStyle(Ink.muted) }
                Spacer()
                if !current && !term.archived {
                    Button("Show in term map") { model.pickedTerm = term; model.page = .term }.buttonStyle(InkButtonStyle())
                }
                Button(term.archived ? "Unarchive" : "Archive") { term.archived.toggle(); if term.archived && model.pickedTerm == term { model.pickedTerm = nil }; model.changed() }
                    .buttonStyle(InkButtonStyle())
            }
            // Dates in words and weeks by their dates: no numeric fields, no up/down arrows.
            VStack(alignment: .leading, spacing: 8) {
                fieldRow("Starts") {
                    Button { withAnimation(Motion.standard) { pickingStart.toggle() } } label: {
                        HStack(spacing: 6) {
                            Text(TimeCopy.format(term.start, "EEEE, MMM d, yyyy")).font(.body(14))
                            Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold)).foregroundStyle(Ink.muted)
                                .rotationEffect(.degrees(pickingStart ? 180 : 0))
                        }
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Ink.surface2))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Term starts \(TimeCopy.format(term.start, "EEEE, MMMM d, yyyy"))")
                }
                if pickingStart {
                    DatePicker("Term starts", selection: Binding(get: { term.start }, set: {
                        term.start = model.store.weekInterval(of: $0).start // weeks run Sunday to Saturday
                        model.changed()
                    }), displayedComponents: .date)
                    .datePickerStyle(.graphical).labelsHidden().frame(width: 240)
                    .padding(.leading, 120)
                    .panelTransition()
                }
                fieldRow("Reading week") { weekMenu($term.readingWeek, upTo: max(term.examWeek - 1, 1)) }
                fieldRow("Exam week") { weekMenu($term.examWeek, upTo: 26, from: 1) }
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Text("Courses").font(.body(13, bold: true)).foregroundStyle(Ink.muted)
                    Spacer()
                    Text("Import").font(.body(12)).foregroundStyle(Ink.muted)
                    Button {
                        importingCalendar = true
                        Task { calendarMessage = await model.importFromCalendar(into: term); importingCalendar = false }
                    } label: { Label(importingCalendar ? "Reading calendar…" : "From Apple Calendar", systemImage: "calendar") }
                    .buttonStyle(InkButtonStyle()).disabled(importingCalendar)
                    .help("Finds this term's courses and meeting times in your class events")
                    Button { withAnimation(Motion.standard) { aiImport.toggle() } } label: { Label("From a syllabus with AI", systemImage: "sparkles") }
                        .buttonStyle(InkButtonStyle(primary: aiImport))
                        .help("Paste or choose a course outline; your AI reads out the weights and dated assessments")
                }
                .padding(.bottom, 4)
                if !calendarMessage.isEmpty { Text(calendarMessage).font(.body(12)).foregroundStyle(Ink.muted).padding(.bottom, 4) }
                if aiImport {
                    // Opens down from the button row and closes back up into it (same path both ways).
                    AIImportPanel(term: term) { withAnimation(Motion.standard) { aiImport = false } }.padding(.bottom, 8)
                        .panelTransition()
                }
                ForEach(courses) { lane in
                    Button { model.openCourse = lane } label: {
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 3).fill(Color(hex: lane.colorHex)).frame(width: 10, height: 10)
                            Text(lane.code).font(.body(14, bold: true)).frame(width: 110, alignment: .leading)
                            Text(lane.name == lane.code ? "" : lane.name).font(.body(13)).foregroundStyle(Ink.muted)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(Ink.muted)
                        }
                        .frame(minHeight: 30).contentShape(Rectangle())
                    }
                    .buttonStyle(RowPressStyle(cornerRadius: 6)).hoverHighlight(6)
                }
                InlineAdd(prompt: "Add a course, like MATH 138") { text in
                    let code = CourseCode.normalize(text) ?? text
                    let lane = Lane(kind: .course, code: code, name: code, colorHex: AppModel.palette[model.store.allLanes().count % AppModel.palette.count], term: term)
                    model.store.insert(lane)
                    model.changed()
                }
            }
        }
        .padding(18)
        .surface(12)
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(current ? Ink.accent.opacity(0.6) : Ink.line))
        .onChange(of: term.readingWeek) { model.changed() }
        .onChange(of: term.examWeek) { model.changed() }
    }

    private func fieldRow<C: View>(_ label: String, @ViewBuilder _ content: () -> C) -> some View {
        HStack(spacing: 12) {
            Text(label).font(.body(13)).foregroundStyle(Ink.muted).frame(width: 108, alignment: .leading)
            content()
        }
    }

    /// Each week by its dates: "Week 6 · Feb 7 to 13".
    private func weekMenu(_ week: Binding<Int>, upTo last: Int, from first: Int = 0) -> some View {
        Picker("", selection: week) {
            ForEach(first...max(first, last), id: \.self) { w in
                Text("Week \(w) · \(term.calendar.weekLabel(w))").tag(w)
            }
        }
        .labelsHidden().fixedSize()
    }
}

/// Paste or pick a course outline; the user's own AI reads it into courses, weights and dated assessments.
/// Nothing is added until "Add to <term>"; running it again updates instead of duplicating.
private struct AIImportPanel: View {
    @Environment(AppModel.self) private var model
    let term: Term
    let close: () -> Void
    @State private var text = ""
    @State private var providers: [any AIProvider] = []
    @State private var selected = 0
    @State private var working: Task<Void, Never>?
    @State private var found: [ImportedCourse] = []
    @State private var error = ""
    @State private var pickingFile = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Paste a course outline or syllabus, or choose a file. Your AI reads it on your Mac; you check what it found before anything is added.")
                .font(.body(13)).foregroundStyle(Ink.muted)
            TextEditor(text: $text)
                .font(.body(13)).scrollContentBackground(.hidden).frame(height: 140).padding(6)
                .background(RoundedRectangle(cornerRadius: 8).fill(Ink.surface2))
                .accessibilityLabel("Course outline text")
            HStack(spacing: 8) {
                Button("Choose file…") { pickingFile = true }.buttonStyle(InkButtonStyle())
                if providers.count > 1 {
                    Picker("AI", selection: $selected) { ForEach(providers.indices, id: \.self) { Text(providers[$0].name).tag($0) } }
                        .labelsHidden().fixedSize()
                }
                Spacer()
                Button("Cancel") { working?.cancel(); close() }.buttonStyle(InkButtonStyle())
                Button(working == nil ? "Read it" : "Reading…", action: read).buttonStyle(InkButtonStyle(primary: true))
                    .disabled(working != nil || providers.isEmpty || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if providers.isEmpty {
                Text("No AI found. Install Claude Code or Codex, or turn on Apple Intelligence in System Settings.").font(.body(12)).foregroundStyle(Ink.red)
            }
            if !error.isEmpty { Text(error).font(.body(12)).foregroundStyle(Ink.red) }
            if !found.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Found").font(.body(13, bold: true))
                    ForEach(found, id: \.code) { c in
                        HStack(spacing: 10) {
                            Text(CourseCode.normalize(c.code) ?? c.code).font(.body(14, bold: true)).frame(width: 110, alignment: .leading)
                            Text(c.name ?? "").font(.body(13)).lineLimit(1)
                            Spacer()
                            Text("\(c.weights?.count ?? 0) weights · \(c.assessments?.count ?? 0) assessments").font(.body(12)).foregroundStyle(Ink.muted)
                        }
                    }
                    Button("Add to \(term.name)") {
                        var last: Lane?
                        for (i, c) in found.enumerated() {
                            last = SyllabusImport.apply(c, term: term, store: model.store,
                                                        colorHex: AppModel.palette[(model.store.allLanes().count + i) % AppModel.palette.count])
                        }
                        model.changed()
                        close()
                        if found.count == 1, let last { model.openCourse = last }
                    }
                    .buttonStyle(InkButtonStyle(primary: true)).padding(.top, 4)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 10).fill(Ink.ground))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Ink.line))
        .onAppear { providers = AIProviders.available(model: model) }
        .onDisappear { working?.cancel() }
        .fileImporter(isPresented: $pickingFile, allowedContentTypes: [.pdf, .plainText, .text, .rtf, .html]) { result in
            guard case .success(let url) = result else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            if url.pathExtension.lowercased() == "pdf" {
                text = PDFDocument(url: url)?.string ?? ""
            } else if let attributed = try? NSAttributedString(url: url, options: [:], documentAttributes: nil) {
                text = attributed.string
            }
            if text.isEmpty { error = "That file has no readable text. If it's a scanned PDF, copy the text in instead." }
        }
    }

    private func read() {
        guard providers.indices.contains(selected) else { return }
        let provider = providers[selected]
        // shortcut: long outlines are cut at 15,000 characters (small on-device models can't take more).
        let prompt = SyllabusImport.instructions + "\n\nOUTLINE:\n" + String(text.prefix(15_000))
        error = ""; found = []
        working = Task {
            do {
                let reply = try await provider.respond(to: prompt, context: "You turn course outlines into JSON. Reply with JSON only.")
                found = try SyllabusImport.parse(reply)
            } catch is CancellationError {
            } catch let e {
                error = e.localizedDescription
            }
            working = nil
        }
    }
}

/// The Tasks page's folder filter: a quiet pill that opens CalMe's own list, courses then folders, each with its
/// colour and (for courses) its name, the current one ticked. Replaces the stock pop-up, which read as generic.
private struct FolderFilter: View {
    @Binding var selection: String
    let lanes: [Lane]
    @State private var open = false

    var body: some View {
        let current = lanes.first { $0.code == selection }
        Button { open.toggle() } label: {
            HStack(spacing: 8) {
                swatch(current)
                Text(current?.code ?? "All folders").font(.body(13, bold: true))
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold)).foregroundStyle(Ink.muted)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 7).fill(Ink.surface2))
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 7))
        .accessibilityLabel("Folder: \(current?.code ?? "All folders")")
        .popover(isPresented: $open, arrowEdge: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    row(nil)
                    section("Courses", lanes.filter { $0.kind == .course })
                    section("Folders", lanes.filter { $0.kind != .course })
                }
                .padding(8)
            }
            .frame(width: 280).frame(maxHeight: 460)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private func section(_ title: String, _ list: [Lane]) -> some View {
        if !list.isEmpty {
            Text(title).font(.body(11, bold: true)).foregroundStyle(Ink.muted)
                .padding(.horizontal, 8).padding(.top, 10).padding(.bottom, 2)
                .accessibilityAddTraits(.isHeader)
            ForEach(list) { row($0) }
        }
    }

    private func row(_ lane: Lane?) -> some View {
        let code = lane?.code ?? ""
        let on = selection == code
        return Button { selection = code; open = false } label: {
            HStack(spacing: 10) {
                swatch(lane)
                Text(lane?.code ?? "All folders").font(.body(13, bold: on))
                if let lane, lane.kind == .course, lane.name != lane.code {
                    Text(lane.name).font(.body(12)).foregroundStyle(Ink.muted).lineLimit(1)
                }
                Spacer(minLength: 6)
                if on { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(Ink.accent) }
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 6).fill(on ? Ink.accent.opacity(0.14) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 6))
        .hoverHighlight(6)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// The lane's colour square, or a stack icon for "All folders".
    @ViewBuilder private func swatch(_ lane: Lane?) -> some View {
        if let lane {
            RoundedRectangle(cornerRadius: 3).fill(Color(hex: lane.colorHex)).frame(width: 10, height: 10).accessibilityHidden(true)
        } else {
            Image(systemName: "square.stack").font(.system(size: 11)).foregroundStyle(Ink.muted).frame(width: 10).accessibilityHidden(true)
        }
    }
}
