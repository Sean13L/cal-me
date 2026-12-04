import SwiftUI
import CalMeCore

/// Apple Calendar-style event editor, shown beside the event. Changes save when it closes.
struct EventPopover: View {
    @Environment(AppModel.self) private var model
    @State var draft: EventDraft
    @State private var original: EventDraft?
    @State private var deleted = false
    @State private var error = ""
    /// Read once per opening: listing calendars, then looking each one up for its colour, cost a store pass per option.
    @State private var calendars: [(title: String, hex: String?)] = []
    @FocusState private var titleFocused: Bool

    /// The start, moving the end with it so the event keeps its length (as Calendar does).
    private var keepingLength: Binding<Date> {
        Binding(get: { draft.start }, set: { draft.end = $0.addingTimeInterval(draft.end.timeIntervalSince(draft.start)); draft.start = $0 })
    }

    private var readOnly: Bool { draft.id.map { !model.classes.canEdit(id: $0) } ?? false }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if draft.isNew {
                Picker("Make", selection: $draft.isTask) {
                    Text("Event").tag(false)
                    Text("Task").tag(true)
                }
                .pickerStyle(.segmented).labelsHidden()
            }
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4)
                VStack(alignment: .leading, spacing: 6) {
                    TextField(draft.isTask ? "New Task" : "New Event", text: $draft.title)
                        .textFieldStyle(.plain).font(.system(size: 18, weight: .semibold))
                        .focused($titleFocused)
                    if draft.isTask {
                        Menu(openTasks.isEmpty ? "No unblocked to-dos" : "Block an existing to-do") {
                            ForEach(openTasks) { item in
                                let subs = blockable(item.liveChildren)
                                if subs.isEmpty {
                                    Button(item.title) { pick(item) }
                                } else {
                                    // A submenu opens on hover: the whole task, or one of its subtasks.
                                    Menu(item.title) {
                                        if item.blockStart == nil { Button("Whole task") { pick(item) }; Divider() }
                                        ForEach(subs) { sub in Button(sub.title) { pick(sub) } }
                                    }
                                }
                            }
                        }
                        .menuStyle(.borderlessButton).fixedSize().font(.body(12))
                        .disabled(openTasks.isEmpty)
                    } else {
                        Toggle("All-day", isOn: $draft.allDay).toggleStyle(.checkbox).font(.body(12))
                    }
                    HStack(spacing: 6) {
                        DayField(date: keepingLength)
                        if !draft.allDay {
                            TimeField(date: keepingLength)
                            Text("to").font(.body(12)).foregroundStyle(Ink.muted)
                            TimeField(date: $draft.end, from: draft.start)
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            if !draft.isTask {
            PopoverCard {
                Picker("Alert", selection: $draft.alertMinutes) {
                    Text("None").tag(Int?.none)
                    Text("At time of event").tag(Int?.some(0))
                    ForEach([5, 15, 30], id: \.self) { Text("\($0) minutes before").tag(Int?.some($0)) }
                    Text("1 hour before").tag(Int?.some(60))
                    Text("1 day before").tag(Int?.some(1440))
                }
                Picker("Repeat", selection: $draft.repeats) {
                    ForEach(EventDraft.Repeat.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
            }
            PopoverCard { TextField("Add Location", text: $draft.location).textFieldStyle(.plain) }
            PopoverCard {
                Picker("Calendar", selection: $draft.calendarTitle) {
                    ForEach(calendars, id: \.title) { c in
                        Label { Text(c.title) } icon: { Image(systemName: "circle.fill").foregroundStyle(Ink.lane(c.hex)) }.tag(c.title)
                    }
                }
                .labelsHidden()
            }
            }
            PopoverCard {
                if !draft.isTask { TextField("Add URL", text: $draft.url).textFieldStyle(.plain) }
                TextField("Add Notes", text: $draft.notes, axis: .vertical).textFieldStyle(.plain).lineLimit(1...5)
            }
            if readOnly {
                Text("This calendar is read-only, so this event can't be changed here.").font(.body(12)).foregroundStyle(Ink.muted)
            }
            if !error.isEmpty { Text(error).font(.body(12)).foregroundStyle(Ink.red) }
            HStack {
                if !readOnly { Button("Delete") { delete() }.buttonStyle(InkButtonStyle()) }
                Spacer()
                Button("Done") { model.eventDraft = nil }.keyboardShortcut(.defaultAction).buttonStyle(InkButtonStyle(primary: true))
            }
        }
        // Event ↔ Task: the rows that come and go fade (SwiftUI's default transition); no movement,
        // since the popover resizes itself at the same moment.
        .animation(.easeOut(duration: 0.15), value: draft.isTask)
        .font(.body(13))
        .disabled(readOnly)
        .padding(14)
        .frame(width: 330)
        .onAppear {
            calendars = model.classes.writableCalendars()
            original = draft
            if draft.isNew { titleFocused = true }
        }
        .onChange(of: draft.isTask) { if draft.isTask { draft.allDay = false } }
        .onChange(of: draft.start) { old, new in if !draft.allDay { draft.end = draft.end.addingTimeInterval(new.timeIntervalSince(old)) } }
        .onDisappear(perform: commit)
    }

    private var color: Color {
        Ink.lane(CourseCode.normalize(draft.title).flatMap { model.store.lane(code: $0)?.colorHex }
                 ?? model.classes.colorHex(calendarTitle: draft.calendarTitle))
    }

    /// Open to-dos with something left to block (themselves or a subtask), soonest due first.
    private var openTasks: [Item] {
        model.store.allItems().filter { $0.kind == .task && $0.parent == nil && !$0.isDone
            && ($0.blockStart == nil || !blockable($0.liveChildren).isEmpty) }
            .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
    }

    private func blockable(_ items: [Item]) -> [Item] { items.filter { !$0.isDone && $0.blockStart == nil } }

    private func pick(_ item: Item) { draft.taskID = item.id; draft.title = item.title }

    /// Apple behaviour: whatever was edited is saved when the editor closes.
    private func commit() {
        guard !deleted, !readOnly, draft != original || draft.isNew else { return }
        if draft.isTask { commitTask(); return }
        do {
            try model.classes.save(draft)
        } catch {
            model.lastError = "Couldn't save to Apple Calendar: \(error.localizedDescription)"
        }
        Task { await model.reloadClasses() }
    }

    /// A task block: blocks the picked to-do, or adds a new one to the planner (so it's in the task lists too).
    /// Editing the picked title away from the to-do's own makes a new task instead of renaming it.
    private func commitTask() {
        let title = draft.title.trimmingCharacters(in: .whitespaces)
        let picked = draft.taskID.flatMap(model.store.item(id:)).flatMap { $0.title == draft.title ? $0 : nil }
        guard picked != nil || !title.isEmpty else { return }
        let item = picked ?? model.add(title, .todo(day: draft.start))
        if picked == nil, !draft.notes.isEmpty { item.notes = draft.notes }
        model.store.schedule(id: item.id, start: draft.start, minutes: max(15, Int(draft.end.timeIntervalSince(draft.start) / 60)))
        model.changed()
    }

    /// Bottom-left Delete, as in Calendar: removes a saved event, or throws away a new one before it's saved.
    private func delete() {
        guard let id = draft.id else { deleted = true; model.eventDraft = nil; return }
        do {
            try model.classes.delete(id: id)
            deleted = true
            model.eventDraft = nil
            Task { await model.reloadClasses() }
        } catch { self.error = error.localizedDescription }
    }
}
