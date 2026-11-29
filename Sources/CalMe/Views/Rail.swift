import SwiftUI
import CalMeCore

/// The fold-away desk rail: from yesterday, still on your plate, today, coming up.
struct Rail: View {
    @Environment(AppModel.self) private var model
    @AppStorage("dayEnd") private var dayEnd = 21
    @AppStorage("autoMove") private var autoMove = false

    var body: some View {
        let _ = model.revision
        let now = Date()
        let leftovers = model.store.rolloverCandidates(today: now)
        // On the Today tab the checklist follows the day being shown.
        let listDay = model.selectedTab == .today ? model.anchorDate : now
        let today = model.store.dayList(now)
        let shown = model.store.dayList(listDay)
        let gradedShown = model.selectedTab == .today ? model.store.graded(in: Calendar.current.dateInterval(of: .day, for: listDay)!) : []
        let evening = Calendar.current.component(.hour, from: now) >= dayEnd - 2
        let unfinished = today.filter { !$0.isDone }

        ScrollView {
            VStack(spacing: 12) {
                if model.calendarAccess == .denied {
                    RailCard(title: "Calendar access is off", amber: true) {
                        Text("CalMe can't show your classes until it may read your calendars. It only reads them.")
                            .font(.body(14))
                        Button("Open Privacy Settings") {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                        }
                        .buttonStyle(InkButtonStyle(primary: true)).padding(.top, 8)
                    }
                }
                if !autoMove && !leftovers.isEmpty {
                    RailCard(title: "From yesterday, \(leftovers.count) left", amber: true) {
                        ForEach(leftovers) { CheckRow(item: $0, ink: Ink.fg) }
                        HStack(spacing: 8) {
                            Button("Move all to today") { move(leftovers, to: now) }.buttonStyle(InkButtonStyle(primary: true))
                            Menu("Choose a day") {
                                ForEach(1..<8, id: \.self) { offset in
                                    let day = Calendar.current.date(byAdding: .day, value: offset, to: now)!
                                    Button(TimeCopy.format(day, "EEEE, MMM d")) { move(leftovers, to: day) }
                                }
                            }
                            .menuStyle(.button).buttonStyle(InkButtonStyle()).fixedSize()
                        }
                        .padding(.top, 8)
                    }
                }
                if !autoMove && evening && !unfinished.isEmpty {
                    RailCard(title: "Still on your plate today", amber: true) {
                        ForEach(unfinished) { CheckRow(item: $0, ink: Ink.fg) }
                        Button("Move to tomorrow") {
                            move(unfinished, to: Calendar.current.date(byAdding: .day, value: 1, to: now)!)
                        }
                        .buttonStyle(InkButtonStyle(primary: true)).padding(.top, 8)
                    }
                }
                RailCard(title: Calendar.current.isDateInToday(listDay) ? "Today" : TimeCopy.format(listDay, "EEEE, MMM d")) {
                    if shown.isEmpty && gradedShown.isEmpty {
                        Text("Nothing due yet. Drag a task onto this day's hours or column.").font(.hand(16)).foregroundStyle(Ink.muted)
                    }
                    ForEach(gradedShown) { CheckRow(item: $0, ink: Ink.red) }
                    ForEach(shown) { item in
                        CheckRow(item: item)
                        ForEach(item.children) { CheckRow(item: $0, size: 15).padding(.leading, 26) }
                    }
                }
                RailCard(title: "Coming up") {
                    VStack(spacing: 8) {
                        ForEach(model.store.comingUp(from: now)) { RedTicket(item: $0) }
                    }
                }
            }
            .padding(.vertical, 16)
        }
        .scrollIndicators(.never)
    }

    private func move(_ items: [Item], to day: Date) {
        model.store.moveToDay(items, day: day)
        model.changed()
    }
}
