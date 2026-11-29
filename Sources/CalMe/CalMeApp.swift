import SwiftUI
import SwiftData
import CalMeCore

@main
struct CalMeApp: App {
    @State private var model: AppModel

    init() {
        let container: ModelContainer
        // `-inMemoryStore YES` opens an empty, throwaway store: a first run, without touching real data.
        do { container = try makeContainer(inMemory: UserDefaults.standard.bool(forKey: "inMemoryStore")) } catch { fatalError("CalMe could not open its data store: \(error)") }
        _model = State(initialValue: AppModel(container: container))
    }

    var body: some Scene {
        WindowGroup("CalMe") {
            MainWindow()
                .environment(model)
                .frame(minWidth: 1200, minHeight: 760)
                .onAppear { model.applyAutoMove() }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in model.applyAutoMove() }
        }
        .defaultSize(width: 1440, height: 900)
        .windowStyle(.hiddenTitleBar)
        .windowBackgroundDragBehavior(.enabled) // the top bar covers the title bar, so drag by background
        .commands { CalMeCommands(model: model) }

        MenuBarExtra("CalMe", systemImage: "calendar.badge.checkmark") {
            MenuBarPanel().environment(model)
        }
        .menuBarExtraStyle(.window)
    }
}
