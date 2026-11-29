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
            HStack(spacing: 0) {
                Color.clear.frame(width: 56, height: 1)
                ForEach(days, id: \.self) { day in
                    Button { model.selectedDay = day } label: { DayHeading(day: day, selected: Calendar.current.isDate(day, inSameDayAs: model.selectedDay)) }
                        .buttonStyle(.plain).frame(maxWidth: .infinity)
                        .accessibilityHint("Shows this day's to-dos in the side panel")
                }
            }
            .padding(.bottom, 4)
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
                .onAppear { proxy.scrollTo(6, anchor: .top) } // opens on the morning, with 7 AM fully visible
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
                BlockView(block: block, hourHeight: 20, color: color(block), compact: true).frame(height: 20)
            }
        }
        .padding(3)
        .frame(maxWidth: .infinity, minHeight: 28, alignment: .topLeading)
        .contentShape(Rectangle())
        .onTapGesture {
            let start = Calendar.current.startOfDay(for: day)
            model.eventDraft = EventDraft(start: start, end: start, allDay: true, calendarTitle: model.classes.defaultCalendarTitle)
        }
        .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
    }
    private func color(_ b: BoardBlock) -> Color {
        b.laneCode.flatMap { model.store.lane(code: $0)?.colorHex }.map { Color(hex: $0) } ?? (b.kind == .graded ? Ink.red : Color(hex: "#A9B4C9"))
    }
}

/// Add or edit an Apple Calendar event. Saved straight to Apple Calendar, so it syncs to the iPhone.
struct EventEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var draft: EventDraft
    @State private var error = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(draft.id == nil ? "New event" : "Edit event").font(.title(20))
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 18)) }
                    .buttonStyle(.borderless).foregroundStyle(Ink.muted).keyboardShortcut(.cancelAction).accessibilityLabel("Close")
            }
            TextField("Title", text: $draft.title).textFieldStyle(.roundedBorder).font(.body(15))
            Toggle("All day", isOn: $draft.allDay)
            DatePicker("Starts", selection: $draft.start, displayedComponents: draft.allDay ? [.date] : [.date, .hourAndMinute])
            if !draft.allDay {
                DatePicker("Ends", selection: $draft.end, in: draft.start..., displayedComponents: [.date, .hourAndMinute])
            }
            Picker("Calendar", selection: $draft.calendarTitle) {
                ForEach(model.classes.writableCalendarTitles(), id: \.self) { Text($0).tag($0) }
            }
            if !error.isEmpty { Text(error).font(.body(13)).foregroundStyle(Ink.red) }
            HStack {
                if let id = draft.id {
                    Button("Delete event", role: .destructive) {
                        do { try model.classes.delete(id: id); finish() } catch { self.error = error.localizedDescription }
                    }
                }
                Spacer()
                Button("Cancel") { dismiss() }
                Button(draft.id == nil ? "Add" : "Save", action: save).keyboardShortcut(.defaultAction)
                    .disabled(draft.title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Text("Saved to Apple Calendar, so it shows on your iPhone too.").font(.body(12)).foregroundStyle(Ink.muted)
        }
        .padding(20)
        .frame(width: 420)
        .onChange(of: draft.start) { old, new in if !draft.allDay { draft.end = draft.end.addingTimeInterval(new.timeIntervalSince(old)) } }
    }

    private func save() {
        let cal = Calendar.current
        let start = draft.allDay ? cal.startOfDay(for: draft.start) : draft.start
        let end = draft.allDay ? cal.date(byAdding: .day, value: 1, to: start)! : draft.end
        do {
            try model.classes.save(id: draft.id, title: draft.title, start: start, end: end, allDay: draft.allDay, calendarTitle: draft.calendarTitle)
            finish()
        } catch {
            self.error = "Couldn't save to Apple Calendar: \(error.localizedDescription)"
        }
    }

    private func finish() {
        Task { await model.reloadClasses() }
        dismiss()
    }
}
