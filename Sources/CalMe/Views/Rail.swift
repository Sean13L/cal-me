import SwiftUI
import CalMeCore

/// The side panel: from yesterday, the selected day's to-dos, the seven days from it, and what's graded next.
struct Rail: View {
    @Environment(AppModel.self) private var model
    @AppStorage("dayEnd") private var dayEnd = 21
    @AppStorage("autoMove") private var autoMove = false
    /// The day the "Still on your plate" card was closed; it stays closed until tomorrow.
    @AppStorage("plateClosedOn") private var plateClosedOn = ""

    var body: some View {
        let _ = model.revision
        let now = Date()
        let day = model.page == .calendar && model.selectedTab != .month ? model.selectedDay : now
        let leftovers = model.store.rolloverCandidates(today: now)
        let dayItems = model.store.dayList(day)
        let gradedDay = model.store.graded(in: Calendar.current.dateInterval(of: .day, for: day)!)
        let week = model.store.weekAhead(from: day)
        let evening = Calendar.current.component(.hour, from: now) >= dayEnd - 2
        let unfinishedToday = model.store.dayList(now).filter { !$0.isDone }

        ScrollView {
            VStack(spacing: 12) {
                if model.calendarAccess == .denied {
                    RailCard(title: "Calendar access is off", amber: true) {
                        Text("CalMe can't show or add events until it may use your calendars.").font(.body(13))
                        Button("Open Privacy Settings") {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                        }
                        .buttonStyle(InkButtonStyle(primary: true)).padding(.top, 6)
                    }
                }
                if !autoMove && !leftovers.isEmpty {
                    RailCard(title: "From yesterday, \(leftovers.count) left", amber: true) {
                        ForEach(leftovers) { CheckRow(item: $0) }
                        HStack(spacing: 8) {
                            Button("Move all to today") { move(leftovers, to: now) }.buttonStyle(InkButtonStyle(primary: true))
                            Menu("Choose a day") {
                                ForEach(1..<8, id: \.self) { offset in
                                    let d = Calendar.current.date(byAdding: .day, value: offset, to: now)!
                                    Button(TimeCopy.format(d, "EEEE, MMM d")) { move(leftovers, to: d) }
                                }
                            }
                            .fixedSize()
                        }
                        .padding(.top, 6)
                    }
                }
                if !autoMove && evening && !unfinishedToday.isEmpty && plateClosedOn != now.formatted(.iso8601.year().month().day()) {
                    RailCard(title: "Still on your plate today", amber: true,
                             close: { plateClosedOn = now.formatted(.iso8601.year().month().day()) }) {
                        ForEach(unfinishedToday) { CheckRow(item: $0) }
                        Button("Move to tomorrow") {
                            move(unfinishedToday, to: Calendar.current.date(byAdding: .day, value: 1, to: now)!)
                        }
                        .buttonStyle(InkButtonStyle(primary: true)).padding(.top, 6)
                    }
                }
                RailCard(title: Calendar.current.isDateInToday(day) ? "Today" : TimeCopy.format(day, "EEEE, MMM d"),
                         open: Calendar.current.isDateInToday(day) ? { model.page = .today } : { model.openCalendar(.day, at: day) }) {
                    ForEach(gradedDay) { CheckRow(item: $0, ink: Ink.red) }
                    ForEach(dayItems) { item in
                        CheckRow(item: item).reorderDrop(item, in: dayItems) { model.store.moveToDay([$0], day: day) }
                        let subs = item.liveChildren
                            ForEach(subs) { CheckRow(item: $0, size: 13).padding(.leading, 26).reorderDrop($0, in: subs) }
                    }
                    AddWithDetails(prompt: "Add a to-do") { model.add($0, .todo(day: day)) }
                }
                .listDrop(dayItems) { model.store.moveToDay([$0], day: day) }
                // The seven days from the day landed on: every task and subtask in them, in date order.
                RailCard(title: Calendar.current.isDateInToday(day) ? "Week ahead" : "Week from \(TimeCopy.format(day, "EEE MMM d"))",
                         open: { model.page = .upcoming }) {
                    if week.isEmpty { Text("Nothing else planned this week.").font(.body(13)).foregroundStyle(Ink.muted) }
                    ForEach(week, id: \.task.id) { TaskWithSubtasks(task: $0.task, subtasks: $0.subtasks) }
                    AddWithDetails(prompt: "Add something for this week") { model.add($0, .weekly(weekOf: day)) }
                }
                .listDrop(week.map(\.task)) { model.store.moveToWeek($0, weekOf: day) }
                RailCard(title: "Coming up", open: { model.page = .term }) { // graded work lives on the term map
                    let coming = model.store.comingUp(from: now, limit: 5)
                    if coming.isEmpty { Text("No graded work coming up. Add assessments on a course page.").font(.body(13)).foregroundStyle(Ink.muted) }
                    VStack(spacing: 6) { ForEach(coming) { RedTicket(item: $0) } }
                }
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.never)
    }

    private func move(_ items: [Item], to day: Date) {
        model.store.moveToDay(items, day: day)
        model.changed()
    }
}

/// No inputs, so a new copy from the window's body is always the same panel. Without this, its @AppStorage
/// wrappers make SwiftUI treat every copy as changed and re-run the body (and its store fetches) on each
/// sidebar, rail or details toggle. What the body reads from the model still redraws it.
extension Rail: Equatable { nonisolated static func == (_: Self, _: Self) -> Bool { true } }
