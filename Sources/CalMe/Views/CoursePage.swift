import SwiftUI
import CalMeCore

/// A course or folder page, in the window: course facts (when it's a course), then its to-dos, graded work and notes.
struct CoursePage: View {
    @Environment(AppModel.self) private var model
    let lane: Lane
    @State private var showPast = false
    @State private var editing = false

    var body: some View {
        let _ = model.revision
        let items = model.store.allItems().filter { $0.lane == lane && $0.kind != .section && $0.parent == nil }
            .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
        let todos = items.filter { $0.kind == .task && !$0.isDone }
        let graded = items.filter { $0.kind.isGraded }
        let notes = model.store.allNotes().filter { $0.lane == lane }
        let next = graded.first { !$0.isDone && ($0.due ?? .distantPast) >= Date() }
        let finalExam = graded.first { $0.kind == .final }

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    RoundedRectangle(cornerRadius: 4).fill(Color(hex: lane.colorHex)).frame(width: 14, height: 14)
                    Text(lane.code).font(.title(28))
                    if lane.name != lane.code { Text(lane.name).font(.body(16, bold: true)).foregroundStyle(Ink.muted) }
                    Spacer()
                    Button {
                        model.ask(lane.kind == .course
                            ? "Help me with \(lane.code): what's coming up and when, what should I prioritise this week, and what do its rules say I should watch for?"
                            : "Look at my \(lane.code) to-dos and calendar: what should I do next, and when do I have time for it?")
                    } label: { Label("Ask AI", systemImage: "sparkles") }
                    .buttonStyle(InkButtonStyle())
                    Button(editing ? "Done" : "Edit details") { withAnimation(Motion.standard) { editing.toggle() }; model.changed() }
                        .buttonStyle(InkButtonStyle(primary: editing))
                }
                if editing { LaneEditor(lane: lane).panelTransition() }
                if lane.kind == .course && !editing {
                    if !lane.meeting.isEmpty { Text(lane.meeting).font(.body(15)) }
                    if !lane.grades.isEmpty { GradeBar(parts: lane.grades) }
                    HStack(spacing: 12) {
                        stat("Next graded", next.map { $0.shortTitle } ?? "All done", next?.due.map { TimeCopy.format($0, "EEE MMM d") } ?? "")
                        stat("Final exam", finalExam?.due.map { TimeCopy.format($0, "EEE MMM d") } ?? "Not set", finalExam?.weight ?? "")
                    }
                    if !lane.links.isEmpty {
                        HStack {
                            ForEach(lane.links, id: \.self) { link in
                                if let url = URL(string: link) { Link("Open my \(lane.code) notes", destination: url).font(.body(14, bold: true)) }
                            }
                        }
                    }
                }
                HStack(alignment: .top, spacing: 16) {
                    VStack(spacing: 14) {
                        RailCard(title: "To-dos", open: { model.tasksFilter = lane.code; model.page = .tasks }) {
                            ForEach(todos) { ItemLine(item: $0, showLane: false) }
                            InlineAdd(prompt: "Add a to-do to \(lane.code)") { model.add($0, .todo(day: nil, lane: lane)) }
                        }
                        RailCard(title: "Notes", open: { model.page = .notes }) {
                            ForEach(notes) { note in
                                Button { model.selectedNote = note; model.page = .notes } label: {
                                    HStack {
                                        Image(systemName: "note.text").foregroundStyle(Ink.muted)
                                        Text(note.title.isEmpty ? "Untitled" : note.title).font(.body(14))
                                        Spacer()
                                        Text(TimeCopy.format(note.updated, "MMM d")).font(.body(12)).foregroundStyle(Ink.muted)
                                    }
                                    .frame(minHeight: 28).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                            InlineAdd(prompt: "New note in \(lane.code)") {
                                model.selectedNote = model.store.addNote(title: $0, lane: lane)
                                model.changed()
                                model.page = .notes
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 14) {
                        if lane.kind == .course || !graded.isEmpty {
                            // Opens on what's ahead; what's done or past folds away (Things' "Logbook" idea).
                            let today = Calendar.current.startOfDay(for: Date())
                            let ahead = graded.filter { !$0.isDone && ($0.due.map { $0 >= today } ?? true) }
                            let past = graded.filter { !ahead.contains($0) }
                            RailCard(title: "Graded work", open: lane.kind == .course ? { model.page = .term } : nil) {
                                if ahead.isEmpty { Text("Nothing graded ahead.").font(.body(13)).foregroundStyle(Ink.muted) }
                                ForEach(ahead) { ItemLine(item: $0, showLane: false) }
                                InlineAdd(prompt: "Add an assessment") { model.add($0, .assessment(lane: lane)) }
                                if !past.isEmpty {
                                    DisclosureGroup("Done and past (\(past.count))", isExpanded: $showPast) {
                                        ForEach(past.reversed()) { ItemLine(item: $0, showLane: false) }
                                    }
                                    .font(.body(13, bold: true)).foregroundStyle(Ink.muted).padding(.top, 6)
                                }
                            }
                        }
                        if !lane.rules.isEmpty {
                            RailCard(title: "Rules to remember") {
                                Text((try? AttributedString(markdown: lane.rules, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(lane.rules))
                                    .font(.body(14)).textSelection(.enabled)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(24)
        }
    }

    private func stat(_ label: String, _ value: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.body(13)).foregroundStyle(Ink.muted)
            Text(value).font(.body(17, bold: true))
            Text(detail).font(.body(13)).foregroundStyle(Ink.muted)
        }
        .padding(12).frame(minWidth: 200, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Ink.surface))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Ink.line))
        .accessibilityElement(children: .combine)
    }
}

struct GradeBar: View {
    let parts: [GradePart]
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(Array(parts.enumerated()), id: \.offset) { i, part in
                        Text("\(part.percent)%").font(.body(12, bold: true))
                            .foregroundStyle(Ink.fg)
                            .frame(width: max(0, geo.size.width * CGFloat(part.percent) / 100 - 2), height: 34)
                            .background(Ink.surface2)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            .frame(height: 34).frame(maxWidth: 720)
            HStack(spacing: 14) {
                ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                    Text("**\(part.percent)%** \(part.name)").font(.body(13)).foregroundStyle(Ink.muted)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Grade weights: " + parts.map { "\($0.name) \($0.percent) percent" }.joined(separator: ", "))
    }
}

/// Inline editor for a course or folder: name, colour, and for courses the meeting times, weights, rules and links.
private struct LaneEditor: View {
    @Environment(AppModel.self) private var model
    @Bindable var lane: Lane
    @State private var grades = ""
    @State private var links = ""

    var body: some View {
        Form {
            TextField(lane.kind == .course ? "Course code" : "Name", text: $lane.code)
            if lane.kind == .course { TextField("Course name", text: $lane.name, prompt: Text("Like Calculus 1")) }
            LabeledContent("Colour") {
                HStack(spacing: 6) {
                    ForEach(AppModel.palette, id: \.self) { hex in
                        Button { lane.colorHex = hex } label: {
                            Circle().fill(Color(hex: hex)).frame(width: 18, height: 18)
                                .overlay(Circle().strokeBorder(Ink.fg, lineWidth: lane.colorHex == hex ? 2 : 0))
                                .frame(width: 26, height: 26).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).accessibilityLabel("Colour \(hex)")
                    }
                }
            }
            if lane.kind == .course {
                TextField("Meets", text: $lane.meeting, prompt: Text("Like Lectures Mon Wed Fri 10:30, MC 2066"))
                TextField("Grade weights", text: $grades, prompt: Text("Like Assignments 20%, Midterm 30%, Final 50%"))
                    .onChange(of: grades) { lane.grades = GradePart.parse(grades) }
                TextField("Links", text: $links, prompt: Text("Course site or notes, separated by spaces"))
                    .onChange(of: links) { lane.links = links.split(separator: " ").map(String.init).filter { URL(string: $0)?.scheme != nil } }
                LabeledContent("Rules to remember") {
                    TextEditor(text: $lane.rules).font(.body(13)).frame(minHeight: 70)
                        .scrollContentBackground(.hidden).background(RoundedRectangle(cornerRadius: 6).fill(Ink.surface2))
                }
            }
            Button(lane.kind == .course ? "Delete course" : "Delete folder", role: .destructive) {
                // Its to-dos and notes stay, unfiled; ⌘Z brings the course back.
                model.openCourse = nil
                model.store.context.delete(lane)
                model.changed()
            }
        }
        .formStyle(.columns)
        .padding(16)
        .frame(maxWidth: 720, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Ink.surface))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Ink.line))
        .onAppear { grades = GradePart.format(lane.grades); links = lane.links.joined(separator: " ") }
    }
}
