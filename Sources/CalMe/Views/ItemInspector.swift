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
                    ForEach(item.children) { CheckRow(item: $0, size: 13) }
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

/// An add line that, like a new event in Apple Calendar, opens a small details popover on what was just added:
/// course, type, date and time, weight, notes. Edits apply as you make them; Return or Done closes it.
struct AddWithDetails: View {
    @Environment(AppModel.self) private var model
    let prompt: String
    var focusRequest = 0
    var reveal: Bool? = nil
    let make: (String) -> Item
    @State private var added: Item?

    var body: some View {
        // The line stays shown while its popover is open.
        InlineAdd(prompt: prompt, focusRequest: focusRequest, reveal: added != nil ? true : reveal) { added = make($0) }
            .popover(item: $added, arrowEdge: .trailing) { item in
                QuickDetails(item: item) { added = nil }.environment(model)
            }
            .onChange(of: added) { if added == nil { model.changed() } }
    }
}

/// The popover's fields, compact like Calendar's event popover.
struct QuickDetails: View {
    @Environment(AppModel.self) private var model
    @Bindable var item: Item
    let done: () -> Void

    var body: some View {
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }
            .sorted { ($0.kind == .course ? 0 : 1, $0.code) < ($1.kind == .course ? 0 : 1, $1.code) }
        let cal = Calendar.current
        VStack(alignment: .leading, spacing: 12) {
            TextField("Title", text: $item.title).font(.body(16, bold: true)).textFieldStyle(.plain)
                .foregroundStyle(item.kind.isGraded ? Ink.red : Ink.fg)
                .onSubmit(done)
            Form {
                Picker("Course", selection: Binding(get: { item.lane?.code ?? "" }, set: { item.lane = $0.isEmpty ? nil : model.store.lane(code: $0) })) {
                    Text("None").tag("")
                    ForEach(lanes) { Text($0.code).tag($0.code) }
                }
                Picker("Type", selection: Binding(get: { item.kind }, set: { item.kind = $0; if $0.isGraded { item.scope = .day } })) {
                    Text("To-do").tag(ItemKind.task)
                    Divider()
                    ForEach([ItemKind.assignment, .quiz, .test, .midterm, .final], id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                Toggle("Date", isOn: Binding(get: { item.due != nil }, set: { item.due = $0 ? cal.startOfDay(for: Date()) : nil; if !$0 { item.dueHasTime = false } }))
                if item.due != nil {
                    DatePicker("Day", selection: Binding(get: { item.due ?? Date() }, set: { item.due = $0 }),
                               displayedComponents: item.dueHasTime ? [.date, .hourAndMinute] : [.date])
                    Toggle("At a time", isOn: Binding(get: { item.dueHasTime }, set: { on in
                        item.dueHasTime = on
                        if let d = item.due { item.due = on ? cal.date(bySettingHour: 9, minute: 0, second: 0, of: d) : cal.startOfDay(for: d) }
                    }))
                }
                if item.kind.isGraded {
                    TextField("Weight", text: $item.weight, prompt: Text("Like 5% or part of 20%"))
                }
            }
            .formStyle(.columns)
            TextField("Notes", text: $item.notes, axis: .vertical).lineLimit(2...5).textFieldStyle(.roundedBorder).font(.body(13))
            HStack {
                Button("Details…") { done(); model.inspecting = item }.buttonStyle(.link)
                Spacer()
                Button("Done", action: done).keyboardShortcut(.defaultAction).buttonStyle(InkButtonStyle(primary: true))
            }
        }
        .padding(16)
        .frame(width: 320)
    }
}
