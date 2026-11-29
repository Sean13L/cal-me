import SwiftUI

/// Menu bar commands: ⌘1–4 views, ⌘N quick add, ⇧⌘A assistant, ⌘[ / ⌘] previous and next, ⌘T today.
struct CalMeCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Quick Add") { model.quickAddFocusRequest += 1 }.keyboardShortcut("n")
        }
        CommandMenu("Go") {
            ForEach(Array(AppModel.Tab.allCases.enumerated()), id: \.offset) { i, tab in
                Button(tab.rawValue) { model.selectedTab = tab }
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")))
            }
            Divider()
            Button("Previous") { model.step(-1) }.keyboardShortcut("[")
            Button("Next") { model.step(1) }.keyboardShortcut("]")
            Button("Go to Today") { model.anchorDate = Date() }.keyboardShortcut("t")
            Divider()
            Button(model.railFolded ? "Show Rail" : "Fold Rail") { model.railFolded.toggle() }
                .keyboardShortcut("r", modifiers: [.command, .option])
            Button("Ask AI") { model.showingAI = true }.keyboardShortcut("a", modifiers: [.command, .shift])
        }
    }
}
