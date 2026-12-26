import SwiftUI
import CalMeCore

/// Goals, their sub-goals and the tasks attached to each.
struct GoalsPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(model.store.rootGoals()) { GoalRow(goal: $0) }
                InlineAdd(prompt: "New goal") { title in
                    model.store.insert(Goal(title: title.trimmingCharacters(in: .whitespaces)))
                    model.changed()
                }
            }
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(20)
    }
}

private struct GoalRow: View {
    @Environment(AppModel.self) private var model
    let goal: Goal
    @State private var open = true
    @State private var title = ""
    @State private var confirming = false
    @FocusState private var editing: Bool

    var body: some View {
        let _ = model.revision
        let p = goal.progress
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Button { open.toggle() } label: {
                    Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                        .rotationEffect(.degrees(open ? 90 : 0)).frame(width: 18, height: 24).contentShape(Rectangle())
                }
                .buttonStyle(RowPressStyle(cornerRadius: 5)).hoverHighlight(5).foregroundStyle(Ink.muted)
                .accessibilityLabel("Contents of \(goal.title)").accessibilityValue(open ? "expanded" : "collapsed")
                Button {
                    if !goal.isDone { Haptics.tick() }
                    goal.completedAt = goal.isDone ? nil : Date()
                    model.changed()
                } label: {
                    CheckBox(on: goal.isDone, ink: Ink.accent).frame(width: 26, height: 24).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(goal.title).accessibilityValue(goal.isDone ? "done" : "not done")
                if goal.isDone {
                    // A text field can't be struck through; untick to rename.
                    Text(goal.title).font(.body(15, bold: true)).strikethrough().foregroundStyle(Ink.muted)
                } else {
                TextField("Goal", text: $title).textFieldStyle(.plain).font(.body(15, bold: true))
                    .focused($editing)
                    .onSubmit(rename)
                    .onChange(of: editing) { if !editing { rename() } }
                    .onChange(of: goal.title, initial: true) { title = goal.title }
                }
                Spacer(minLength: 8)
                if p.total > 0 {
                    ProgressView(value: Double(p.done), total: Double(p.total)).frame(width: 90)
                        .accessibilityLabel("Progress of \(goal.title)").accessibilityValue("\(p.done) of \(p.total) tasks done")
                    Text("\(p.done)/\(p.total)").font(.body(12)).foregroundStyle(Ink.muted).accessibilityHidden(true)
                } else {
                    Text("No tasks").font(.body(12)).foregroundStyle(Ink.muted)
                }
                if let target = goal.target {
                    DatePicker("Target date", selection: Binding(get: { target }, set: { goal.target = $0; model.changed() }),
                               displayedComponents: .date).labelsHidden().fixedSize()
                    Button { goal.target = nil; model.changed() } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(Ink.muted).accessibilityLabel("Clear target date")
                } else {
                    Button("Add date") { goal.target = Calendar.current.startOfDay(for: Date()); model.changed() }
                        .buttonStyle(.borderless).font(.body(12))
                }
                Button { confirming = true } label: { Image(systemName: "trash") }
                    .buttonStyle(.plain).foregroundStyle(Ink.muted).accessibilityLabel("Delete \(goal.title)")
                    .confirmationDialog("Delete “\(goal.title)” and its sub-goals?", isPresented: $confirming) {
                        Button("Delete", role: .destructive) { model.store.delete(goal); model.changed() }
                    } message: { Text("Its tasks are kept.") }
            }
            if open {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(goal.liveTasks) { ItemLine(item: $0) }
                    AddWithDetails(prompt: "New task") { text in
                        let item = model.add(text, .todo(day: nil, lane: nil))
                        item.goal = goal
                        return item
                    }
                    ForEach(goal.subgoals) { GoalRow(goal: $0) }
                    InlineAdd(prompt: "New sub-goal") { text in
                        let sub = Goal(title: text.trimmingCharacters(in: .whitespaces))
                        model.store.insert(sub)
                        sub.parent = goal
                        model.changed()
                    }
                }
                .padding(.leading, 26)
            }
        }
    }

    private func rename() {
        let new = title.trimmingCharacters(in: .whitespaces)
        guard !new.isEmpty else { title = goal.title; return }
        guard new != goal.title else { return }
        goal.title = new
        model.changed()
    }
}
