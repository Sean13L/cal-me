import SwiftUI
import CalMeCore

/// A day as a pill ("Mon, Dec 7"). Click it for quick picks, a typed date and a month to click; picking closes it.
/// The time of day in `date` is kept.
struct DayField: View {
    @Binding var date: Date
    @State private var open = false

    var body: some View {
        Button { open.toggle() } label: { FieldPill(text: TimeCopy.format(date, "EEE, MMM d"), icon: "calendar") }
            .buttonStyle(PillPressStyle()).hoverHighlight(7)
            .accessibilityLabel("Date, \(TimeCopy.format(date, "EEEE, MMMM d"))").accessibilityHint("Opens a date picker")
            .popover(isPresented: $open, arrowEdge: .bottom) { DayPopover(date: $date) { open = false } }
    }
}

/// A time as a pill ("4:05 pm"). Click it to type a time or pick from a 15-minute list, as in Calendar.
/// With `from`, it's an end time: the list starts there and shows each slot's length. With `clear`, it offers "No time".
struct TimeField: View {
    @Binding var date: Date
    var from: Date? = nil
    var clear: (() -> Void)? = nil
    @State private var open = false

    var body: some View {
        Button { open.toggle() } label: { FieldPill(text: TimeCopy.format(date, "h:mm a"), icon: "clock") }
            .buttonStyle(PillPressStyle()).hoverHighlight(7)
            .accessibilityLabel("Time, \(TimeCopy.time(date))").accessibilityHint("Opens a time picker")
            .popover(isPresented: $open, arrowEdge: .bottom) { TimePopover(date: $date, from: from, clear: clear) { open = false } }
    }
}

/// A task's due date in one row: day pill, then a time pill or "Add time". Shared by the details panel and the task popover.
struct DueFields: View {
    @Bindable var item: Item
    var changed: () -> Void = {}
    private var cal: Calendar { .current }

    var body: some View {
        if let due = item.due {
            HStack(spacing: 6) {
                DayField(date: Binding(get: { due }, set: { item.due = $0; changed() }))
                if item.dueHasTime {
                    TimeField(date: Binding(get: { item.due ?? due }, set: { item.due = $0; changed() }),
                              clear: { item.dueHasTime = false; item.due = cal.startOfDay(for: due); changed() })
                } else {
                    Button("Add Time") {
                        item.dueHasTime = true
                        item.due = cal.date(bySettingHour: 9, minute: 0, second: 0, of: due)
                        changed()
                    }
                    .buttonStyle(.link)
                }
            }
        } else {
            Button("Add a Due Date") { item.due = cal.startOfDay(for: Date()); changed() }.buttonStyle(.link)
        }
    }
}

private struct FieldPill: View {
    let text: String
    let icon: String
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 11)).foregroundStyle(Ink.muted)
            Text(text).font(.body(13).monospacedDigit()).foregroundStyle(Ink.fg)
        }
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 7).fill(Ink.surface2))
        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Ink.line))
        .contentShape(Rectangle())
        .fixedSize()
    }
}

/// Typed text that didn't read as a date or time: the Mac's beep, and the text stays (outlined red) to fix.
@MainActor private func reject(_ invalid: Binding<Bool>) {
    NSSound.beep()
    invalid.wrappedValue = true
}

private extension View {
    func invalidMark(_ on: Bool) -> some View {
        overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Ink.red, lineWidth: 1.5).opacity(on ? 1 : 0).allowsHitTesting(false))
            .accessibilityValue(on ? Text("Not understood") : Text(""))
    }
}

/// `day`'s date with `time`'s hour and minute.
private func on(_ day: Date, timeOf time: Date, _ cal: Calendar = .current) -> Date {
    let c = cal.dateComponents([.hour, .minute], from: time)
    return cal.date(bySettingHour: c.hour ?? 0, minute: c.minute ?? 0, second: 0, of: day) ?? day
}

private struct DayPopover: View {
    @Binding var date: Date
    let close: () -> Void
    @State private var typed = ""
    @State private var invalid = false
    @FocusState private var typing: Bool

    var body: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let nextMonday = cal.nextDate(after: today, matching: DateComponents(weekday: 2), matchingPolicy: .nextTime)!
        VStack(alignment: .leading, spacing: 10) {
            TextField("Date", text: $typed, prompt: Text("Type a date, like fri or dec 12"))
                .textFieldStyle(.roundedBorder).focused($typing).invalidMark(invalid)
                .onChange(of: typed) { invalid = false }
                .onSubmit {
                    if let d = QuickAddParser.parse(typed, now: Date(), knownLanes: []).due { pick(d) } else { reject($invalid) }
                }
            HStack(spacing: 6) {
                chip("Today", today)
                chip("Tomorrow", cal.date(byAdding: .day, value: 1, to: today)!)
                chip("Next Mon", nextMonday)
                chip("+1 Week", cal.date(byAdding: .day, value: 7, to: date)!)
            }
            DatePicker("Date", selection: Binding(get: { date }, set: { pick($0) }), displayedComponents: .date)
                .datePickerStyle(.graphical).labelsHidden()
        }
        .padding(12)
        .frame(width: 280)
        .onAppear { typing = true }
    }

    private func chip(_ label: String, _ day: Date) -> some View {
        let isOn = Calendar.current.isDate(day, inSameDayAs: date)
        return Button(label) { pick(day) }
            .font(.body(12))
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Capsule().fill(isOn ? Ink.accent.opacity(0.25) : Ink.surface2))
            .contentShape(Capsule())
            .hoverHighlight(100) // a radius past half the height clamps to a capsule, matching the chip
            .buttonStyle(PillPressStyle())
            .help(TimeCopy.format(day, "EEEE, MMM d"))
    }

    private func pick(_ day: Date) {
        date = on(day, timeOf: date)
        close()
    }
}

