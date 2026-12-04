import SwiftUI
import CalMeCore

/// Toolbar row (in the window-button row): + New, search, Ask AI, Settings.
struct TopBar: View {
    @Environment(AppModel.self) private var model
    @AppStorage("glass") private var glass = false
    @Environment(\.colorScheme) private var scheme
    /// Light mode with glass: floating panes over the desktop. Dark mode keeps the first look (glass cards, glass bar).
    private var lightGlass: Bool { glass && scheme != .dark }

    var body: some View {
        HStack(spacing: 10) {
            Button { model.sidebarHidden.toggle() } label: { Image(systemName: "sidebar.left").frame(width: 28, height: 28).contentShape(Rectangle()) }
                .buttonStyle(.plain).foregroundStyle(Ink.muted).hoverHighlight()
                .help(model.sidebarHidden ? "Show the sidebar (⌃⌘S)" : "Hide the sidebar (⌃⌘S)")
                .accessibilityLabel(model.sidebarHidden ? "Show the sidebar" : "Hide the sidebar")
            Button { model.newTodo() } label: { Label("New to-do", systemImage: "plus") }
                .buttonStyle(InkButtonStyle(primary: true)).fixedSize()
                .help("Opens a new to-do line on Today (⌘N)")
            Button { model.showingPalette = true } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Search or create").foregroundStyle(Ink.muted)
                    Spacer()
                    Text("⌘K").font(.body(11)).foregroundStyle(Ink.muted)
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .frame(width: 300)
                .background { if !lightGlass { RoundedRectangle(cornerRadius: 8).fill(Ink.surface2) } }
                .glassEffect(lightGlass ? .regular.interactive() : .identity, in: Capsule())
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            if model.page == .calendar {
                Button { model.railFolded.toggle() } label: { Image(systemName: "sidebar.right").frame(width: 28, height: 28).contentShape(Rectangle()) }
                    .buttonStyle(.plain).foregroundStyle(Ink.muted).hoverHighlight()
                    .accessibilityLabel(model.railFolded ? "Show the side panel" : "Hide the side panel")
            }
        }
        .padding(.leading, 84) // clears the window buttons: the bar sits in the title bar row
        .padding(.trailing, 16).padding(.top, 6).padding(.bottom, 8)
        // With light glass the bar has no slab of its own: its controls float on the window, as in macOS 26's toolbars.
        .background { if !lightGlass { Color.clear.surface() } }
        .overlay(alignment: .bottom) { if !lightGlass { Rectangle().fill(Ink.line).frame(height: 1) } }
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
            if model.page == .calendar { navigation }
            if model.page == .today { dayNavigation }
            if model.page == .term {
                let terms = model.store.terms().filter { !$0.archived }.sorted { $0.start < $1.start }
                if terms.count > 1 {
                    Picker("Term", selection: Binding(get: { model.term }, set: { model.pickedTerm = $0 })) {
                        ForEach(terms) { Text($0.name).tag(Optional($0)) }
                    }
                    .labelsHidden().fixedSize()
                }
            }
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

    /// Today's ‹ Today ›: a day at a time.
    private var dayNavigation: some View {
        let cal = Calendar.current
        return HStack(spacing: 6) {
            Button { model.todayDay = cal.date(byAdding: .day, value: -1, to: model.todayDay)! } label: { Image(systemName: "chevron.left").frame(width: 14) }
                .buttonStyle(InkButtonStyle()).accessibilityLabel("Previous day")
            Button("Today") { model.todayDay = Date() }.buttonStyle(InkButtonStyle())
                .disabled(cal.isDateInToday(model.todayDay))
            Button { model.todayDay = cal.date(byAdding: .day, value: 1, to: model.todayDay)! } label: { Image(systemName: "chevron.right").frame(width: 14) }
                .buttonStyle(InkButtonStyle()).accessibilityLabel("Next day")
        }
    }

    @ViewBuilder private var title: some View {
        let d = model.selectedTab == .month ? model.anchorDate : model.scrolledDay ?? model.anchorDate
        switch model.page == .calendar ? model.selectedTab.rawValue : model.page.rawValue {
        case AppModel.Tab.day.rawValue:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(TimeCopy.format(d, "MMMM d, yyyy")).font(.title(28))
                Text(TimeCopy.format(d, "EEEE")).font(.body(17)).foregroundStyle(Ink.muted)
            }
        case AppModel.Page.term.rawValue:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(model.term?.name ?? "Term map").font(.title(28))
                if let t = model.term, (0...t.examWeek).contains(t.calendar.weekIndex(of: Date())) {
                    Text("week \(t.calendar.weekIndex(of: Date()))").font(.body(17)).foregroundStyle(Ink.muted)
                }
            }
        case AppModel.Page.today.rawValue:
            let day = model.todayDay
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(Calendar.current.isDateInToday(day) ? "Today" : TimeCopy.format(day, "EEEE")).font(.title(28))
                Text(TimeCopy.format(day, Calendar.current.isDateInToday(day) ? "EEEE, MMMM d" : "MMMM d")).font(.body(17)).foregroundStyle(Ink.muted)
                let p = model.store.progress(day: day)
                if p.total > 0 { Text("\(p.done) of \(p.total) done").font(.body(14)).foregroundStyle(Ink.muted) }
            }
        case AppModel.Tab.week.rawValue, AppModel.Tab.month.rawValue:
            Text(TimeCopy.format(d, "MMMM yyyy")).font(.title(28))
        default:
            Text(model.page.rawValue).font(.title(28))
        }
    }
}
