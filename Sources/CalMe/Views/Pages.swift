import SwiftUI
import CalMeCore

/// Today dashboard (Woday's Today page): day note, schedule, habits, to-dos, what's graded next.
struct TodayPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let now = Date()
        let interval = Calendar.current.dateInterval(of: .day, for: now)!
        let schedule = model.events.filter { !$0.isAllDay && interval.contains($0.start) }.sorted { $0.start < $1.start }
        let habits = model.store.habits(on: now)
        let leftovers = model.store.rolloverCandidates(today: now)
        let todos = model.store.dayList(now)
        let note = model.store.dayNote(now)

        ScrollView {
            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 14) {
                    RailCard(title: "Day note") {
                        TextEditor(text: Binding(get: { note.body }, set: { note.body = $0; note.updated = Date(); model.changed() }))
                            .font(.body(14)).scrollContentBackground(.hidden).frame(minHeight: 120)
                            .overlay(alignment: .topLeading) {
                                if note.body.isEmpty {
                                    Text("What matters today? Plans, reminders, how it went.").font(.body(14)).foregroundStyle(Ink.muted)
                                        .padding(.top, 1).padding(.leading, 5).allowsHitTesting(false)
                                }
                            }
                    }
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
                    RailCard(title: "Habits", addLabel: "Add a habit", onAdd: { model.page = .habits }) {
                        if habits.isEmpty { Text("No habits for today. Add one on the Habits page.").font(.body(13)).foregroundStyle(Ink.muted) }
                        ForEach(habits) { HabitRow(habit: $0, day: now) }
                    }
                }
                .frame(maxWidth: .infinity)
                VStack(spacing: 14) {
                    if !leftovers.isEmpty {
                        RailCard(title: "From yesterday, \(leftovers.count) left", amber: true) {
                            ForEach(leftovers) { CheckRow(item: $0) }
                            Button("Move all to today") { model.store.moveToDay(leftovers, day: now); model.changed() }
                                .buttonStyle(InkButtonStyle(primary: true)).padding(.top, 6)
                        }
                    }
                    RailCard(title: "To-dos", addLabel: "Add a to-do", onAdd: { model.adding = .todo(day: now) }) {
                        if todos.isEmpty { Text("Nothing yet. Use + to add a to-do.").font(.body(13)).foregroundStyle(Ink.muted) }
                        ForEach(todos) { item in
                            CheckRow(item: item)
                            ForEach(item.children) { CheckRow(item: $0, size: 13).padding(.leading, 24) }
                        }
                    }
                    RailCard(title: "This week", addLabel: "Add a weekly to-do", onAdd: { model.adding = .weekly(weekOf: now) }) {
                        let week = model.store.weekList(weekOf: now)
                        if week.isEmpty { Text("Nothing for the week yet.").font(.body(13)).foregroundStyle(Ink.muted) }
                        ForEach(week) { CheckRow(item: $0) }
                    }
                    RailCard(title: "Coming up", addLabel: "Add an assessment", onAdd: { model.adding = .assessment(laneCode: nil) }) {
                        VStack(spacing: 6) { ForEach(model.store.comingUp(from: now, limit: 5)) { RedTicket(item: $0) } }
                    }
                }
                .frame(width: 340)
            }
            .padding(20)
        }
    }
}

