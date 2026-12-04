import SwiftUI
import CalMeCore

/// The term map as one table: course names pinned on top, a row per week, graded work in red, topics short with detail below.
struct TermView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        if let term = model.term, model.store.lanes(in: term).contains(where: { $0.kind == .course }) == false {
            VStack(spacing: 12) {
                Text("\(term.name) has no courses yet").font(.title(20))
                Text("Add them on Courses & terms, or import them from Apple Calendar or a syllabus.").font(.body(14)).foregroundStyle(Ink.muted)
                Button("Add courses") { model.page = .courses }.buttonStyle(InkButtonStyle(primary: true))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let term = model.term {
            let tc = term.calendar
            let courses = model.store.lanes(in: term).filter { $0.kind == .course }
            let current = tc.weekIndex(of: Date())
            GeometryReader { geo in
            // Every column the same width, so cells line up under the pinned course names.
            let col = max(150, (geo.size.width - 132) / CGFloat(max(1, courses.count)))
            // With many courses the columns stop shrinking at 150 pt and the table scrolls sideways instead of
            // cutting courses off the right edge.
            let overflows = 132 + col * CGFloat(courses.count) > geo.size.width + 1
            ScrollViewReader { proxy in
                ScrollView(overflows ? [.vertical, .horizontal] : .vertical) {
                    LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                        Section {
                            ForEach(0...tc.examWeek, id: \.self) { w in
                                TermWeekRow(term: term, courses: courses, week: w, current: current, col: col).id(w)
                            }
                        } header: {
                            HStack(spacing: 0) {
                                Text("Week").font(.body(12, bold: true)).foregroundStyle(Ink.muted).frame(width: 112, alignment: .leading).padding(.leading, 10)
                                ForEach(courses) { lane in
                                    Button { model.openCourse = lane } label: {
                                        HStack(spacing: 6) {
                                            RoundedRectangle(cornerRadius: 3).fill(Color(hex: lane.colorHex)).frame(width: 10, height: 10)
                                            Text(lane.code).font(.body(14, bold: true))
                                        }
                                        .padding(.horizontal, 10).frame(width: col, height: 36, alignment: .leading)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(RowPressStyle(cornerRadius: 6)).hoverHighlight(6)
                                    .accessibilityHint("Opens the course page")
                                }
                            }
                            .background(Ink.ground)
                            .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
                        }
                    }
                    .padding(.bottom, 16)
                }
                // Opens on this week (the week before stays in view for context). Waits one layout pass:
                // a lazy stack can't scroll to a row it hasn't measured yet.
                .task(id: term.id) {
                    try? await Task.sleep(for: .milliseconds(60))
                    proxy.scrollTo(max(0, min(tc.examWeek, current - 1)), anchor: .top)
                }
            }
            }
        } else {
            VStack(spacing: 12) {
                Text("No term yet").font(.title(20))
                Text("The term map lays out every course week by week: topics, and graded work in red.").font(.body(14)).foregroundStyle(Ink.muted)
                Button("Set up your term") { model.page = .courses }.buttonStyle(InkButtonStyle(primary: true))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// One week: its dates on the left (click to plan it on the calendar), one cell per course.
private struct TermWeekRow: View {
    @Environment(AppModel.self) private var model
    let term: Term
    let courses: [Lane]
    let week: Int
    let current: Int
    let col: CGFloat

    var body: some View {
        let tc = term.calendar
        HStack(alignment: .top, spacing: 0) {
            Button {
                model.anchorDate = tc.weekInterval(week).start
                model.selectedTab = .week
                model.page = .calendar
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Week \(week)").font(.body(14, bold: true))
                    Text(tc.weekLabel(week)).font(.body(12)).foregroundStyle(Ink.muted)
                    if week == current { tag("this week") }
                    if week == tc.readingWeek { tag("reading week") }
                    if week == tc.examWeek { tag("exams") }
                }
                .frame(width: 112, alignment: .leading).padding(10)
                .frame(maxHeight: .infinity, alignment: .topLeading)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle(cornerRadius: 6)).hoverHighlight(6)
            .accessibilityHint("Plans this week on the calendar")
            ForEach(courses) { lane in
                TermCell(term: term, lane: lane, week: week)
                    .padding(.horizontal, 10).padding(.vertical, 12)
                    .frame(width: col, alignment: .topLeading)
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(week == current ? Ink.amberSoft : .clear)
        .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
    }

    private func tag(_ text: String) -> some View {
        Text(text).font(.body(11, bold: true)).foregroundStyle(Ink.accent)
    }
}

/// One course in one week: graded work first (red square, weight inline), then topics as a quiet checklist. + on hover.
struct TermCell: View {
    @Environment(AppModel.self) private var model
    let term: Term
    let lane: Lane
    let week: Int
    @State private var hovering = false

    var body: some View {
        let interval = term.calendar.weekInterval(week)
        let graded = model.store.graded(in: interval).filter { $0.lane == lane }
        let sections = model.store.sections(term: term, week: week).filter { $0.lane == lane }
        VStack(alignment: .leading, spacing: 5) {
            ForEach(graded) { TermLine(item: $0, graded: true) }
            if !graded.isEmpty && !sections.isEmpty { Spacer().frame(height: 2) }
            ForEach(sections) { TermLine(item: $0, graded: false) }
            InlineAdd(prompt: "Add a topic", reveal: hovering) { model.add($0, .section(lane: lane, week: week)) }
        }
        .onHover { hovering = $0 }
    }
}

/// A term-map line: clicking anywhere on it ticks it; right-click for details.
private struct TermLine: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let item: Item
    let graded: Bool

    var body: some View {
        let label = item.title.components(separatedBy: " · ").first ?? item.title
        Button { if !item.isDone { Haptics.tick() }; item.setDone(!item.isDone); model.changed() } label: {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Group {
                    if graded { CheckBox(on: item.isDone, ink: Ink.red).scaleEffect(0.85) }
                    else {
                        Circle().strokeBorder(item.isDone ? Ink.accent : Ink.muted, lineWidth: 1.2)
                            .background(Circle().fill(item.isDone ? Ink.accent : .clear).scaleEffect(item.isDone || reduceMotion ? 1 : 0.8))
                            .frame(width: 11, height: 11)
                            .animation(Motion.or(Motion.tick, reduce: reduceMotion), value: item.isDone)
                    }
                }
                .frame(width: 16).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 2 }
                (Text(graded ? item.shortTitle : label)
                    .font(.body(13, bold: graded)).foregroundStyle(graded ? Ink.red : (item.isDone ? Ink.muted : Ink.fg))
                 + Text(graded && !item.weight.isEmpty ? "  \(item.weight)" : "").font(.body(11)).foregroundStyle(Ink.muted))
                    .strikethrough(item.isDone)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 4))
        .hoverHighlight(4)
        .help(item.title)
        .accessibilityLabel(Text(item.title))
        .accessibilityValue(item.isDone ? "done" : "not done")
        .contextMenu {
            Button("Details") { model.inspecting = item }
            Button("Delete", role: .destructive) { model.delete(item) }
        }
    }
}
