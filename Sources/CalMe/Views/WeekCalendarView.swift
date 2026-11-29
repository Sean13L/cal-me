import SwiftUI
import CalMeCore

/// Apple Calendar-style week: day headings, an all-day row, and a scrolling 24-hour grid.
struct WeekCalendarView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let start = model.store.weekInterval(of: model.anchorDate).start
        let days = (0..<7).map { Calendar.current.date(byAdding: .day, value: $0, to: start)! }
        CalendarDays(days: days)
    }
}

/// Shared by Week (7 days) and Today (1 day).
struct CalendarDays: View {
    @Environment(AppModel.self) private var model
    let days: [Date]
    private let hourHeight: CGFloat = 46

    var body: some View {
        VStack(spacing: 0) {
            // Day view: the page title already says which day it is.
            if days.count > 1 {
                HStack(spacing: 0) {
                    Color.clear.frame(width: 56, height: 1)
                    ForEach(days, id: \.self) { day in
                        Button { model.selectedDay = day } label: { DayHeading(day: day, selected: Calendar.current.isDate(day, inSameDayAs: model.selectedDay)) }
                            .buttonStyle(.plain).frame(maxWidth: .infinity)
                            .accessibilityHint("Shows this day's to-dos in the side panel")
                    }
                }
                .padding(.bottom, 4)
            }
            HStack(alignment: .top, spacing: 0) {
                Text("all-day").font(.body(11)).foregroundStyle(Ink.muted).frame(width: 52, alignment: .trailing).padding(.trailing, 4).padding(.top, 6)
                ForEach(days, id: \.self) { day in AllDayCell(day: day).frame(maxWidth: .infinity) }
            }
            .background(Ink.surface)
            .overlay(alignment: .top) { Rectangle().fill(Ink.line).frame(height: 1) }
            .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
            ScrollViewReader { proxy in
                ScrollView {
                    HStack(alignment: .top, spacing: 0) {
                        HourGutter(hourHeight: hourHeight).padding(.trailing, 4)
                        ForEach(days, id: \.self) { day in
                            let interval = Calendar.current.dateInterval(of: .day, for: day)!
                            let items = Array(Set(model.store.items(dueIn: interval) + model.store.items(blockedIn: interval)))
                            HourGrid(day: day, blocks: BoardLayout.blocks(day: day, events: model.events, items: items), hourHeight: hourHeight)
                                .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
                        }
                    }
                    .padding(.top, 8)
                }
                // Opens at now (an hour of context above) when today is showing, else at the start of the day.
                .task(id: days.first) {
                    try? await Task.sleep(for: .milliseconds(60))
                    let showsToday = days.contains { Calendar.current.isDateInToday($0) }
                    let start = UserDefaults.standard.object(forKey: "dayStart") as? Int ?? 8
                    let hour = showsToday ? Calendar.current.component(.hour, from: Date()) - 1 : start - 1
                    proxy.scrollTo(min(max(0, hour), HourGrid.hours - 10), anchor: .top)
                }
            }
        }
    }
}

private struct DayHeading: View {
    let day: Date
    let selected: Bool
    var body: some View {
        let today = Calendar.current.isDateInToday(day)
        HStack(spacing: 4) {
            Text(TimeCopy.shortDay(day)).foregroundStyle(Ink.muted)
            Text(TimeCopy.format(day, "d")).fontWeight(.semibold)
                .foregroundStyle(today ? Ink.onAccent : Ink.fg)
                .padding(.horizontal, today ? 7 : 0).padding(.vertical, 1)
                .background(Capsule().fill(today ? Ink.todayPill : .clear))
        }
        .font(.body(14))
        .padding(.vertical, 4).padding(.horizontal, 8)
        .background(RoundedRectangle(cornerRadius: 6).fill(selected ? Ink.surface2 : .clear))
    }
}

/// One day's all-day events and untimed graded work; click empty space to add an all-day event.
private struct AllDayCell: View {
    @Environment(AppModel.self) private var model
    let day: Date
    var body: some View {
        let interval = Calendar.current.dateInterval(of: .day, for: day)!
        let row = BoardLayout.allDay(day: day, events: model.events, items: model.store.items(dueIn: interval))
        VStack(alignment: .leading, spacing: 2) {
            ForEach(row) { block in
                BlockView(block: block, hourHeight: 20, color: model.color(for: block), compact: true).frame(height: 20)
            }
        }
        .padding(3)
        .frame(maxWidth: .infinity, minHeight: 28, alignment: .topLeading)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            let start = Calendar.current.startOfDay(for: day)
            model.eventDraft = EventDraft(start: start, end: start, allDay: true, calendarTitle: model.classes.defaultCalendarTitle)
        }
        .onTapGesture { model.selectedEventID = nil }
        .popover(isPresented: Binding(get: { model.eventDraft.map { $0.isNew && $0.allDay && Calendar.current.isDate($0.start, inSameDayAs: day) } ?? false },
                                      set: { if !$0 { model.eventDraft = nil } }), arrowEdge: .bottom) {
            if let d = model.eventDraft { EventPopover(draft: d).environment(model) }
        }
        .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
    }
}