/// The next 30 days, day by day: events, to-dos and graded work together.
struct UpcomingPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let days = model.store.upcoming(from: Date(), days: 30)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                ForEach(days) { day in
                    let interval = Calendar.current.dateInterval(of: .day, for: day.day)!
                    let graded = day.items.filter { $0.kind.isGraded && $0.dueHasTime }
                    // A calendar copy of a graded item ("MATH 137: Quiz 9") is shown once, as the graded item.
                    let events = model.upcomingEvents.filter { e in
                        (interval.contains(e.start) || (e.isAllDay && e.start <= day.day && e.end > day.day))
                            && !(e.classKind == .other && graded.contains { $0.lane?.code == e.courseCode && abs($0.due!.timeIntervalSince(e.start)) < 1800 })
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(Calendar.current.isDateInToday(day.day) ? "Today" : Calendar.current.isDateInTomorrow(day.day) ? "Tomorrow" : TimeCopy.format(day.day, "EEEE, MMM d"))
                                .font(.body(15, bold: true))
                            Spacer()
                            PlusButton(label: "Add a to-do on \(TimeCopy.format(day.day, "EEEE"))") { model.adding = .todo(day: day.day) }
                        }
                        if events.isEmpty && day.items.isEmpty {
                            Text("Free").font(.body(12)).foregroundStyle(Ink.muted)
                        }
                        ForEach(events) { e in
                            HStack(spacing: 10) {
                                Text(e.isAllDay ? "all-day" : TimeCopy.time(e.start)).font(.body(12)).foregroundStyle(Ink.muted).frame(width: 64, alignment: .leading)
                                RoundedRectangle(cornerRadius: 2).fill(Ink.lane(e.courseCode.flatMap { model.store.lane(code: $0)?.colorHex } ?? model.classes.colorHex(calendarTitle: e.calendarName)))
                                    .frame(width: 4, height: 16)
                                Text(e.displayTitle).font(.body(13))
                            }
                        }
                        ForEach(day.items) { CheckRow(item: $0) }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Ink.surface))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Ink.line))
                }
            }
            .padding(20)
        }
    }
}

/// Every to-do in one list, grouped by when it's due, filtered by course.
struct TasksPage: View {
    @Environment(AppModel.self) private var model
    @State private var laneCode = ""
    @State private var showDone = false

