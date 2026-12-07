import Testing
import Foundation
@testable import CalMeCore

@MainActor
struct UndoTests {
    /// ⌘Z steps through the user's moves only; a sync writing the Apple Calendar copy's id is not a step of its own.
    @Test func syncBookkeepingIsNotAnUndoStep() throws {
        let store = try emptyStore()
        let undo = UndoManager()
        undo.groupsByEvent = false // SwiftData then makes each save one undo step, as each click is in the app
        store.context.undoManager = undo
        let item = addItem(store, "Read ch 3", due: "2026-12-07")
        try store.save()
        store.schedule(id: item.id, start: d("2026-12-07 09:00")); try store.save()
        store.withoutUndo { item.blockEventId = "mirror" }
        store.schedule(id: item.id, start: d("2026-12-07 13:00")); try store.save()

        undo.undo() // the move
        try store.save() // the app saves after each undo, so the calendar copy follows
        #expect(item.blockStart == d("2026-12-07 09:00"))
        #expect(item.blockEventId == "mirror")
        #expect(undo.canRedo)
        undo.undo() // the placement, not an invisible id change
        #expect(item.blockStart == nil)
        #expect(item.title == "Read ch 3")
        undo.undo() // the add
        #expect(store.everyItem().isEmpty)
        undo.redo(); undo.redo() // ⌘⇧Z puts it back on the calendar
        #expect(item.blockStart == d("2026-12-07 09:00"))
    }
}
