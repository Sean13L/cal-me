import SwiftUI
import CalMeCore

/// The next 30 days: each day's label on the left, its events, graded work and to-dos as cards on the right.
/// Empty days are skipped (today always shows).
struct UpcomingPage: View {
    @Environment(AppModel.self) private var model
    @State private var events: [CalEvent] = []

    var body: some View {
        let _ = model.revision
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        let range = DateInterval(start: start, end: cal.date(byAdding: .day, value: 30, to: start)!)
        let days = model.store.upcoming(from: start, days: 30)
        let byDay = Dictionary(grouping: events) { cal.startOfDay(for: $0.start) }
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                Text("Next 30 days").font(.body(14)).foregroundStyle(Ink.muted).padding(.bottom, 12)
                ForEach(days, id: \.day) { entry in
                    let dayEvents = (byDay[entry.day] ?? []).sorted { ($0.isAllDay ? 0 : 1, $0.start) < ($1.isAllDay ? 0 : 1, $1.start) }
                    let today = cal.isDateInToday(entry.day)
                    if today || !entry.items.isEmpty || !dayEvents.isEmpty {
                        HStack(alignment: .top, spacing: 24) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(today ? "Today" : cal.isDateInTomorrow(entry.day) ? "Tomorrow" : TimeCopy.format(entry.day, "EEEE"))
                                    .font(.title(22)).foregroundStyle(today ? Ink.red : Ink.fg)
                                Text(TimeCopy.format(entry.day, "MMM d")).font(.body(13)).foregroundStyle(Ink.muted)
                            }
                            .frame(width: 140, alignment: .leading)
                            VStack(alignment: .leading, spacing: 8) {
                                if entry.items.isEmpty && dayEvents.isEmpty {
                                    Text("Nothing planned.").font(.body(14)).foregroundStyle(Ink.muted).padding(.vertical, 10)
                                }
                                ForEach(dayEvents) { e in eventCard(e) }
                                ForEach(entry.items) { item in
                                    card { CheckRow(item: item) }
                                }
                            }
                        }
                        .padding(.vertical, 16)
                        .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
                    }
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 20)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .task(id: model.revision) { events = await model.classes.events(in: range) }
    }

    private func eventCard(_ e: CalEvent) -> some View {
        Button { model.openCalendar(.day, at: e.start) } label: {
            card {
                HStack(alignment: .top, spacing: 10) {
                    Circle().fill(Ink.lane(e.courseCode.flatMap { model.store.lane(code: $0)?.colorHex } ?? model.classes.colorHex(calendarTitle: e.calendarName)))
                        .frame(width: 8, height: 8).padding(.top, 6)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.displayTitle).font(.body(14, bold: true)).foregroundStyle(Ink.fg)
                        Text(e.isAllDay ? "All day" : "\(TimeCopy.time(e.start)) – \(TimeCopy.time(e.end))").font(.body(12)).foregroundStyle(Ink.muted)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 2)
            }
        }
        .buttonStyle(RowPressStyle(cornerRadius: 10)).hoverHighlight(10)
        .accessibilityHint("Opens the calendar on that day")
    }

    private func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        content()
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Ink.surface))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Ink.line))
    }
}

/// Deleted tasks, newest first. Restore brings one back where it was; anything older than 30 days goes for good.
struct TrashPage: View {
    @Environment(AppModel.self) private var model
    @State private var confirmEmpty = false

