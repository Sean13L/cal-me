import SwiftUI
import CalMeCore

/// Today: one day page (to-dos, this week, and the day's note together), with the schedule, habits and what's graded next beside it.
struct TodayPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let now = Date()
        let interval = Calendar.current.dateInterval(of: .day, for: now)!
        let schedule = model.events.filter { !$0.isAllDay && interval.contains($0.start) }.sorted { $0.start < $1.start }
        let leftovers = model.store.rolloverCandidates(today: now)
        let graded = model.store.graded(in: interval)
        let todos = model.store.dayList(now)
        let week = model.store.weekList(weekOf: now)
        let note = model.store.dayNote(now)

        ScrollView {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 18) {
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
                        sectionTitle("To-do")
                        ForEach(graded) { CheckRow(item: $0) }
                        ForEach(todos) { item in
                            CheckRow(item: item)
                            ForEach(item.children) { CheckRow(item: $0, size: 13).padding(.leading, 26) }
                        }
                        InlineAdd(prompt: "Add a to-do", focusRequest: model.newTodoRequest) { model.add($0, .todo(day: now)) }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        sectionTitle("This week")
                        ForEach(week) { CheckRow(item: $0) }
                        InlineAdd(prompt: "Add something for this week") { model.add($0, .weekly(weekOf: now)) }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        sectionTitle("Notes")
                        TextEditor(text: Binding(get: { note.body }, set: { note.body = $0; note.updated = Date(); model.changed() }))
                            .font(.body(14)).scrollContentBackground(.hidden).frame(minHeight: 160)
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
                .background(RoundedRectangle(cornerRadius: 12).fill(Ink.surface))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Ink.line))

                VStack(spacing: 14) {
                    RailCard(title: "Schedule") {
                        if schedule.isEmpty { Text("No classes or events today.").font(.body(13)).foregroundStyle(Ink.muted) }
                        ForEach(schedule) { e in
                            HStack(spacing: 10) {
                                Text(TimeCopy.time(e.start)).font(.body(12)).foregroundStyle(Ink.muted).frame(width: 64, alignment: .leading)
                                RoundedRectangle(cornerRadius: 2).fill(Ink.lane(e.courseCode.flatMap { model.store.lane(code: $0)?.colorHex }))
                                    .frame(width: 4, height: 18)
                                Text(e.displayTitle).font(.body(13))
                            }
                        }
                    }
                    RailCard(title: "Habits") {
                        ForEach(model.store.allHabits()) { HabitRow(habit: $0, day: now) }
                        InlineAdd(prompt: "Add a habit") { model.store.addHabit(title: $0, weekdays: Array(1...7)); model.changed() }
                    }
                    RailCard(title: "Coming up") {
                        VStack(spacing: 6) { ForEach(model.store.comingUp(from: now, limit: 5)) { RedTicket(item: $0) } }
                    }
                }
                .frame(width: 340)
            }
            .padding(20)
        }
    }

    private func sectionTitle(_ text: String, color: Color = Ink.fg) -> some View {
        Text(text).font(.body(15, bold: true)).foregroundStyle(color).accessibilityAddTraits(.isHeader).padding(.bottom, 2)
    }
}

/// Every to-do and graded item in one list, grouped by when it's due, filtered by folder. Add in place at the top.
struct TasksPage: View {
    @Environment(AppModel.self) private var model
    @State private var laneCode = ""
    @State private var showDone = false

