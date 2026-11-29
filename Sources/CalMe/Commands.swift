import SwiftUI

/// Menu bar commands: ⌘1–4 views, ⌘N quick add, ⇧⌘A assistant, ⌘[ / ⌘] previous and next, ⌘T today.
struct CalMeCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New To-do…") { model.adding = .todo(day: model.selectedDay) }.keyboardShortcut("n")
            Button("New Event…") {
                let start = Calendar.current.nextDate(after: Date(), matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? Date()
                model.page = .calendar
                model.eventDraft = EventDraft(start: start, end: start.addingTimeInterval(3600), calendarTitle: model.classes.defaultCalendarTitle)
            }.keyboardShortcut("n", modifiers: [.command, .shift])
        }
        CommandMenu("Go") {
            ForEach(Array(AppModel.Page.allCases.enumerated()), id: \.offset) { i, page in
                Button(page.rawValue) { model.page = page }
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")))
            }
            Divider()
            Button("Search or Create…") { model.showingPalette = true }.keyboardShortcut("k")
            Divider()
            Button("Previous") { model.step(-1) }.keyboardShortcut("[")
            Button("Next") { model.step(1) }.keyboardShortcut("]")
            Button("Go to Today") { model.anchorDate = Date() }.keyboardShortcut("t")
            Divider()
            Button(model.railFolded ? "Show Rail" : "Fold Rail") { model.railFolded.toggle() }
                .keyboardShortcut("r", modifiers: [.command, .option])
            Button("Ask AI") { model.showingAI = true }.keyboardShortcut("a", modifiers: [.command, .shift])
            Button("Settings…") { model.showingSettings = true }.keyboardShortcut(",")
        }
    }
}
