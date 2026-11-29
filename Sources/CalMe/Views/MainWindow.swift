import SwiftUI
import CalMeCore

/// Toolbar, the period header, the selected view, and the side panel.
struct MainWindow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        VStack(spacing: 0) {
            TopBar()
            HStack(alignment: .top, spacing: 0) {
                Sidebar()
                VStack(spacing: 0) {
                    PeriodHeader()
                    if let err = model.lastError {
                        HStack {
                            Text(err).font(.body(12)).foregroundStyle(Ink.red)
                            Spacer()
                            Button("Dismiss") { model.lastError = nil }.buttonStyle(.borderless)
                        }
                        .padding(.horizontal, 20).padding(.bottom, 6)
                    }
                    Group {
                        switch model.page {
                        case .today: TodayPage()
                        case .upcoming: UpcomingPage()
                        case .calendar:
                            switch model.selectedTab {
                            case .week: WeekCalendarView()
                            case .day: CalendarDays(days: [model.anchorDate])
                            case .month: MonthView().padding(.horizontal, 20)
                            }
                        case .term: TermView().padding(.horizontal, 20)
                        case .tasks: TasksPage()
                        case .habits: HabitsPage()
                        case .notes: NotesPage()
                        case .courses: CoursesPage()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if !model.railFolded && (model.page == .calendar || model.page == .term) {
                    Rail().padding(.horizontal, 12).frame(width: 340)
                        .background(Ink.surface)
                        .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
        }
        .ignoresSafeArea(.container, edges: .top) // the toolbar shares the window buttons' row
        .background(WhiteboardBackground())
        .foregroundStyle(Ink.fg)
        .tint(Ink.accent)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: model.railFolded)
        .task(id: model.anchorDate) { await model.reloadClasses() }
        .onChange(of: model.anchorDate) { model.selectedDay = model.anchorDate }
        .inspector(isPresented: Binding(get: { model.inspecting != nil }, set: { if !$0 { model.inspecting = nil } })) {
            if let item = model.inspecting { ItemInspector(item: item).inspectorColumnWidth(min: 320, ideal: 360) }
        }
        .sheet(item: Binding(get: { model.adding }, set: { model.adding = $0 })) { AddItemSheet(kind: $0).environment(model) }
        .sheet(isPresented: Binding(get: { model.showingSettings }, set: { model.showingSettings = $0 })) {
            SettingsSheet().environment(model)
        }
        .sheet(isPresented: Binding(get: { model.showingAI }, set: { model.showingAI = $0 })) { AIPanel().environment(model) }
        .sheet(isPresented: Binding(get: { model.showingPalette }, set: { model.showingPalette = $0 })) { CommandPalette().environment(model) }
        .sheet(item: Binding(get: { model.openCourse }, set: { model.openCourse = $0 })) { lane in CoursePage(lane: lane).environment(model) }
        // Every change on the main context (clicks, adds, AI applies) is undoable with ⌘Z.
        .onAppear { model.store.context.undoManager = undoManager }
        .onDeleteCommand { model.deleteSelection() }
    }
}

/// Settings inside the app, with a close button.
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        SettingsView()
            .overlay(alignment: .topTrailing) {
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 18)) }
                    .buttonStyle(.borderless).foregroundStyle(Ink.muted).keyboardShortcut(.cancelAction)
                    .accessibilityLabel("Close settings").padding(12)
            }
            .frame(width: 760, height: 500) // fixed size on the sheet itself, so nothing is clipped
    }
}
