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
                    ColourBox(lane: lane)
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
                }
                HStack(alignment: .top, spacing: 16) {
                    VStack(spacing: 14) {
                        RailCard(title: "To-dos", open: { model.tasksFilter = lane.code; model.page = .tasks }) {
                            ForEach(todos) { ItemLine(item: $0, showLane: false) }
                            AddWithDetails(prompt: "Add a to-do to \(lane.code)") { model.add($0, .todo(day: nil, lane: lane)) }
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
                                .buttonStyle(RowPressStyle(cornerRadius: 5)).hoverHighlight(5)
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
                        MaterialsCard(lane: lane)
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
        .surface(12)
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

    var body: some View {
        Form {
            TextField(lane.kind == .course ? "Course code" : "Name", text: $lane.code)
            if lane.kind == .course { TextField("Course name", text: $lane.name, prompt: Text("Like Calculus 1")) }
            LabeledContent("Colour") {
                ColourSwatches(lane: lane)
            }
            if lane.kind == .course {
                TextField("Meets", text: $lane.meeting, prompt: Text("Like Lectures Mon Wed Fri 10:30, Room 101"))
                TextField("Grade weights", text: $grades, prompt: Text("Like Assignments 20%, Midterm 30%, Final 50%"))
                    .onChange(of: grades) { lane.grades = GradePart.parse(grades) }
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
        .surface(10)
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Ink.line))
        .onAppear { grades = GradePart.format(lane.grades) }
    }
}

/// Textbooks, the course site, lecture notes: named links that open in the browser. Paste a link, optionally
/// with a name before it ("Stewart textbook https://…"); right-click to rename or remove.
private struct MaterialsCard: View {
    @Environment(AppModel.self) private var model
    @Bindable var lane: Lane
    @State private var renaming: Int?
    @State private var newName = ""

    var body: some View {
        let links = lane.links.compactMap(CourseLink.decode)
        RailCard(title: "Materials") {
            ForEach(Array(links.enumerated()), id: \.offset) { i, link in
                if renaming == i {
                    TextField("Name", text: $newName).textFieldStyle(.roundedBorder).font(.body(13))
                        .onSubmit { rename(i, link) }.onExitCommand { renaming = nil }
                } else {
                    Link(destination: link.url) {
                        HStack(spacing: 8) {
                            Image(systemName: icon(link)).foregroundStyle(Ink.accent).frame(width: 26)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(link.title).font(.body(14)).foregroundStyle(Ink.fg).lineLimit(1)
                                Text(link.url.host ?? link.url.absoluteString).font(.body(11)).foregroundStyle(Ink.muted).lineLimit(1)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(Ink.muted)
                        }
                        .frame(minHeight: 32).contentShape(Rectangle())
                    }
                    .buttonStyle(.row)
                    .hoverHighlight()
                    .help(link.url.absoluteString)
                    .contextMenu {
                        Button("Rename") { newName = link.title; renaming = i }
                        Button("Copy link") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(link.url.absoluteString, forType: .string) }
                        Button("Remove", role: .destructive) { lane.links.removeAll { CourseLink.decode($0) == link }; model.changed() }
                    }
                }
            }
            InlineAdd(prompt: "Add a textbook or link: name, then paste the URL") { typed in
                guard let link = CourseLink.parse(typed) else { return }
                lane.links.append(link.stored)
                model.changed()
            }
        }
    }

    private func rename(_ i: Int, _ link: CourseLink) {
        let name = newName.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty, let index = lane.links.firstIndex(where: { CourseLink.decode($0) == link }) {
            lane.links[index] = CourseLink(title: name, url: link.url).stored
            model.changed()
        }
        renaming = nil
    }

    private func icon(_ link: CourseLink) -> String {
        let t = (link.title + " " + link.url.absoluteString).lowercased()
        if t.contains("textbook") || t.contains("book") || t.hasSuffix(".pdf") { return "book.closed" }
        if t.contains("youtube") || t.contains("video") || t.contains("lecture") { return "play.rectangle" }
        if t.contains("piazza") || t.contains("discord") || t.contains("forum") { return "bubble.left.and.bubble.right" }
        return "link"
    }
}

/// The course's colour square; click it to pick another colour.
private struct ColourBox: View {
    let lane: Lane
    @State private var open = false
    var body: some View {
        Button { open.toggle() } label: {
            RoundedRectangle(cornerRadius: 4).fill(Color(hex: lane.colorHex)).frame(width: 14, height: 14)
                .padding(4).contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 5))
        .hoverHighlight(5)
        .help("Change colour")
        .accessibilityLabel("Colour for \(lane.code)")
        .popover(isPresented: $open, arrowEdge: .bottom) { ColourSwatches(lane: lane) { open = false }.padding(10) }
    }
}

/// One row of the current palette's colours (the current one ringed), then any colour from the system picker.
struct ColourSwatches: View {
    @Environment(AppModel.self) private var model
    let lane: Lane
    var picked: () -> Void = {}
    var body: some View {
        HStack(spacing: 6) {
            ForEach(AppModel.palette, id: \.self) { hex in
                Button { lane.colorHex = hex; model.changed(); picked() } label: {
                    Circle().fill(Color(hex: hex)).frame(width: 18, height: 18)
                        .overlay(Circle().strokeBorder(Ink.fg, lineWidth: lane.colorHex == hex ? 2 : 0))
                        .frame(width: 26, height: 26).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityLabel("Colour \(hex)")
                .accessibilityAddTraits(lane.colorHex == hex ? .isSelected : [])
            }
            Divider().frame(height: 18)
            // Any colour; it stays when you switch palettes. Doesn't close the popover, so you can keep adjusting.
            ColorPicker("Any colour", selection: Binding(get: { Color(hex: lane.colorHex) },
                                                          set: { lane.colorHex = $0.hex; model.changed() }),
                        supportsOpacity: false)
                .labelsHidden().help("Pick any colour")
        }
    }
}