    var body: some View {
        let _ = model.revision
        let tasks = model.store.tasks(laneCode: laneCode.isEmpty ? nil : laneCode, includeDone: showDone, includeGraded: true)
        let groups = Dictionary(grouping: tasks, by: bucket)
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }.sorted { $0.code < $1.code }
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Picker("Folder", selection: $laneCode) {
                    Text("All folders").tag("")
                    ForEach(lanes) { Text($0.code).tag($0.code) }
                }
                .fixedSize()
                Toggle("Show done", isOn: $showDone).toggleStyle(.checkbox)
                Spacer()
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    InlineAdd(prompt: laneCode.isEmpty ? "Add a to-do" : "Add a to-do to \(laneCode)") {
                        model.add($0, .todo(day: nil, lane: laneCode.isEmpty ? nil : model.store.lane(code: laneCode)))
                    }
                    ForEach(Self.order, id: \.self) { key in
                        if let items = groups[key] {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(key).font(.body(13, bold: true)).foregroundStyle(key == "Overdue" ? Ink.red : Ink.muted)
                                    .accessibilityAddTraits(.isHeader)
                                ForEach(items) { item in
                                    HStack(alignment: .top) {
                                        CheckRow(item: item)
                                        WeightPill(text: item.kind.isGraded ? item.weight : "").padding(.top, 4)
                                        if let due = item.due {
                                            Text(TimeCopy.format(due, "EEE MMM d")).font(.body(12)).foregroundStyle(Ink.muted).padding(.top, 5)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: 820, alignment: .leading)
            }
        }
        .padding(20)
    }

    static let order = ["Overdue", "Today", "Tomorrow", "This week", "Later", "No date", "Done"]

    private func bucket(_ item: Item) -> String {
        if item.isDone { return "Done" }
        let cal = Calendar.current
        guard let due = item.due else { return "No date" }
        let today = cal.startOfDay(for: Date())
        if due < today { return "Overdue" }
        if cal.isDateInToday(due) { return "Today" }
        if cal.isDateInTomorrow(due) { return "Tomorrow" }
        if due < cal.date(byAdding: .day, value: 7, to: today)! { return "This week" }
        return "Later"
    }
}

/// One habit: tick today, see the week, keep the streak. Right-click to change its days or remove it.
struct HabitRow: View {
    @Environment(AppModel.self) private var model
    let habit: Habit
    let day: Date
    var body: some View {
        let cal = Calendar.current
        let done = model.store.isDone(habit, on: day)
        let weekStart = model.store.weekInterval(of: day).start
        HStack(spacing: 6) {
            Toggle(isOn: Binding(get: { done }, set: { _ in model.store.toggle(habit, on: day); model.changed() })) {
                Text(habit.title).font(.body(14)).strikethrough(done).foregroundStyle(done ? Ink.muted : Ink.fg).lineLimit(1)
            }
            .toggleStyle(InkCheckboxStyle(ink: Ink.accent))
            Spacer(minLength: 4)
            ForEach(0..<7, id: \.self) { offset in
                let d = cal.date(byAdding: .day, value: offset, to: weekStart)!
                let on = model.store.isDone(habit, on: d)
                Button { model.store.toggle(habit, on: d); model.changed() } label: {
                    Circle().fill(on ? Ink.accent : .clear).overlay(Circle().strokeBorder(on ? Ink.accent : Ink.line))
                        .frame(width: 10, height: 10).frame(width: 14, height: 22).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(habit.title), \(TimeCopy.format(d, "EEEE")), \(on ? "done" : "not done")")
            }
            let streak = model.store.streak(habit, upTo: day)
            Label("\(streak)", systemImage: "flame").font(.body(12, bold: true)).foregroundStyle(streak > 0 ? Ink.accent : Ink.muted)
                .frame(width: 40, alignment: .trailing).accessibilityLabel("\(streak) day streak")
        }
        .contextMenu {
            ForEach(1...7, id: \.self) { wd in
                Toggle(cal.weekdaySymbols[wd - 1], isOn: Binding(
                    get: { habit.weekdays.contains(wd) },
                    set: { on in habit.weekdays = on ? (habit.weekdays + [wd]).sorted() : habit.weekdays.filter { $0 != wd }; model.changed() }))
            }
            Divider()
            Button("Remove habit", role: .destructive) { habit.archived = true; model.changed() }
        }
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
                Button {
                    model.selectedNote = model.store.addNote(title: "New note")
                    model.changed()
                } label: { Label("New note", systemImage: "square.and.pencil") }.buttonStyle(InkButtonStyle(primary: true))
                    .padding(.bottom, 6)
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
                            .buttonStyle(.plain)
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

/// Terms and courses: what used to sit in Settings.
struct CoursesPage: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Term").font(.title(18))
                TermSettings()
                Text("Courses & lanes").font(.title(18))
                LaneSettings()
            }
            .padding(20)
            .frame(maxWidth: 760, alignment: .leading)
        }
    }
}
