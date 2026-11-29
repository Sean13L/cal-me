import SwiftUI
import CalMeCore

/// Toolbar row (in the window-button row): + New, the view picker, Ask AI, Settings.
struct TopBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        ZStack {
            Picker("View", selection: $model.selectedTab) {
                ForEach(AppModel.Tab.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden().fixedSize()
            HStack(spacing: 10) {
                Menu {
                    Button("Event…") {
                        let start = Calendar.current.nextDate(after: Date(), matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? Date()
                        model.eventDraft = EventDraft(start: start, end: start.addingTimeInterval(3600), calendarTitle: model.classes.defaultCalendarTitle)
                    }
                    Button("To-do…") { model.adding = .todo(day: model.selectedDay) }
                    Button("Weekly to-do…") { model.adding = .weekly(weekOf: model.selectedDay) }
                    Button("Assessment…") { model.adding = .assessment(laneCode: nil) }
                } label: { Label("New", systemImage: "plus") }
                .menuStyle(.button).buttonStyle(InkButtonStyle(primary: true)).fixedSize()
                .accessibilityLabel("Add something new")
                Spacer()
                Button { model.showingAI = true } label: { Label("Ask AI", systemImage: "sparkles") }.buttonStyle(InkButtonStyle())
                Button { model.showingSettings = true } label: { Label("Settings", systemImage: "gearshape") }.buttonStyle(InkButtonStyle())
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
        HStack(alignment: .firstTextBaseline) {
            title
            Spacer()
            HStack(spacing: 6) {
                Button { model.step(-1) } label: { Image(systemName: "chevron.left").frame(width: 14) }
                    .buttonStyle(InkButtonStyle()).accessibilityLabel("Previous")
                Button("Today") { model.anchorDate = Date(); model.selectedDay = Date() }.buttonStyle(InkButtonStyle())
                Button { model.step(1) } label: { Image(systemName: "chevron.right").frame(width: 14) }
                    .buttonStyle(InkButtonStyle()).accessibilityLabel("Next")
            }
        }
        .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 10)
    }

    @ViewBuilder private var title: some View {
        let d = model.anchorDate
        switch model.selectedTab {
        case .today:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(TimeCopy.format(d, "MMMM d, yyyy")).font(.title(28))
                Text(TimeCopy.format(d, "EEEE")).font(.body(17)).foregroundStyle(Ink.muted)
            }
        case .term:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(model.term?.name ?? "Term").font(.title(28))
                if let t = model.term { Text("week \(t.calendar.weekIndex(of: d))").font(.body(17)).foregroundStyle(Ink.muted) }
            }
        default:
            Text(TimeCopy.format(d, "MMMM yyyy")).font(.title(28))
        }
    }
}
