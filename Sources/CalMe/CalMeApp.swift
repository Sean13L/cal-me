import SwiftUI
import SwiftData
import EventKit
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
            ThemedRoot()
                .environment(model)
                .disclosureGroupStyle(FoldStyle())
                .frame(minWidth: 1200, minHeight: 760)
                .onAppear { model.applyAutoMove(); model.clockTick() }
                .task { await model.checkForUpdate() }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in model.dayChanged() }
                // Belt and braces: a Mac asleep through midnight, or CalMe in the background, catches up here.
                .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)) { _ in model.clockTick() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    model.dayChanged()
                    Task { await model.syncReminders() }
                }
                // Edited in Reminders (or on the iPhone): pull it in shortly after.
                .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)) { _ in
                    model.reminders.schedule(after: 1) { await model.syncReminders() }
                    model.scheduleBlockSync(forgetting: true)
                    model.scheduleEventReload()
                }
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

/// Rebuilds the window when Settings › Appearance changes, so every view picks up the new colours and text size.
struct ThemedRoot: View {
    @AppStorage("themeKey") private var themeKey = 0
    var body: some View { MainWindow().id(themeKey) }
}