    var body: some View {
        let _ = model.revision
        let items = model.store.trashed()
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Deleted tasks stay here for 30 days.").font(.body(13)).foregroundStyle(Ink.muted)
                Spacer()
                if !items.isEmpty {
                    Button("Empty Trash") { confirmEmpty = true }.buttonStyle(InkButtonStyle())
                        .confirmationDialog("Delete \(items.count) task\(items.count == 1 ? "" : "s") for good?", isPresented: $confirmEmpty) {
                            Button("Empty Trash", role: .destructive) {
                                items.forEach(model.store.context.delete); model.changed()
                            }
                        } message: { Text("This can't be undone.") }
                }
            }
            if items.isEmpty {
                Text("The Trash is empty.").font(.body(14)).foregroundStyle(Ink.muted).padding(.top, 20)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(items) { item in
                        HStack(spacing: 12) {
                            if let hex = item.lane?.colorHex {
                                RoundedRectangle(cornerRadius: 2).fill(Color(hex: hex)).frame(width: 4, height: 16).accessibilityHidden(true)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.title.isEmpty ? "Untitled" : item.title).font(.body(14)).foregroundStyle(item.kind.isGraded ? Ink.red : Ink.fg)
                                Text("Deleted \(TimeCopy.format(item.deletedAt!, "EEE MMM d"))" + (item.children.isEmpty ? "" : " · with \(item.children.count) subtask\(item.children.count == 1 ? "" : "s")"))
                                    .font(.body(12)).foregroundStyle(Ink.muted)
                            }
                            Spacer()
                            Button("Restore") { model.store.restore(item); model.changed() }.buttonStyle(InkButtonStyle())
                            Button("Delete Now") { model.store.context.delete(item); model.changed() }.buttonStyle(.link)
                        }
                        .padding(.vertical, 6).padding(.horizontal, 4)
                        .hoverHighlight()
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: 820, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A month at a glance next to the month before: to-dos and graded work done, time blocked, habits kept, tasks added.
struct ReviewPage: View {
    @Environment(AppModel.self) private var model
    @State private var month = Date()

    var body: some View {
        let _ = model.revision
        let cal = Calendar.current
        let now = Date()
        let this = model.store.monthStats(month, now: now)
        let previousMonth = cal.date(byAdding: .month, value: -1, to: month)!
        let last = model.store.monthStats(previousMonth, now: now)
        let inFuture = cal.dateInterval(of: .month, for: month)!.start > now
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(TimeCopy.format(month, "MMMM yyyy")).font(.title(22))
                    Spacer()
                    Button { month = previousMonth } label: { Image(systemName: "chevron.left").frame(width: 14) }
                        .buttonStyle(InkButtonStyle()).accessibilityLabel("Previous month")
                    Button("This Month") { month = now }.buttonStyle(InkButtonStyle()).disabled(cal.isDate(month, equalTo: now, toGranularity: .month))
                    Button { month = cal.date(byAdding: .month, value: 1, to: month)! } label: { Image(systemName: "chevron.right").frame(width: 14) }
                        .buttonStyle(InkButtonStyle()).accessibilityLabel("Next month")
                        .disabled(cal.isDate(month, equalTo: now, toGranularity: .month))
                }
                if inFuture {
                    Text("This month hasn't started yet.").foregroundStyle(Ink.muted)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12)], spacing: 12) {
                        tile("Done", "\(this.completed)", this.completed - last.completed, icon: "checkmark.circle.fill", ink: Ink.accent)
                        tile("Graded work done", "\(this.gradedDone)", this.gradedDone - last.gradedDone, icon: "exclamationmark.triangle.fill", ink: Ink.red)
                        tile("Time blocked", hours(this.blockedMinutes), (this.blockedMinutes - last.blockedMinutes) / 60, unit: "h", icon: "clock.fill", ink: Ink.accent)
                        tile("Habits kept", "\(Int((this.habitRate * 100).rounded()))%", Int(((this.habitRate - last.habitRate) * 100).rounded()), unit: " pts",
                             icon: "flame.fill", ink: HabitTile.flame, detail: "\(this.habitChecks) of \(this.habitSlots) check-ins")
                        tile("Added", "\(this.created)", this.created - last.created, icon: "plus.circle.fill", ink: Ink.muted)
                    }
                    Text("Compared with \(TimeCopy.format(previousMonth, "MMMM")). A month in progress counts up to today.")
                        .font(.body(12)).foregroundStyle(Ink.muted)
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 20)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func hours(_ minutes: Int) -> String {
        minutes < 60 ? "\(minutes)m" : String(format: minutes % 60 == 0 ? "%.0fh" : "%.1fh", Double(minutes) / 60)
    }

    private func tile(_ label: String, _ value: String, _ change: Int, unit: String = "", icon: String, ink: Color, detail: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(label, systemImage: icon).font(.body(13, bold: true)).foregroundStyle(ink)
            Text(value).font(.title(34)).monospacedDigit().foregroundStyle(Ink.fg)
            HStack(spacing: 4) {
                if change != 0 {
                    Image(systemName: change > 0 ? "arrow.up" : "arrow.down").font(.system(size: 10, weight: .bold))
                    Text("\(abs(change))\(unit) vs last month")
                } else {
                    Text("Same as last month")
                }
            }
            .font(.body(12)).foregroundStyle(Ink.muted)
            if let detail { Text(detail).font(.body(12)).foregroundStyle(Ink.muted) }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Ink.surface))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Ink.line))
        .accessibilityElement(children: .combine)
    }
}
