import SwiftUI
import CalMeCore

/// Two weeks of days across the top of Today; click one to plan it. ‹ › in the header page through them.
struct TodayDayStrip: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let picked = cal.startOfDay(for: model.todayDay)
        // Pages of 14 days counted from today, so the strip only jumps when the picked day leaves it.
        let offset = cal.dateComponents([.day], from: today, to: picked).day ?? 0
        let start = cal.date(byAdding: .day, value: Int((Double(offset) / 14).rounded(.down)) * 14, to: today)!
        HStack(spacing: 4) {
            ForEach(0..<14, id: \.self) { i in
                let day = cal.date(byAdding: .day, value: i, to: start)!
                let on = day == picked, isToday = day == today
                let busy = model.itemsDue(on: day).contains { !$0.isDone && $0.kind != .section }
                Button { model.todayDay = day } label: {
                    VStack(spacing: 3) {
                        Text(TimeCopy.format(day, "d")).font(.title(20)).monospacedDigit()
                            .foregroundStyle(on ? Ink.onAccent : isToday ? Ink.accent : Ink.fg)
                        Text(TimeCopy.format(day, "EEE")).font(.body(11, bold: true))
                            .foregroundStyle(on ? Ink.onAccent.opacity(0.85) : Ink.muted)
                        Circle().fill(on ? Ink.onAccent : Ink.accent).frame(width: 4, height: 4).opacity(busy ? 1 : 0)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 12).fill(on ? Ink.accent : .clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(RowPressStyle(cornerRadius: 12))
                .hoverHighlight(12)
                .accessibilityLabel(TimeCopy.format(day, "EEEE, MMMM d") + (isToday ? ", today" : ""))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .animation(.easeOut(duration: 0.15), value: picked)
    }
}

/// "Good morning, you have 2 events, 1 habit, 3 graded and 4 to-dos": the day at a glance.
struct DaySummary: View {
    @Environment(AppModel.self) private var model
    let day: Date
    let events: Int, habits: Int, graded: Int, todos: Int

    var body: some View {
        let _ = model.hour // the greeting turns to afternoon and evening
        // Habits and to-dos sit right below on this page, so only events and graded link out.
        let chips: [(icon: String, text: String, ink: Color, open: (() -> Void)?)] = [
            ("calendar", count(events, "event"), Ink.accent, { model.openCalendar(.day, at: day) }),
            ("flame.fill", count(habits, "habit"), HabitTile.flame, nil),
            ("exclamationmark.triangle.fill", "\(graded) graded", Ink.red, { model.page = .term }),
            ("checkmark.square.fill", count(todos, "to-do"), Ink.muted, nil),
        ].enumerated().filter { [events, habits, graded, todos][$0.offset] > 0 }.map(\.element)
        HStack(spacing: 8) {
            Text(greeting).font(.body(15, bold: true))
            if chips.isEmpty { Text("nothing planned yet.").font(.body(15)).foregroundStyle(Ink.muted) }
            ForEach(Array(chips.enumerated()), id: \.offset) { i, chip in
                if i == chips.count - 1 && i > 0 { Text("and").font(.body(15)).foregroundStyle(Ink.muted) }
                let pill = Label(chip.text, systemImage: chip.icon)
                    .font(.body(13, bold: true)).foregroundStyle(chip.ink)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(chip.ink.opacity(0.15)))
                if let open = chip.open {
                    Button(action: open) { pill.contentShape(Capsule()) }
                        .buttonStyle(RowPressStyle(cornerRadius: 13)).hoverHighlight(13)
                        .help(chip.icon == "calendar" ? "Open in Calendar" : "Open Term map")
                } else {
                    pill
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .surface(14)
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Ink.line))
        // .contain, not .combine: combining would swallow the pill buttons for VoiceOver.
        .accessibilityElement(children: .contain)
    }

    private var greeting: String {
        let cal = Calendar.current
        if cal.isDateInToday(day) {
            let h = cal.component(.hour, from: Date())
            return (h < 5 || h >= 17 ? "Good evening" : h < 12 ? "Good morning" : "Good afternoon") + ", you have" // past midnight is still evening
        }
        let name = cal.isDateInTomorrow(day) ? "Tomorrow" : "On " + TimeCopy.format(day, "EEEE")
        return day < Date() ? name + " you had" : name + " you have"
    }

    private func count(_ n: Int, _ word: String) -> String { "\(n) \(word)\(n == 1 ? "" : "s")" }
}

/// After 5 pm on today: tick what got done, send the rest to tomorrow or Someday, glance at tomorrow.
/// "Done for today" puts it away until tomorrow evening.
struct EveningReview: View {
    @Environment(AppModel.self) private var model
    @AppStorage("reviewedDay") private var reviewed = ""
    let day: Date

    var body: some View {
        let cal = Calendar.current
        let key = TimeCopy.format(day, "yyyy-MM-dd")
        let list = model.store.dayList(day)
        let open = list.filter { !$0.isDone }
        let tomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: day))!
        let nextGraded = model.store.graded(in: cal.dateInterval(of: .day, for: tomorrow)!)
        let nextTodos = model.store.dayList(tomorrow).count
        if reviewed != key {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "moon.stars.fill").foregroundStyle(Ink.accent)
                    Text("Wrap up the day").font(.title(18))
                    Spacer()
                    Button("Done for Today") { withAnimation(.easeOut(duration: 0.2)) { reviewed = key } }.buttonStyle(InkButtonStyle())
                }
                Text(open.isEmpty ? "All \(list.count) done. Nice." : "\(list.count - open.count) of \(list.count) done. Tick what you finished, then move the rest.")
                    .font(.body(13)).foregroundStyle(Ink.muted)
                ForEach(open) { CheckRow(item: $0) }
                if !open.isEmpty {
                    HStack {
                        Button("Move \(open.count) to Tomorrow") { model.store.moveToDay(open, day: tomorrow); model.changed() }
                            .buttonStyle(InkButtonStyle(primary: true))
                        Button("Someday") { model.store.moveToSomeday(open); model.changed() }.buttonStyle(InkButtonStyle())
                    }
                }
                Divider()
                Text(tomorrowLine(todos: nextTodos, graded: nextGraded)).font(.body(13)).foregroundStyle(Ink.muted)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 12).fill(Ink.amberSoft))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Ink.accent.opacity(0.4)))
            .transition(.opacity)
        }
    }

    private func tomorrowLine(todos: Int, graded: [Item]) -> String {
        var parts = ["Tomorrow: \(todos) to-do\(todos == 1 ? "" : "s")"]
        if !graded.isEmpty { parts.append("due: " + graded.map(\.shortTitle).joined(separator: ", ")) }
        return parts.joined(separator: " · ")
    }
}