    var body: some View {
        let _ = model.revision
        let tasks = model.store.tasks(laneCode: laneCode.isEmpty ? nil : laneCode, includeDone: showDone)
        let groups = Dictionary(grouping: tasks, by: bucket)
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }.sorted { $0.code < $1.code }
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Picker("Course", selection: $laneCode) {
                    Text("All courses and lanes").tag("")
                    ForEach(lanes) { Text($0.code).tag($0.code) }
                }
                .fixedSize()
                Toggle("Show done", isOn: $showDone).toggleStyle(.checkbox)
                Spacer()
                Button { model.adding = .todo(day: Date()) } label: { Label("New to-do", systemImage: "plus") }.buttonStyle(InkButtonStyle(primary: true))
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if tasks.isEmpty { Text("No to-dos here. Use New to-do to add one.").font(.body(13)).foregroundStyle(Ink.muted) }
                    ForEach(Self.order, id: \.self) { key in
                        if let items = groups[key] {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(key).font(.body(12, bold: true)).foregroundStyle(key == "Overdue" ? Ink.red : Ink.muted)
                                ForEach(items) { item in
                                    HStack {
                                        CheckRow(item: item)
                                        if let due = item.due { Text(TimeCopy.format(due, "EEE MMM d")).font(.body(12)).foregroundStyle(Ink.muted) }
                                    }
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(20)
    }

    static let order = ["Overdue", "Today", "Tomorrow", "This week", "Later", "Done"]

    private func bucket(_ item: Item) -> String {
        if item.isDone { return "Done" }
        let cal = Calendar.current
        guard let due = item.due else { return "Later" }
        let today = cal.startOfDay(for: Date())
        if due < today { return "Overdue" }
        if cal.isDateInToday(due) { return "Today" }
        if cal.isDateInTomorrow(due) { return "Tomorrow" }
        if due < cal.date(byAdding: .day, value: 7, to: today)! { return "This week" }
        return "Later"
    }
}

/// One habit's check for a day, with its streak.
struct HabitRow: View {
    @Environment(AppModel.self) private var model
    let habit: Habit
    let day: Date
    var body: some View {
        let done = model.store.isDone(habit, on: day)
        HStack {
            Toggle(isOn: Binding(get: { done }, set: { _ in model.store.toggle(habit, on: day); model.changed() })) {
                Text(habit.title).font(.body(14)).strikethrough(done).foregroundStyle(done ? Ink.muted : Ink.fg)
            }
            .toggleStyle(InkCheckboxStyle(ink: Ink.accent))
            Spacer()
            let streak = model.store.streak(habit, upTo: day)
            if streak > 0 { Label("\(streak)", systemImage: "flame").font(.body(12, bold: true)).foregroundStyle(Ink.accent).accessibilityLabel("\(streak) day streak") }
        }
    }
}

/// Habits: repeating check-offs on chosen weekdays, with this week's ticks and streaks.
struct HabitsPage: View {
    @Environment(AppModel.self) private var model
    @State private var title = ""
    @State private var weekdays: Set<Int> = [2, 3, 4, 5, 6]
    private let names = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        let _ = model.revision
        let weekStart = model.store.weekInterval(of: Date()).start
        let days = (0..<7).map { Calendar.current.date(byAdding: .day, value: $0, to: weekStart)! }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                RailCard(title: "New habit") {
                    HStack {
                        TextField("Like: review lecture notes", text: $title).textFieldStyle(.roundedBorder).onSubmit(add)
                        ForEach(1...7, id: \.self) { wd in
                            Toggle(names[wd - 1], isOn: Binding(get: { weekdays.contains(wd) }, set: { if $0 { weekdays.insert(wd) } else { weekdays.remove(wd) } }))
                                .toggleStyle(.button).accessibilityLabel(Calendar.current.weekdaySymbols[wd - 1])
                        }
                        Button("Add", action: add).buttonStyle(InkButtonStyle(primary: true)).disabled(title.isEmpty || weekdays.isEmpty)
                    }
                }
                let habits = model.store.allHabits()
                if habits.isEmpty { Text("No habits yet.").font(.body(13)).foregroundStyle(Ink.muted) }
                ForEach(habits) { habit in
                    HStack(spacing: 10) {
                        Text(habit.title).font(.body(14, bold: true)).frame(width: 220, alignment: .leading)
                        ForEach(days, id: \.self) { day in
                            let due = habit.weekdays.contains(Calendar.current.component(.weekday, from: day))
                            let done = model.store.isDone(habit, on: day)
                            Button { model.store.toggle(habit, on: day); model.changed() } label: {
                                VStack(spacing: 2) {
                                    Text(TimeCopy.format(day, "EEE")).font(.body(10)).foregroundStyle(Ink.muted)
                                    Image(systemName: done ? "checkmark.circle.fill" : "circle").font(.system(size: 18))
                                        .foregroundStyle(done ? Ink.accent : due ? Ink.fg : Ink.line)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(habit.title), \(TimeCopy.format(day, "EEEE")), \(done ? "done" : "not done")")
                        }
                        Spacer()
                        Label("\(model.store.streak(habit, upTo: Date()))", systemImage: "flame").font(.body(12, bold: true)).foregroundStyle(Ink.accent)
                        Button(role: .destructive) { habit.archived = true; model.changed() } label: { Image(systemName: "trash") }
                            .buttonStyle(.borderless).accessibilityLabel("Remove \(habit.title)")
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Ink.surface))
                }
            }
            .padding(20)
        }
    }

    private func add() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty, !weekdays.isEmpty else { return }
        model.store.addHabit(title: title, weekdays: Array(weekdays), lane: CourseCode.normalize(title).flatMap(model.store.lane(code:)))
        title = ""
        model.changed()
    }
}

/// Notes: a list on the left, the selected note on the right.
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
                        ForEach(notes) { note in
                            Button { model.selectedNote = note } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(note.title.isEmpty ? "Untitled" : note.title).font(.body(13, bold: true)).lineLimit(1)
                                    Text(note.lane?.code ?? TimeCopy.format(note.updated, "MMM d")).font(.body(11)).foregroundStyle(Ink.muted)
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
                Picker("Course", selection: Binding(get: { note.lane?.code ?? "" }, set: { note.lane = $0.isEmpty ? nil : model.store.lane(code: $0); model.changed() })) {
                    Text("No course").tag("")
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
