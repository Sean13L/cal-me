import SwiftUI
import CalMeCore

/// Details for one item, all editable, with its course context. ✕ closes it; Delete removes it (⌘Z undoes).
struct ItemInspector: View {
    @Environment(AppModel.self) private var model
    @Bindable var item: Item
    @State private var newSubtask = ""
    @State private var blockMessage = ""

    var body: some View {
        let _ = model.revision
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }.sorted { $0.code < $1.code }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    TextField("Title", text: $item.title, axis: .vertical)
                        .font(.title(20)).textFieldStyle(.plain)
                        .foregroundStyle(item.kind.isGraded ? Ink.red : Ink.fg)
                        .onSubmit { model.changed() }
                    Button { model.inspecting = nil } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 18)) }
                        .buttonStyle(.borderless).foregroundStyle(Ink.muted).keyboardShortcut(.cancelAction)
                        .accessibilityLabel("Close details")
                }
                Form {
                    Picker("Course or lane", selection: Binding(get: { item.lane?.code ?? "" },
                                                                 set: { item.lane = $0.isEmpty ? nil : model.store.lane(code: $0); model.changed() })) {
                        Text("None").tag("")
                        ForEach(lanes) { Text($0.code).tag($0.code) }
                    }
                    Picker("Type", selection: Binding(get: { item.kind }, set: { item.kind = $0; model.changed() })) {
                        ForEach(ItemKind.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    if item.kind.isGraded {
                        TextField("Weight", text: $item.weight).onSubmit { model.changed() }
                    }
                    Picker("List", selection: Binding(get: { item.scope }, set: { item.scope = $0; model.changed() })) {
                        Text("Day").tag(Scope.day); Text("Week").tag(Scope.week); Text("Month").tag(Scope.month)
                    }
                    Toggle("Has a time", isOn: Binding(get: { item.dueHasTime }, set: { item.dueHasTime = $0; model.changed() }))
                    DatePicker("Due", selection: Binding(get: { item.due ?? Date() }, set: { item.due = $0; model.changed() }),
                               displayedComponents: item.dueHasTime ? [.date, .hourAndMinute] : [.date])
                    if !item.coverage.isEmpty { LabeledContent("Covers", value: item.coverage) }
                }
                .formStyle(.columns)
                if let lane = item.lane {
                    Button { model.openCourse = lane } label: { Label("\(lane.code) course page", systemImage: "book.closed") }
                        .buttonStyle(InkButtonStyle())
                    if !lane.rules.isEmpty {
                        RailCard(title: "Course rules") {
                            Text(lane.rules).font(.body(12)).lineLimit(8).textSelection(.enabled)
                        }
                    }
                }
                RailCard(title: "Subtasks") {
                    ForEach(item.liveChildren) { CheckRow(item: $0, size: 13) }
                    TextField("Add a subtask, then Return", text: $newSubtask)
                        .textFieldStyle(.roundedBorder).font(.body(13))
                        .onSubmit(addSubtask)
                }
                HStack {
                    Button(item.blockStart == nil ? "Block time today" : "Move block to next free hour", action: blockTime)
                        .buttonStyle(InkButtonStyle(primary: true))
                    if item.blockStart != nil {
                        Button("Remove block") { model.store.unschedule(id: item.id); model.changed() }.buttonStyle(InkButtonStyle())
                    }
                }
                if !blockMessage.isEmpty { Text(blockMessage).font(.body(12)).foregroundStyle(Ink.muted) }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes").font(.body(13, bold: true))
                    TextEditor(text: $item.notes)
                        .font(.body(13)).scrollContentBackground(.hidden)
                        .frame(minHeight: 120)
                        .padding(6).background(RoundedRectangle(cornerRadius: 8).fill(Ink.surface2))
                        .onChange(of: item.notes) { model.changed() }
                }
                Button("Delete", role: .destructive) { model.delete(item) }
            }
            .padding(18)
        }
        .background(Ink.surface)
        .foregroundStyle(Ink.fg)
    }

    private func addSubtask() {
        let title = newSubtask.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let child = Item(title: title, due: item.due, scope: item.scope)
        model.store.insert(child)
        child.lane = item.lane
        child.parent = item
        newSubtask = ""
        model.changed()
    }

    private func blockTime() {
        let now = Date()
        if let start = model.store.firstFreeStart(day: now, events: model.events, minutes: max(item.blockMinutes, 60), after: now) {
            model.store.schedule(id: item.id, start: start)
            blockMessage = "Blocked at \(TimeCopy.time(start))."
            model.changed()
        } else {
            blockMessage = "No free hour left today. Drag it onto another day's hours."
        }
    }
}

