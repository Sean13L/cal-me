import SwiftUI
import CalMeCore

/// Top bar, the selected view, and the fold-away desk rail (the "board with a rail" layout).
struct MainWindow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        VStack(spacing: 0) {
            TopBar()
            HStack(alignment: .top, spacing: 16) {
                Group {
                    switch model.selectedTab {
                    case .week: WeekBoardView()
                    case .today: TodayView()
                    case .month: MonthView()
                    case .term: TermView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if !model.railFolded {
                    Rail().frame(width: 352).transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }
        .ignoresSafeArea(.container, edges: .top) // the top bar shares the window buttons' row
        .background(WhiteboardBackground())
        .foregroundStyle(Ink.fg)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: model.railFolded)
        .task(id: model.anchorDate) { await model.reloadClasses() }
        .inspector(isPresented: Binding(get: { model.inspecting != nil }, set: { if !$0 { model.inspecting = nil } })) {
            if let item = model.inspecting { ItemInspector(item: item).inspectorColumnWidth(min: 320, ideal: 360) }
        }
        .sheet(isPresented: Binding(get: { model.showingAI }, set: { model.showingAI = $0 })) {
            AIPanel().environment(model)
        }
        .sheet(item: Binding(get: { model.openCourse }, set: { model.openCourse = $0 })) { lane in
            CoursePage(lane: lane).environment(model)
        }
        // Every change on the main context (clicks, quick add, AI applies) is undoable with ⌘Z.
        .onAppear { model.store.context.undoManager = undoManager }
    }
}

struct WeekBoardView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let week = model.store.weekInterval(of: model.anchorDate)
        VStack(spacing: 4) {
        if model.isLoadingClasses && model.events.isEmpty {
            Text("Loading your calendar…").font(.body(13)).foregroundStyle(Ink.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        HStack(alignment: .top, spacing: 8) {
            ForEach(0..<7, id: \.self) { i in
                DayColumn(day: Calendar.current.date(byAdding: .day, value: i, to: week.start)!)
            }
        }
        .padding(.bottom, 16)
        }
    }
}

/// Stand-in for views built in Task 10.
struct PlaceholderView: View {
    let title: String
    var body: some View {
        Text(title).font(.hand(30)).foregroundStyle(Ink.muted).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
