import SwiftUI
import CalMeCore

/// The term map as a calendar: courses × weeks (or a week-by-week spine), red graded, green sections.
struct TermView: View {
    @Environment(AppModel.self) private var model
    @State private var byWeek = false

    var body: some View {
        let _ = model.revision
        if let term = model.term {
            let tc = term.calendar
            let courses = model.store.lanes(in: term).filter { $0.kind == .course }
            let current = tc.weekIndex(of: Date())
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Picker("Layout", selection: $byWeek) {
                        Text("By course").tag(false)
                        Text("By week").tag(true)
                    }
                    .pickerStyle(.segmented).labelsHidden().fixedSize()
                    Text("Red is graded, green is taught. Click a week to plan it.").font(.body(13)).foregroundStyle(Ink.muted)
                }
                if byWeek {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 12) {
                                ForEach(0...tc.examWeek, id: \.self) { w in
                                    VStack(alignment: .leading, spacing: 6) {
                                        weekHead(tc, w, current: current)
                                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), alignment: .top)], alignment: .leading, spacing: 8) {
                                            ForEach(courses) { lane in
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(lane.code).font(.title(14)).padding(.horizontal, 6)
                                                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Ink.lane(lane.colorHex), lineWidth: 2))
                                                    TermCell(term: term, lane: lane, week: w)
                                                }
                                            }
                                        }
                                    }
                                    .id(w)
                                }
                            }
                        }
                        .onAppear { proxy.scrollTo(max(0, current), anchor: .top) }
                    }
                } else {
                    // Five weeks at a time, paged with the top bar's arrows; course names stay pinned.
                    let anchor = tc.weekIndex(of: model.anchorDate)
                    let first = min(max(0, anchor - 1), max(0, tc.examWeek - 4))
                    let weeks = Array(first...min(tc.examWeek, first + 4))
                    ScrollView {
                        Grid(alignment: .topLeading, horizontalSpacing: 10, verticalSpacing: 14) {
                            GridRow {
                                Color.clear.frame(width: 120, height: 1)
                                ForEach(weeks, id: \.self) { w in weekHead(tc, w, current: current).frame(maxWidth: .infinity, alignment: .leading) }
                            }
                            ForEach(courses) { lane in
                                GridRow {
                                    Button { model.openCourse = lane } label: {
                                        Text(lane.code).font(.title(16)).fixedSize()
                                            .padding(.horizontal, 10)
                                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Ink.lane(lane.colorHex), lineWidth: 2))
                                    }
                                    .buttonStyle(.plain)
                                    .frame(width: 120, alignment: .leading)
                                    .accessibilityHint("Opens the course page")
                                    ForEach(weeks, id: \.self) { w in
                                        TermCell(term: term, lane: lane, week: w)
                                            .padding(8)
                                            .frame(maxWidth: .infinity, alignment: .topLeading)
                                            // Past weeks dim their card, never their text (keeps AA contrast).
                                            .background(RoundedRectangle(cornerRadius: 10).fill(Ink.surface.opacity(w < current ? 0.35 : 0.8))
                                                .overlay(RoundedRectangle(cornerRadius: 10).fill(w == current ? Ink.amber.opacity(0.07) : .clear)))
                                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(w == current ? Ink.amber : Ink.line.opacity(w < current ? 0.5 : 1),
                                                                                                     style: StrokeStyle(lineWidth: w == current ? 2 : 1, dash: w == current || w == tc.readingWeek ? [6, 4] : [])))
                                    }
                                }
                            }
                        }
                        .padding(.bottom, 16)
                    }
                }
            }
        } else {
            Text("No term yet. Add one in Settings › Term.").font(.body(15)).foregroundStyle(Ink.muted).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func weekHead(_ tc: TermCalendar, _ w: Int, current: Int) -> some View {
        Button {
            model.anchorDate = tc.weekInterval(w).start
            model.page = .calendar
            model.selectedTab = .week
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(tc.weekLabel(w)).font(.body(15, bold: true)).foregroundStyle(Ink.blue).lineLimit(1).fixedSize()
                if w == current { tag("this week", filled: true) }
                if w == tc.examWeek { tag("exams", filled: false) }
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows this week on the board")
    }

    private func tag(_ text: String, filled: Bool) -> some View {
        Text(text).font(.body(11, bold: true))
            .foregroundStyle(filled ? Ink.onAccent : Ink.amber)
            .padding(.horizontal, 8)
            .background(Capsule().fill(filled ? Ink.amber : .clear))
            .overlay(Capsule().strokeBorder(Ink.amber))
    }
}

/// One course in one week: graded items in red (tickable), then green lecture sections (tickable).
struct TermCell: View {
    @Environment(AppModel.self) private var model
    let term: Term
    let lane: Lane
    let week: Int

    var body: some View {
        let interval = term.calendar.weekInterval(week)
        let graded = model.store.graded(in: interval).filter { $0.lane == lane }
        let sections = model.store.sections(term: term, week: week).filter { $0.lane == lane }
        let groups = Dictionary(grouping: sections, by: \.group)
        let order = sections.map(\.group).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }

        VStack(alignment: .leading, spacing: 4) {
            if week == term.readingWeek {
                Text("Reading week, no classes").font(.body(13, bold: true)).foregroundStyle(Ink.amber)
            }
            ForEach(graded) { item in
                VStack(alignment: .leading, spacing: 0) {
                    CheckRow(item: item, ink: Ink.red, lineLimit: nil)
                    if item.kind == .final || item.kind == .midterm || item.kind == .test {
                        WeightPill(text: item.weight).padding(.leading, 26)
                    }
                }
            }
            ForEach(order, id: \.self) { group in
                if !group.isEmpty { Text(group).font(.body(12, bold: true)).foregroundStyle(Ink.muted) }
                ForEach(groups[group] ?? []) { section in
                    CheckRow(item: section, size: 13, lineLimit: nil)
                }
            }
            Button { model.adding = .section(laneCode: lane.code, week: week) } label: {
                Label(graded.isEmpty && sections.isEmpty ? "Add a topic" : "Add", systemImage: "plus").font(.body(12))
            }
            .buttonStyle(.borderless).foregroundStyle(Ink.muted)
            .accessibilityLabel("Add a topic to \(lane.code) for this week")
        }
    }
}
