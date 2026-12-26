import SwiftUI
import CalMeCore

/// Details for one item, all editable, with its course context. ✕ closes it; Delete removes it (⌘Z undoes).
struct ItemInspector: View {
    @Environment(AppModel.self) private var model
    @Bindable var item: Item
    @State private var newSubtask = ""
    @State private var choosing = false
    /// Notes save once typing pauses, not per keystroke (each save redraws the calendar and restarts syncs).
    @State private var notesSave: Task<Void, Never>?
    @FocusState private var subtaskFocused: Bool

    var body: some View {
        let _ = model.revision
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }.sorted { $0.code < $1.code }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // A subtask opened from its main task's list leads back to that task.
                if let parent = item.parent {
                    Button { model.inspecting = parent } label: {
                        Label(parent.title.isEmpty ? "Main task" : parent.title, systemImage: "chevron.left").lineLimit(1)
                    }
                    .buttonStyle(RowPressStyle(cornerRadius: 5)).hoverHighlight(5).font(.body(13)).foregroundStyle(Ink.muted)
                    .accessibilityLabel("Back to \(parent.title.isEmpty ? "main task" : parent.title)")
                }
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
                    Picker("Goal", selection: Binding(get: { item.goal?.deletedAt == nil ? item.goal?.id : nil },
                                                      set: { id in item.goal = model.store.allGoals().first { $0.id == id }; model.changed() })) {
                        Text("None").tag(UUID?.none)
                        ForEach(model.store.allGoals()) { Text($0.path).tag(Optional($0.id)) }
                    }
                    if item.kind.isGraded {
                        TextField("Weight", text: $item.weight).onSubmit { model.changed() }
                    }
                    Picker("List", selection: Binding(get: { item.scope }, set: { item.scope = $0; model.changed() })) {
                        Text("Day").tag(Scope.day); Text("Week").tag(Scope.week); Text("Month").tag(Scope.month)
                    }
                    LabeledContent("Due") { DueFields(item: item) { model.changed() } }
                    if item.kind.isGraded && item.dueHasTime {
                        Picker("Length", selection: Binding(get: { item.durationMinutes }, set: { item.durationMinutes = $0; model.changed() })) {
                            Text("As on calendar").tag(Int?.none)
                            ForEach(CheckRow.estimates, id: \.self) { Text(CheckRow.duration($0)).tag(Int?.some($0)) }
                            if let m = item.durationMinutes, !CheckRow.estimates.contains(m) { Text(CheckRow.duration(m)).tag(Int?.some(m)) }
                        }
                    }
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
                    let subs = item.liveChildren
                    ForEach(subs) { CheckRow(item: $0, size: 13).reorderDrop($0, in: subs) }
                    TextField("Add a subtask, then Return", text: $newSubtask)
                        .textFieldStyle(.roundedBorder).font(.body(13))
                        .onSubmit(addSubtask)
                        .focused($subtaskFocused)
                        // A frame later, so the field exists in a panel that is only now opening.
                        .onChange(of: model.focusSubtasks, initial: true) {
                            guard model.focusSubtasks else { return }
                            model.focusSubtasks = false
                            Task { @MainActor in subtaskFocused = true }
                        }
                }
                // Every block of this task, each removable on its own (Duplicate on the calendar adds more).
                ForEach(Array(item.allBlocks.enumerated()), id: \.offset) { k, b in
                    HStack(spacing: 6) {
                        Label("\(TimeCopy.format(b.start, "EEE, MMM d")), \(TimeCopy.time(b.start)) to \(TimeCopy.time(b.end))",
                              systemImage: "calendar.badge.clock")
                            .font(.body(13)).foregroundStyle(Ink.fg)
                        Spacer(minLength: 0)
                        Button { model.store.unschedule(id: item.id, block: k); model.changed() } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.plain).foregroundStyle(Ink.muted)
                            .help("Remove this block").accessibilityLabel("Remove block \(TimeCopy.format(b.start, "EEEE")) \(TimeCopy.time(b.start))")
                    }
                }
                HStack {
                    Button(item.blockStart == nil ? "Block time…" : "Change block…") { choosing = true }
                        .buttonStyle(InkButtonStyle(primary: true))
                        .popover(isPresented: $choosing, arrowEdge: .bottom) { BlockTimePicker(items: [item]) { choosing = false }.environment(model) }
                    if item.blockStart != nil {
                        Button(item.extraBlocks.isEmpty ? "Remove block" : "Remove all") {
                            item.extraBlocks = []; model.store.unschedule(id: item.id); model.changed()
                        }
                        .buttonStyle(InkButtonStyle())
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes").font(.body(13, bold: true))
                    TextEditor(text: $item.notes)
                        .font(.body(13)).scrollContentBackground(.hidden)
                        .frame(minHeight: 120)
                        .padding(6).background(RoundedRectangle(cornerRadius: 8).fill(Ink.surface2))
                        .onChange(of: item.notes) {
                            notesSave?.cancel()
                            notesSave = Task { try? await Task.sleep(for: .milliseconds(600)); if !Task.isCancelled { model.changed() } }
                        }
                }
                Button("Delete", role: .destructive) { model.delete(item) }
            }
            .padding(18)
        }
        .surface()
        .foregroundStyle(Ink.fg)
        .onDisappear { if let pending = notesSave, !pending.isCancelled { pending.cancel(); model.changed() } }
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
    @State private var choosingBlock = false

    var body: some View {
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }
            .sorted { ($0.kind == .course ? 0 : 1, $0.code) < ($1.kind == .course ? 0 : 1, $1.code) }
        let graded = item.kind.isGraded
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
                        HStack {
                            DueFields(item: item)
                            Spacer()
                            if item.due != nil { Button("No date") { item.due = nil; item.dueHasTime = false }.buttonStyle(.link) }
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
                    Button(item.blockStart == nil ? "Block Time…" : "Change Block…") { choosingBlock = true }
                        .buttonStyle(.link)
                        .help("Pick when; it starts at the first free stretch, around your classes and events")
                        .popover(isPresented: $choosingBlock, arrowEdge: .bottom) { BlockTimePicker(items: [item]) { choosingBlock = false }.environment(model) }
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
