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
                if !model.sidebarHidden {
                    Sidebar().transition(reduceMotion ? .opacity : .move(edge: .leading).combined(with: .opacity))
                }
                VStack(spacing: 0) {
                    if ![.folder, .assistant].contains(model.page) { PeriodHeader() }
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
                        case .calendar:
                            switch model.selectedTab {
                            case .week: WeekCalendarView()
                            case .day: CalendarDays(days: [model.anchorDate])
                            case .month: MonthView().padding(.horizontal, 20)
                            }
                        case .term: TermView().padding(.horizontal, 20)
                        case .tasks: TasksPage()
                        case .notes: NotesPage()
                        case .folder:
                            if let lane = model.openCourse { CoursePage(lane: lane).id(lane.id) } else { TodayPage() }
                        case .courses: CoursesPage()
                        case .assistant: AIPanel().frame(maxWidth: 820).frame(maxWidth: .infinity, alignment: .leading)
                        case .settings: SettingsView()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if !model.railFolded && model.page == .calendar {
                    Rail().padding(.horizontal, 12).frame(width: 340)
                        .background(Ink.surface)
                        .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
                        .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                }
            }
        }
        .ignoresSafeArea(.container, edges: .top) // the toolbar shares the window buttons' row
        .background(WhiteboardBackground())
        .foregroundStyle(Ink.fg)
        .tint(Ink.accent)
        // Springs, so a second ⌃⌘S mid-slide reverses from where the sidebar is, not from the end.
        .animation(Motion.or(Motion.standard, reduce: reduceMotion), value: model.railFolded)
        .animation(Motion.or(Motion.standard, reduce: reduceMotion), value: model.sidebarHidden)
        .task(id: model.anchorDate) { await model.reloadClasses() }
        .onChange(of: model.anchorDate) { model.selectedDay = model.anchorDate }
        .inspector(isPresented: Binding(get: { model.inspecting != nil }, set: { if !$0 { model.inspecting = nil } })) {
            if let item = model.inspecting { ItemInspector(item: item).inspectorColumnWidth(min: 320, ideal: 360) }
        }
        .sheet(isPresented: Binding(get: { model.showingPalette }, set: { model.showingPalette = $0 })) { CommandPalette().environment(model) }
        // Every change on the main context (clicks, adds, AI applies) is undoable with ⌘Z.
        .onAppear { model.store.context.undoManager = undoManager }
        .onDeleteCommand { model.deleteSelection() }
    }
}
