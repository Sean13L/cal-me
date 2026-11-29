import SwiftUI
import SwiftData
import CalMeCore

@main
struct CalMeApp: App {
    @State private var model: AppModel

    init() {
        Fonts.register()
        let container: ModelContainer
        do { container = try makeContainer(inMemory: false) } catch { fatalError("CalMe could not open its data store: \(error)") }
        _model = State(initialValue: AppModel(container: container))
    }

    var body: some Scene {
        WindowGroup("CalMe") {
            DebugClasses()
                .environment(model)
                .task { await model.reloadClasses() }
        }
        .defaultSize(width: 1440, height: 900)
    }
}

/// Temporary (Task 8 check, replaced in Task 9): this week's classes as read from Apple Calendar.
struct DebugClasses: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        List(model.events.filter { !$0.isAllDay }) { e in
            Text("\(TimeCopy.dayHead(e.start)) \(TimeCopy.time(e.start))  \(e.displayTitle)  [\(e.calendarName)]")
                .font(.body(14))
        }
        .background(WhiteboardBackground())
    }
}
