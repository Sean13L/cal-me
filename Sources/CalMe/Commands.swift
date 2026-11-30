import SwiftUI

/// Menu bar commands: ⌘1–4 views, ⌘N quick add, ⇧⌘A assistant, ⌘[ / ⌘] previous and next, ⌘T today.
struct CalMeCommands: Commands {
    let model: AppModel

    var body: some Commands {
        // Where Mac apps keep it: under About in the app menu.
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") { Task { await model.checkForUpdate(userInitiated: true) } }
        }
        CommandGroup(replacing: .newItem) {
            Button("New To-do") { model.newTodo() }.keyboardShortcut("n")
            Button("New Event…") {
                let start = Calendar.current.nextDate(after: Date(), matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? Date()
                model.page = .calendar
                model.eventDraft = EventDraft(start: start, end: start.addingTimeInterval(3600), calendarTitle: model.classes.defaultCalendarTitle)
            }.keyboardShortcut("n", modifiers: [.command, .shift])
        }
        // Delete and ⌘⌫ remove the selected item. In a text field they edit text as usual.
        CommandGroup(after: .pasteboard) {
            Button("Delete Selected") { deleteOrEdit(#selector(NSText.deleteBackward(_:))) }.keyboardShortcut(.delete, modifiers: [])
            Button("Delete Selected Now") { deleteOrEdit(#selector(NSResponder.deleteToBeginningOfLine(_:))) }.keyboardShortcut(.delete)
        }
        CommandGroup(before: .sidebar) {
            Button(model.sidebarHidden ? "Show Sidebar" : "Hide Sidebar") { instantly { model.sidebarHidden.toggle() } }
                .keyboardShortcut("s", modifiers: [.command, .control])
        }
        CommandMenu("Go") {
            ForEach(Array(AppModel.Page.destinations.prefix(9).enumerated()), id: \.offset) { i, page in
                Button(page.rawValue) { model.page = page }
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")))
            }
            Divider()
            Button("Search or Create…") { model.showingPalette = true }.keyboardShortcut("k")
            Divider()
            Button("Previous") { model.instantNav = true; model.step(-1) }.keyboardShortcut("[")
            Button("Next") { model.instantNav = true; model.step(1) }.keyboardShortcut("]")
            Button("Go to Today") { model.instantNav = true; model.anchorDate = Date() }.keyboardShortcut("t")
            Divider()
            Button(model.railFolded ? "Show Rail" : "Fold Rail") { instantly { model.railFolded.toggle() } }
                .keyboardShortcut("r", modifiers: [.command, .option])
            Button("Ask AI") { model.page = .assistant }.keyboardShortcut("a", modifiers: [.command, .shift])
            Button("Settings") { model.page = .settings }.keyboardShortcut(",")
        }
    }

    private func deleteOrEdit(_ textAction: Selector) {
        if NSApp.keyWindow?.firstResponder is NSText { NSApp.sendAction(textAction, to: nil, from: nil) }
        else { model.deleteSelection() }
    }

    /// Keyboard shortcuts happen too often to animate (Emil Kowalski: never animate keyboard-initiated actions).
    private func instantly(_ change: () -> Void) {
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t, change)
    }
}
