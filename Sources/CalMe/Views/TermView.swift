import SwiftUI
import CalMeCore

/// The term map as one table: course names pinned on top, a row per week, graded work in red, topics short with detail below.
struct TermView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        if let term = model.term {
            let tc = term.calendar
            let courses = model.store.lanes(in: term).filter { $0.kind == .course }
            let current = tc.weekIndex(of: Date())
            GeometryReader { geo in
            // Every column the same width, so cells line up under the pinned course names.
            let col = max(150, (geo.size.width - 132) / CGFloat(max(1, courses.count)))
            ScrollViewReader { proxy in
                ScrollView {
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
                                    .buttonStyle(.plain)
                                    .accessibilityHint("Opens the course page")
                                }
                            }
                            .background(Ink.ground)
                            .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
                        }
                    }
                    .padding(.bottom, 16)
                }
                .onAppear { proxy.scrollTo(max(0, tc.weekIndex(of: model.anchorDate)), anchor: .top) }
                .onChange(of: model.anchorDate) { proxy.scrollTo(max(0, min(tc.examWeek, tc.weekIndex(of: model.anchorDate))), anchor: .top) }
            }
            }
        } else {
            Text("No term yet. Add one in Courses & terms.").font(.body(15)).foregroundStyle(Ink.muted).frame(maxWidth: .infinity, maxHeight: .infinity)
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
            .buttonStyle(.plain)
            .accessibilityHint("Plans this week on the calendar")
            ForEach(courses) { lane in
                TermCell(term: term, lane: lane, week: week)
                    .padding(10)
                    .frame(width: col, alignment: .topLeading)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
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

/// One course in one week: graded items first (red), then topics. + appears on hover.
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
        VStack(alignment: .leading, spacing: 2) {
            ForEach(graded) { item in
                VStack(alignment: .leading, spacing: 0) {
                    CheckRow(item: item, size: 13, showLane: false)
                    if [.final, .midterm, .test].contains(item.kind) { WeightPill(text: item.weight).padding(.leading, 32) }
                }
            }
            ForEach(sections) { CheckRow(item: $0, size: 13, showLane: false, splitDetail: true) }
            InlineAdd(prompt: "Add a topic") { model.add($0, .section(lane: lane, week: week)) }
                .opacity(hovering ? 1 : 0)
        }
        .onHover { hovering = $0 }
    }
}