/// "+ Add a to-do": like a new event in Apple Calendar, clicking it makes the task and opens its details popover
/// straight away, title first. Edits apply as you make them; Return or Done closes it. Closed with no title, the
/// task is thrown away.
struct AddWithDetails: View {
    @Environment(AppModel.self) private var model
    let prompt: String
    var focusRequest = 0
    var reveal: Bool? = nil
    let make: (String) -> Item
    @State private var added: Item?

    var body: some View {
        let shown = added != nil || (reveal ?? true) // stays shown while its popover is open
        Button { open() } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus").font(.system(size: 12, weight: .semibold)).foregroundStyle(Ink.accent).frame(width: 26)
                Text(prompt).font(.body(14)).foregroundStyle(Ink.muted)
                    // Anchored to the words, not the whole row, so it opens beside the new task, not off at the far edge.
                    .popover(item: $added, arrowEdge: .trailing) { item in
                        QuickDetails(item: item) { added = nil }.environment(model)
                    }
                Spacer(minLength: 0)
            }
            .frame(minHeight: 28)
            .padding(.horizontal, 2) // same inset as CheckRow, so + lines up under the tick boxes
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverHighlight()
        .opacity(shown ? 1 : 0) // hidden lines still take a click, so the row works the moment it appears
        .animation(.easeOut(duration: 0.12), value: shown)
        .onChange(of: focusRequest) { open() }
        .onChange(of: added) { old, new in
            guard new == nil, let old, !old.isDeleted, old.modelContext != nil else { return } // Delete in the popover got there first
            let title = old.title.trimmingCharacters(in: .whitespaces)
            if title.isEmpty { model.discard(old); return }
            // Typed after the task was made, so pick up a course code in the title now ("MATH 137 problems").
            if old.lane == nil { old.lane = CourseCode.normalize(title).flatMap(model.store.lane(code:)) }
            model.changed()
        }
    }

    private func open() {
        guard added == nil else { return }
        withAnimation(.easeOut(duration: 0.2)) { added = make("") }
    }
}

/// The popover's fields, laid out like Calendar's event popover but for a task: course colour bar, title and
/// due date up top, then course, type (and weight), notes; Delete bottom-left.
struct QuickDetails: View {
    @Environment(AppModel.self) private var model
    @Bindable var item: Item
    let done: () -> Void
    @FocusState private var titleFocused: Bool
    @State private var typedDate = ""

