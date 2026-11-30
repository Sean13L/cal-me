import SwiftUI
import CalMeCore

/// Month grid with graded work in red ink, plus the month's own task strip.
struct MonthView: View {
    @Environment(AppModel.self) private var model
    private let cal = Calendar.current

    var body: some View {
        let _ = model.revision
        let month = cal.dateInterval(of: .month, for: model.anchorDate)!
        let gridStart = model.store.weekInterval(of: month.start).start
        let monthTasks = model.store.monthList(monthOf: model.anchorDate)

        VStack(alignment: .leading, spacing: 12) {
            RailCard(title: "This month") {
                if monthTasks.isEmpty {
                    Text("No month goals yet. Type one with \"this month\" in quick add.")
                        .font(.body(13)).foregroundStyle(Ink.muted)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), alignment: .leading)], alignment: .leading) {
                    ForEach(monthTasks) { CheckRow(item: $0) }
                }
            }
            HStack(spacing: 8) {
                ForEach(["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"], id: \.self) {
                    Text($0).font(.body(13, bold: true)).foregroundStyle(Ink.blue).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(0..<6, id: \.self) { week in
                    GridRow {
                        ForEach(0..<7, id: \.self) { i in
                            let day = cal.date(byAdding: .day, value: week * 7 + i, to: gridStart)!
                            MonthCell(day: day, inMonth: month.contains(day))
                        }
                    }
                }
            }
        }
        .padding(.bottom, 16)
    }
}

private struct MonthCell: View {
    @Environment(AppModel.self) private var model
    let day: Date
    let inMonth: Bool

    var body: some View {
        let interval = Calendar.current.dateInterval(of: .day, for: day)!
        let graded = model.store.graded(in: interval)
        let tasks = model.store.dayList(day)
        let today = Calendar.current.isDateInToday(day)

        VStack(alignment: .leading, spacing: 2) {
            Text(TimeCopy.format(day, "d")).font(.body(14, bold: true)).foregroundStyle(today ? Ink.amber : Ink.fg)
            ForEach(graded.prefix(3)) { item in
                Text([item.lane?.code.replacingOccurrences(of: " ", with: ""), item.shortTitle].compactMap { $0 }.joined(separator: " "))
                    .font(.body(12, bold: true)).foregroundStyle(Ink.red).lineLimit(1)
                    .strikethrough(item.isDone)
            }
            if !tasks.isEmpty {
                Text("\(tasks.filter(\.isDone).count) of \(tasks.count) ticks").font(.body(12)).foregroundStyle(Ink.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Ink.surface.opacity(inMonth ? 0.85 : 0.35)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(today ? Ink.amber : Ink.line,
                                                                 style: StrokeStyle(lineWidth: today ? 2 : 1, dash: today ? [6, 4] : [])))
        .contentShape(Rectangle())
        .hoverHighlight(10)
        .onTapGesture { model.anchorDate = day; model.selectedTab = .day }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
