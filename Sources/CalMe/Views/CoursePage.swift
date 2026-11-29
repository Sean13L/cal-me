import SwiftUI
import CalMeCore

/// Everything about one course: meetings, the grade-weight bar, rules, links, and every item.
struct CoursePage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let lane: Lane

    var body: some View {
        let _ = model.revision
        let items = model.store.allItems().filter { $0.lane == lane && $0.kind != .section }
            .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
        let next = items.first { $0.kind.isGraded && !$0.isDone && ($0.due ?? .distantPast) >= Date() }
        let finalExam = items.first { $0.kind == .final }

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .firstTextBaseline) {
                    Text(lane.code).font(.title(28))
                        .padding(.horizontal, 12)
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Ink.lane(lane.colorHex), lineWidth: 2))
                    Text(lane.name).font(.body(16, bold: true)).foregroundStyle(Ink.muted)
                    Spacer()
                    Button("Done") { dismiss() }.buttonStyle(InkButtonStyle()).keyboardShortcut(.cancelAction)
                }
                if !lane.meeting.isEmpty { Text(lane.meeting).font(.body(15)) }
                if !lane.grades.isEmpty { GradeBar(parts: lane.grades) }
                HStack(spacing: 12) {
                    stat("Next graded", next.map { $0.shortTitle } ?? "All done", next?.due.map { TimeCopy.format($0, "EEE MMM d") } ?? "")
                    stat("Final exam", finalExam?.due.map { TimeCopy.format($0, "EEE MMM d") } ?? "Not set", finalExam?.weight ?? "")
                }
                if !lane.rules.isEmpty {
                    RailCard(title: "Rules to remember") {
                        Text((try? AttributedString(markdown: lane.rules, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(lane.rules))
                            .font(.body(15)).textSelection(.enabled)
                    }
                }
                if !lane.links.isEmpty {
                    HStack {
                        ForEach(lane.links, id: \.self) { link in
                            if let url = URL(string: link) { Link("Open my \(lane.code) notes", destination: url).font(.body(14, bold: true)) }
                        }
                    }
                }
                RailCard(title: "Everything for \(lane.code)", addLabel: "Add an assessment for \(lane.code)",
                         onAdd: { model.adding = .assessment(laneCode: lane.code) }) {
                    ForEach(items) { item in
                        HStack(alignment: .firstTextBaseline) {
                            CheckRow(item: item, ink: item.kind.isGraded ? Ink.red : Ink.green)
                            Text(item.due.map { TimeCopy.format($0, "MMM d") } ?? "No date").font(.body(13)).foregroundStyle(Ink.muted)
                            WeightPill(text: item.kind.isGraded ? item.weight : "")
                        }
                    }
                }
            }
            .padding(28)
        }
        .frame(minWidth: 760, minHeight: 640)
        .background(WhiteboardBackground())
        .foregroundStyle(Ink.fg)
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
