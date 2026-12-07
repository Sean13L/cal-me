import EventKit
import Foundation
import CalMeCore

/// Two-way sync between CalMe's to-dos and a "CalMe" list in Apple Reminders, so they're on the iPhone too.
/// Each side keeps the other's id (`Item.reminderId`). On each pass a reminder edited since the last pass wins;
/// otherwise CalMe's version is written to it. Fields are only written when they differ, so a pass that finds
/// nothing new saves nothing (and the change notification it would cause can't start a loop).
@MainActor final class RemindersSync {
    static let listName = "CalMe"
    private var store = EKEventStore()
    private var running = false
    private var pending: Task<Void, Never>?
    private(set) var lastError: String?

    var enabled: Bool { UserDefaults.standard.bool(forKey: "remindersSync") }
    /// Every reminder ever linked to a CalMe task. One that no task points at any more was removed in CalMe (a new task
    /// undone, a blank one discarded), so it isn't brought back as a new task. It isn't deleted either: a wiped or
    /// replaced store would otherwise empty the list on the iPhone too, and Redo can still relink it.
    /// shortcut: such a reminder stays in the CalMe list until removed there; delete it here if that bothers anyone.
    private var linked: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "remindersLinked") ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "remindersLinked") }
    }
    private var lastSync: Date {
        get { UserDefaults.standard.object(forKey: "remindersLastSync") as? Date ?? .distantPast }
        set { UserDefaults.standard.set(newValue, forKey: "remindersLastSync") }
    }

    func requestAccess() async -> Bool {
        let granted = (try? await store.requestFullAccessToReminders()) ?? false
        if granted { store = EKEventStore() } // a store made before access was granted stays empty
        return granted
    }

    /// Runs a pass `delay` seconds from now, replacing any pass already waiting (edits in a burst sync once).
    func schedule(after delay: Double, _ pass: @escaping @MainActor () async -> Void) {
        guard enabled else { return }
        pending?.cancel()
        pending = Task { try? await Task.sleep(for: .seconds(delay)); if !Task.isCancelled { await pass() } }
    }

    /// One pass. Returns true when CalMe's data changed (so the caller saves and redraws).
    func sync(_ planner: PlannerStore, now: Date = Date()) async -> Bool {
        guard enabled, !running else { return false }
        running = true
        defer { running = false }
        let allowed = EKEventStore.authorizationStatus(for: .reminder) == .fullAccess ? true : await requestAccess()
        guard allowed else {
            lastError = "CalMe isn't allowed to use Reminders. Turn it on in System Settings › Privacy & Security › Reminders."
            return false
        }
        guard let list = ensureList() else { lastError = "Couldn't find or make the “\(Self.listName)” list in Reminders."; return false }
        var byId: [String: EKReminder] = [:]
        for id in await reminderIDs(in: list) {
            if let r = store.calendarItem(withIdentifier: id) as? EKReminder { byId[id] = r }
        }
        let since = lastSync
        var changedCalMe = false
        let cal = Calendar.current

        // Its writes are the other side catching up, not an edit of the user's: kept out of ⌘Z.
        planner.withoutUndo {
            for item in planner.everyItem() where item.reminderId != nil {
                let id = item.reminderId!
                guard let r = byId.removeValue(forKey: id) else {
                    // Deleted in Reminders: send the task to the Trash (it can come back from there).
                    if item.deletedAt == nil { planner.trash([item], now: now); changedCalMe = true }
                    item.reminderId = nil
                    continue
                }
                if item.deletedAt != nil { try? store.remove(r, commit: false); item.reminderId = nil; continue }
                if (r.lastModifiedDate ?? .distantPast) > since {
                    changedCalMe = pull(r, into: item, cal: cal) || changedCalMe
                } else {
                    push(item, to: r, cal: cal)
                }
            }
            // New in CalMe: open, titled, top-level tasks that aren't waiting, and graded work still ahead
            // (a graded deadline that has passed is over, not something to do).
            let today = cal.startOfDay(for: now)
            for item in planner.allItems(now: now) where item.reminderId == nil && !item.isDone && item.kind != .section
                && item.parent == nil && !item.title.isEmpty && !(item.kind.isGraded && (item.due ?? .distantFuture) < today) {
                let r = EKReminder(eventStore: store)
                r.calendar = list
                push(item, to: r, cal: cal)
                if (try? store.save(r, commit: false)) != nil { item.reminderId = r.calendarItemIdentifier; changedCalMe = true }
            }
            // New in Reminders: open reminders become to-dos.
            let wasLinked = linked
            for r in byId.values where !r.isCompleted && !wasLinked.contains(r.calendarItemIdentifier) {
                let item = Item(title: r.title ?? "", source: "reminders")
                planner.insert(item)
                item.reminderId = r.calendarItemIdentifier
                _ = pull(r, into: item, cal: cal)
                changedCalMe = true
            }
        }
        do { try store.commit(); lastError = nil } catch { lastError = "Couldn't save to Reminders: \(error.localizedDescription)" }
        lastSync = Date()
        linked = linked.union(planner.everyItem().compactMap(\.reminderId))
        return changedCalMe
    }

    // MARK: Fields

    private func push(_ item: Item, to r: EKReminder, cal: Calendar) {
        let comps = item.due.map { cal.dateComponents(item.dueHasTime ? [.year, .month, .day, .hour, .minute] : [.year, .month, .day], from: $0) }
        if r.title != item.title { r.title = item.title }
        if (r.notes ?? "") != item.notes { r.notes = item.notes.isEmpty ? nil : item.notes }
        if r.isCompleted != item.isDone { r.isCompleted = item.isDone }
        if Self.same(r.dueDateComponents, comps, cal) == false { r.dueDateComponents = comps }
        if r.hasChanges { try? store.save(r, commit: false) }
    }

    /// Returns true if the item changed.
    private func pull(_ r: EKReminder, into item: Item, cal: Calendar) -> Bool {
        var changed = false
        let title = r.title ?? ""
        if !title.isEmpty, item.title != title { item.title = title; changed = true }
        if (r.notes ?? "") != item.notes { item.notes = r.notes ?? ""; changed = true }
        if r.isCompleted != item.isDone { item.setDone(r.isCompleted, at: r.completionDate ?? Date()); changed = true }
        let due = r.dueDateComponents.flatMap { cal.date(from: $0) }
        let hasTime = r.dueDateComponents?.hour != nil
        if due != item.due || (due != nil && hasTime != item.dueHasTime) {
            item.due = due; item.dueHasTime = hasTime
            if due != nil, item.scope == .someday { item.scope = .day }
            changed = true
        }
        return changed
    }

    private static func same(_ a: DateComponents?, _ b: DateComponents?, _ cal: Calendar) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return cal.date(from: a) == cal.date(from: b) && (a.hour != nil) == (b.hour != nil)
    }

    // MARK: EventKit

    private func ensureList() -> EKCalendar? {
        if let id = UserDefaults.standard.string(forKey: "remindersListId"), let c = store.calendar(withIdentifier: id) { return c }
        if let c = store.calendars(for: .reminder).first(where: { $0.title == Self.listName }) {
            UserDefaults.standard.set(c.calendarIdentifier, forKey: "remindersListId"); return c
        }
        guard let source = store.defaultCalendarForNewReminders()?.source else { return nil }
        let c = EKCalendar(for: .reminder, eventStore: store)
        c.title = Self.listName
        c.source = source
        guard (try? store.saveCalendar(c, commit: true)) != nil else { return nil }
        UserDefaults.standard.set(c.calendarIdentifier, forKey: "remindersListId")
        return c
    }

    /// The ids only: reminders arrive on a background queue and aren't Sendable, so they're looked up again here.
    private func reminderIDs(in list: EKCalendar) async -> [String] {
        let predicate = store.predicateForReminders(in: [list])
        return await withCheckedContinuation { cont in
            store.fetchReminders(matching: predicate) { reminders in
                cont.resume(returning: (reminders ?? []).map(\.calendarItemIdentifier))
            }
        }
    }
}
