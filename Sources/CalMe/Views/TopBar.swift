import SwiftUI
import CalMeCore

/// Toolbar row (in the window-button row): + New, search, Ask AI, Settings.
struct TopBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 10) {
            Menu {
                Button("Event…") {
                    let start = Calendar.current.nextDate(after: Date(), matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? Date()
                    model.page = .calendar
                    model.eventDraft = EventDraft(start: start, end: start.addingTimeInterval(3600), calendarTitle: model.classes.defaultCalendarTitle)
                }
                Button("To-do…") { model.adding = .todo(day: model.selectedDay) }
                Button("Weekly to-do…") { model.adding = .weekly(weekOf: model.selectedDay) }
                Button("Assessment…") { model.adding = .assessment(laneCode: nil) }
                Button("Note") { model.selectedNote = model.store.addNote(title: "New note"); model.page = .notes; model.changed() }
                Button("Habit…") { model.page = .habits }
            } label: { Label("New", systemImage: "plus") }
            .menuStyle(.button).buttonStyle(InkButtonStyle(primary: true)).fixedSize()
            .accessibilityLabel("Add something new")
            Button { model.showingPalette = true } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Search or create").foregroundStyle(Ink.muted)
                    Spacer()
                    Text("⌘K").font(.body(11)).foregroundStyle(Ink.muted)
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .frame(width: 300)
                .background(RoundedRectangle(cornerRadius: 8).fill(Ink.surface2))
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            Button { model.showingAI = true } label: { Label("Ask AI", systemImage: "sparkles") }.buttonStyle(InkButtonStyle())
            Button { model.showingSettings = true } label: { Label("Settings", systemImage: "gearshape") }.buttonStyle(InkButtonStyle())
            if model.page == .calendar || model.page == .term {
                Button { model.railFolded.toggle() } label: { Image(systemName: "sidebar.right") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(model.railFolded ? "Show the side panel" : "Hide the side panel")
            }
        }
        .padding(.leading, 84) // clears the window buttons: the bar sits in the title bar row
        .padding(.trailing, 16).padding(.top, 6).padding(.bottom, 8)
        .background(Ink.surface)
        .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
    }
}

/// "November 2026" on the left; ‹ Today › on the right, always in the same place.
struct PeriodHeader: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        HStack(alignment: .center) {
            title
            Spacer()
            if model.page == .calendar {
                Picker("View", selection: $model.selectedTab) {
                    ForEach(AppModel.Tab.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            if model.page == .calendar || model.page == .term { navigation }
        }
        .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 10)
    }

    private var navigation: some View {
            HStack(spacing: 6) {
                Button { model.step(-1) } label: { Image(systemName: "chevron.left").frame(width: 14) }
                    .buttonStyle(InkButtonStyle()).accessibilityLabel("Previous")
                Button("Today") { model.anchorDate = Date(); model.selectedDay = Date() }.buttonStyle(InkButtonStyle())
                Button { model.step(1) } label: { Image(systemName: "chevron.right").frame(width: 14) }
                    .buttonStyle(InkButtonStyle()).accessibilityLabel("Next")
            }
    }

    @ViewBuilder private var title: some View {
        let d = model.anchorDate
        switch model.page == .calendar ? model.selectedTab.rawValue : model.page.rawValue {
        case AppModel.Tab.day.rawValue:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(TimeCopy.format(d, "MMMM d, yyyy")).font(.title(28))
                Text(TimeCopy.format(d, "EEEE")).font(.body(17)).foregroundStyle(Ink.muted)
            }
        case AppModel.Page.term.rawValue:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(model.term?.name ?? "Term").font(.title(28))
                if let t = model.term { Text("week \(t.calendar.weekIndex(of: d))").font(.body(17)).foregroundStyle(Ink.muted) }
            }
        case AppModel.Page.today.rawValue:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(TimeCopy.format(Date(), "EEEE")).font(.title(28))
                Text(TimeCopy.format(Date(), "MMMM d")).font(.body(17)).foregroundStyle(Ink.muted)
                let p = model.store.progress(day: Date())
                if p.total > 0 { Text("\(p.done) of \(p.total) done").font(.body(14)).foregroundStyle(Ink.muted) }
            }
        case AppModel.Tab.week.rawValue, AppModel.Tab.month.rawValue:
            Text(TimeCopy.format(d, "MMMM yyyy")).font(.title(28))
        default:
            Text(model.page.rawValue).font(.title(28))
        }
    }
}
