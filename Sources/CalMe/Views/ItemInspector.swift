import SwiftUI
import CalMeCore

/// Details for one item, with its course context: weight, coverage, the course's rules, subtasks, notes.
struct ItemInspector: View {
    @Environment(AppModel.self) private var model
    @Bindable var item: Item
    @State private var newSubtask = ""
    @State private var blockMessage = ""

    var body: some View {
        let _ = model.revision
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Title", text: $item.title, axis: .vertical)
                    .font(.hand(24)).textFieldStyle(.plain)
                    .foregroundStyle(item.kind.isGraded ? Ink.red : Ink.fg)
                    .onSubmit { model.changed() }
                facts
                if let lane = item.lane {
                    Button { model.openCourse = lane } label: {
                        Label("\(lane.code) course page", systemImage: "book.closed")
                    }
                    .buttonStyle(InkButtonStyle())
                    if !lane.rules.isEmpty {
                        RailCard(title: "Course rules") {
                            Text(lane.rules).font(.body(13)).lineLimit(8).textSelection(.enabled)
                        }
                    }
                }
                RailCard(title: "Subtasks") {
                    ForEach(item.children) { CheckRow(item: $0, size: 16) }
                    TextField("Add a subtask", text: $newSubtask)
                        .textFieldStyle(.roundedBorder).font(.body(14))
                        .onSubmit(addSubtask)
                }
                HStack {
                    Button(item.blockStart == nil ? "Block time today" : "Move block to next free hour", action: blockTime)
                        .buttonStyle(InkButtonStyle(primary: true))
                    if item.blockStart != nil {
                        Button("Remove block") { model.store.unschedule(id: item.id); model.changed() }.buttonStyle(InkButtonStyle())
                    }
                }
                if !blockMessage.isEmpty { Text(blockMessage).font(.body(13)).foregroundStyle(Ink.muted) }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes").font(.hand(20)).foregroundStyle(Ink.blue)
                    TextEditor(text: $item.notes)
                        .font(.body(14)).scrollContentBackground(.hidden)
                        .frame(minHeight: 140)
                        .padding(6).background(RoundedRectangle(cornerRadius: 8).fill(Ink.surface))
                        .onChange(of: item.notes) { model.changed() }
                }
            }
            .padding(18)
        }
        .background(Ink.ground)
        .foregroundStyle(Ink.fg)
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(item.kind.rawValue.capitalized).font(.body(13, bold: true)).foregroundStyle(Ink.muted)
                WeightPill(text: item.kind.isGraded ? item.weight : "")
            }
            if let due = item.due {
                Text("Due \(TimeCopy.format(due, "EEEE, MMM d"))\(item.dueHasTime ? " at \(TimeCopy.time(due))" : "")").font(.body(14))
            } else {
                Text("In the Inbox, no day yet").font(.body(14)).foregroundStyle(Ink.muted)
            }
            if !item.coverage.isEmpty { Text("Covers \(item.coverage)").font(.body(14)) }
            if let start = item.blockStart {
                Text("Blocked \(TimeCopy.format(start, "EEE")) \(TimeCopy.time(start)), \(item.blockMinutes) min").font(.body(14))
            }
        }
    }

    private func addSubtask() {
        let title = newSubtask.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let child = Item(title: title, due: item.due, scope: item.scope)
        child.lane = item.lane
        model.store.insert(child)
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

/// Undated work, waiting for a day.
struct InboxPopover: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let inbox = model.store.inbox()
        VStack(alignment: .leading, spacing: 8) {
            Text("Inbox").font(.hand(24)).foregroundStyle(Ink.blue)
            if inbox.isEmpty {
                Text("Nothing waiting. Undated tasks land here.").font(.hand(17)).foregroundStyle(Ink.muted)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(inbox) { item in
                        HStack {
                            CheckRow(item: item)
                            Menu("Pick a day") {
                                ForEach(0..<8, id: \.self) { offset in
                                    let day = Calendar.current.date(byAdding: .day, value: offset, to: Date())!
                                    Button(offset == 0 ? "Today" : TimeCopy.format(day, "EEEE, MMM d")) {
                                        item.scope = .day
                                        model.store.moveToDay([item], day: day)
                                        model.changed()
                                    }
                                }
                            }
                            .fixedSize()
                        }
                    }
                }
            }
            .frame(maxHeight: 420)
        }
        .padding(16)
        .frame(width: 420)
        .background(Ink.ground)
        .foregroundStyle(Ink.fg)
    }
}
