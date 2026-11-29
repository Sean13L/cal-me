import SwiftUI
import CalMeCore

/// A course or folder page, in the window: course facts (when it's a course), then its to-dos, graded work and notes.
struct CoursePage: View {
    @Environment(AppModel.self) private var model
    let lane: Lane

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
                }
                if lane.kind == .course {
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
                        RailCard(title: "To-dos") {
                            ForEach(todos) { item in
                                HStack(alignment: .top) {
                                    CheckRow(item: item)
                                    if let due = item.due { Text(TimeCopy.format(due, "MMM d")).font(.body(12)).foregroundStyle(Ink.muted).padding(.top, 5) }
                                }
                            }
                            InlineAdd(prompt: "Add a to-do to \(lane.code)") { model.add($0, .todo(day: nil, lane: lane)) }
                        }
                        RailCard(title: "Notes") {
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
                            RailCard(title: "Graded work") {
                                ForEach(graded) { item in
                                    HStack(alignment: .top) {
                                        CheckRow(item: item)
                                        WeightPill(text: item.weight).padding(.top, 4)
                                        Text(item.due.map { TimeCopy.format($0, "MMM d") } ?? "No date").font(.body(12)).foregroundStyle(Ink.muted).padding(.top, 5)
                                    }
                                }
                                InlineAdd(prompt: "Add an assessment") { model.add($0, .assessment(lane: lane)) }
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
                            .foregroundStyle(i == 0 ? Ink.onAccent : Ink.fg)
                            .frame(width: max(0, geo.size.width * CGFloat(part.percent) / 100 - 2), height: 34)
                            .background(i == 0 ? Ink.blue : Ink.blue.opacity(0.24))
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