    var body: some View {
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }
            .sorted { ($0.kind == .course ? 0 : 1, $0.code) < ($1.kind == .course ? 0 : 1, $1.code) }
        let cal = Calendar.current
        let graded = item.kind.isGraded
        let due = Binding(get: { item.due ?? Date() }, set: { item.due = $0 })
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 2).fill(graded ? Ink.red : Ink.lane(item.lane?.colorHex)).frame(width: 4)
                VStack(spacing: 8) {
                    PopoverCard {
                        TextField("Title", text: $item.title, prompt: Text("New To-do")).font(.system(size: 18, weight: .semibold)).textFieldStyle(.plain)
                            .foregroundStyle(graded ? Ink.red : Ink.fg)
                            .focused($titleFocused)
                            .onSubmit(done)
                    }
                    PopoverCard {
                        // Plain English, read by the same parser as quick add: "fri 3pm", "tomorrow", "dec 4 1h".
                        TextField("Date", text: $typedDate, prompt: Text("Type a date, like fri 3pm"))
                            .textFieldStyle(.plain)
                            .onSubmit(applyTypedDate)
                        if item.due != nil {
                            HStack(spacing: 6) {
                                DatePicker("Due", selection: due, displayedComponents: .date).labelsHidden()
                                if item.dueHasTime { DatePicker("Time", selection: due, displayedComponents: .hourAndMinute).labelsHidden() }
                            }
                            .datePickerStyle(.field)
                            HStack {
                                Toggle("At a time", isOn: Binding(get: { item.dueHasTime }, set: { on in
                                    item.dueHasTime = on
                                    if let d = item.due { item.due = on ? cal.date(bySettingHour: 9, minute: 0, second: 0, of: d) : cal.startOfDay(for: d) }
                                }))
                                .toggleStyle(.checkbox)
                                Spacer()
                                Button("No date") { item.due = nil; item.dueHasTime = false }.buttonStyle(.link)
                            }
                        } else {
                            Button("Add a Due Date") { item.due = cal.startOfDay(for: Date()) }
                                .buttonStyle(.plain).foregroundStyle(Ink.muted)
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            PopoverCard {
                Picker("Course", selection: Binding(get: { item.lane?.code ?? "" }, set: { item.lane = $0.isEmpty ? nil : model.store.lane(code: $0) })) {
                    Label { Text("No course") } icon: { Image(systemName: "circle.fill").foregroundStyle(Ink.muted) }.tag("")
                    ForEach(lanes) { lane in
                        Label { Text(lane.code) } icon: { Image(systemName: "circle.fill").foregroundStyle(Ink.lane(lane.colorHex)) }.tag(lane.code)
                    }
                }
                .labelsHidden()
            }
            PopoverCard {
                Picker("Type", selection: Binding(get: { item.kind }, set: { item.kind = $0; if $0.isGraded { item.scope = .day } })) {
                    Text("To-do").tag(ItemKind.task)
                    Divider()
                    ForEach([ItemKind.assignment, .quiz, .test, .midterm, .final], id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                if graded {
                    TextField("Weight", text: $item.weight, prompt: Text("Add Weight, like 5% or part of 20%")).textFieldStyle(.plain)
                }
            }
            PopoverCard {
                HStack {
                    Picker("Takes", selection: Binding(get: { item.blockMinutes }, set: { item.blockMinutes = $0 })) {
                        Text("No estimate").tag(0)
                        ForEach(CheckRow.estimates, id: \.self) { Text(CheckRow.duration($0)).tag($0) }
                    }
                    .fixedSize()
                    Spacer()
                    Button(item.blockStart == nil ? "Block Time" : "Re-block") { Task { await model.autoBlock([item]) } }
                        .buttonStyle(.link)
                        .help("Finds the first free stretch that day, around your classes and events")
                }
                if let start = item.blockStart {
                    Text("Blocked \(TimeCopy.format(start, "EEE MMM d")), \(TimeCopy.time(start))").font(.body(12)).foregroundStyle(Ink.muted)
                }
            }
            PopoverCard {
                TextField("Notes", text: $item.notes, prompt: Text("Add Notes"), axis: .vertical).textFieldStyle(.plain).lineLimit(1...5)
            }
            HStack {
                Button("Delete") { done(); model.delete(item) }.buttonStyle(InkButtonStyle())
                Spacer()
                Button("Details…") { done(); model.inspecting = item }.buttonStyle(.link)
                Button("Done", action: done).keyboardShortcut(.defaultAction).buttonStyle(InkButtonStyle(primary: true))
            }
            .padding(.top, 4)
        }
        .font(.body(13))
        .padding(14)
        .frame(width: 330)
        .onAppear { if item.title.isEmpty { titleFocused = true } }
    }

    private func applyTypedDate() {
        let r = QuickAddParser.parse(typedDate, now: Date(), knownLanes: [])
        guard let due = r.due else { typedDate = ""; return }
        item.due = due
        item.dueHasTime = r.dueHasTime
        if item.scope == .someday { item.scope = .day }
        if let m = r.blockMinutes { item.blockMinutes = m }
        typedDate = ""
    }
}