private struct TimePopover: View {
    @Binding var date: Date
    let from: Date?
    let clear: (() -> Void)?
    let close: () -> Void
    @State private var typed = ""
    @State private var invalid = false
    @FocusState private var typing: Bool

    var body: some View {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: from ?? date)
        let first = from.map { $0.addingTimeInterval(15 * 60) } ?? dayStart
        let end = cal.date(byAdding: .day, value: 1, to: dayStart)!
        let slots = stride(from: first.timeIntervalSince1970, to: end.timeIntervalSince1970, by: 15 * 60)
            .map { Date(timeIntervalSince1970: $0) }
        // The slot nearest the current time, so the list opens on it.
        let current = slots.min { abs($0.timeIntervalSince(date)) < abs($1.timeIntervalSince(date)) }
        VStack(alignment: .leading, spacing: 8) {
            TextField("Time", text: $typed, prompt: Text("Type a time, like 4:30p"))
                .textFieldStyle(.roundedBorder).focused($typing).invalidMark(invalid)
                .onChange(of: typed) { invalid = false }
                .onSubmit {
                    guard let t = QuickAddParser.timeOfDay(typed),
                          let d = cal.date(bySettingHour: t.hour, minute: t.minute, second: 0, of: dayStart),
                          from.map({ d > $0 }) ?? true else { reject($invalid); return } // an end can't come before its start
                    pick(d)
                }
            if let clear {
                Button("No time") { clear(); close() }.buttonStyle(.link).font(.body(12))
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(slots, id: \.self) { slot in
                            Button { pick(slot) } label: {
                                HStack {
                                    Text(TimeCopy.format(slot, "h:mm a")).font(.body(13).monospacedDigit())
                                    if let from {
                                        Text(CheckRow.duration(Int(slot.timeIntervalSince(from) / 60)))
                                            .font(.body(12)).foregroundStyle(Ink.muted)
                                    }
                                    Spacer()
                                    if slot == current { Image(systemName: "checkmark").font(.system(size: 11, weight: .semibold)) }
                                }
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(RoundedRectangle(cornerRadius: 5).fill(slot == current ? Ink.accent.opacity(0.2) : .clear))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(RowPressStyle(cornerRadius: 5)).hoverHighlight(5)
                            .id(slot)
                        }
                    }
                }
                .frame(height: 220)
                .onAppear { if let current { proxy.scrollTo(current, anchor: .center) } }
            }
        }
        .padding(12)
        .frame(width: 200)
        .onAppear { typing = true }
    }

    private func pick(_ time: Date) {
        date = on(date, timeOf: time)
        close()
    }
}

/// Choose when a task's time block goes: day, start and length, pre-filled with the next free stretch today
/// (or where it's blocked now). With several tasks, they go back to back from the start picked.
struct BlockTimePicker: View {
    @Environment(AppModel.self) private var model
    let items: [Item]
    let close: () -> Void
    @State private var start = Date()
    @State private var minutes = 60
    @State private var note = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(items.count == 1 ? "Block time for “\(items[0].title)”" : "Block time for \(items.count) tasks")
                .font(.body(13, bold: true)).lineLimit(2)
            HStack(spacing: 6) {
                DayField(date: $start)
                TimeField(date: $start)
                Picker("Takes", selection: $minutes) {
                    ForEach(CheckRow.estimates, id: \.self) { Text(CheckRow.duration($0)).tag($0) }
                }
                .labelsHidden().fixedSize()
                .accessibilityLabel("Length")
                .disabled(items.count > 1) // each keeps its own estimate
            }
            Button("Next free time") { suggest(after: max(Date(), start)) }
                .buttonStyle(.link)
                .help("The first free stretch from the time shown, around your classes and events")
            if !note.isEmpty { Text(note).font(.body(12)).foregroundStyle(Ink.muted) }
            HStack {
                Spacer()
                Button("Cancel", action: close).keyboardShortcut(.cancelAction).buttonStyle(InkButtonStyle())
                Button("Block", action: block).keyboardShortcut(.defaultAction).buttonStyle(InkButtonStyle(primary: true))
            }
        }
        .font(.body(13))
        .padding(14)
        .frame(width: 340)
        .task {
            minutes = items.first.map { $0.blockMinutes > 0 ? $0.blockMinutes : 60 } ?? 60
            if let current = items.first?.blockStart { start = current } else { suggest(after: Date()) }
        }
    }

    /// The first free stretch on `after`'s day; failing that, the next whole hour, to adjust by hand.
    private func suggest(after: Date) {
        Task {
            let cal = Calendar.current
            let events = await model.classes.events(in: cal.dateInterval(of: .day, for: after)!)
            if let free = model.store.firstFreeStart(day: after, events: events, minutes: minutes, after: after) {
                start = free; note = ""
            } else {
                start = cal.nextDate(after: after, matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? after
                note = "No free stretch left that day; pick a time."
            }
        }
    }

    private func block() {
        var at = start
        for item in items {
            model.store.schedule(id: item.id, start: at, minutes: items.count == 1 ? minutes : nil)
            at = at.addingTimeInterval(TimeInterval(item.blockMinutes * 60))
        }
        model.picked = []
        model.changed()
        close()
    }
}
