import Foundation

extension PlannerStore {
    private var cal: Calendar { .current }

    private func dayInterval(_ day: Date) -> DateInterval {
        let s = cal.startOfDay(for: day)
        return DateInterval(start: s, end: cal.date(byAdding: .day, value: 1, to: s)!)
    }

    /// Sunday-to-Saturday week containing `date`.
    public func weekInterval(of date: Date) -> DateInterval {
        let s = cal.startOfDay(for: date)
        let back = cal.component(.weekday, from: s) - 1 // Sunday = 1
        let start = cal.date(byAdding: .day, value: -back, to: s)!
        return DateInterval(start: start, end: cal.date(byAdding: .day, value: 7, to: start)!)
    }

    /// Day-scope tasks due that day (graded work is shown in red elsewhere; subtasks via `children`).
    /// In the user's own order (drag to reorder), not by due time.
    public func dayList(_ day: Date) -> [Item] {
        items(dueIn: dayInterval(day)).filter { $0.scope == .day && !$0.kind.isGraded && $0.kind != .section && $0.parent == nil }
            .sorted { $0.sortIndex < $1.sortIndex }
    }

    /// Drag-to-reorder: puts `moving` in the gap before `list[gap]` (`list.count` is the end). The list's own
    /// sortIndex values are handed out again in the new order, because sortIndex doubles as the creation time (monthStats).
    /// A `moving` from another list joins this one (callers re-file its date first).
    public func reorder(_ moving: Item, toGap gap: Int, in list: [Item]) {
        let list = list.contains(moving) ? list : list + [moving]
        guard let from = list.firstIndex(of: moving), (0...list.count).contains(gap) else { return }
        var order = list
        order.remove(at: from)
        order.insert(moving, at: gap > from ? gap - 1 : gap)
        for (item, slot) in zip(order, list.map(\.sortIndex).sorted()) { item.sortIndex = slot }
    }

    public func weekList(weekOf date: Date) -> [Item] {
        items(dueIn: weekInterval(of: date)).filter { $0.scope == .week && $0.kind != .section && $0.parent == nil }
            .sorted { $0.sortIndex < $1.sortIndex } // the user's own order, as dayList
    }

    /// The week ahead (Today and the side panel): the seven days from `day`. Every task and subtask due in them or
    /// time-blocked in them (a block past midnight counts on the next day too, as on the calendar), and "This week"
    /// items filed under a week those days reach into; graded work (Coming up) and topics are left out.
    /// Subtasks, at any depth, are listed under their top task, which shows even when only a subtask falls in these
    /// days; they keep the task's own order. A subtask of a task that is waiting or in the Trash is left out with it.
    /// Tasks are ordered by their earliest date.
    public func weekAhead(from day: Date) -> [(task: Item, subtasks: [Item])] {
        let start = cal.startOfDay(for: day)
        let window = DateInterval(start: start, end: cal.date(byAdding: .day, value: 7, to: start)!)
        func when(_ i: Item) -> Date? {
            guard !i.kind.isGraded, i.kind != .section else { return nil }
            let block = i.allBlocks.filter { $0.start < window.end && $0.end > window.start }.map { max($0.start, window.start) }.min()
            let dated: Date? = i.due.flatMap { due in
                switch i.scope {
                case .day: return due >= window.start && due < window.end ? due : nil
                case .week: return weekInterval(of: due).end > window.start && due < window.end ? max(due, window.start) : nil
                default: return nil
                }
            }
            return [block, dated].compactMap { $0 }.min()
        }
        let items = allItems()
        let visible = Set(items)
        var first: [Item: Date] = [:]
        var subs: [Item: [Item]] = [:]
        for item in items {
            guard let w = when(item) else { continue }
            var task = item
            while let parent = task.parent, visible.contains(parent) { task = parent }
            guard task.parent == nil else { continue } // an ancestor is waiting or in the Trash
            first[task] = min(first[task] ?? w, w)
            if task != item { subs[task, default: []].append(item) }
        }
        return first.sorted { ($0.value, $0.key.sortIndex) < ($1.value, $1.key.sortIndex) }.map { task, _ in
            (task, (subs[task] ?? []).sorted { $0.sortIndex < $1.sortIndex })
        }
    }

    /// Files `item` under the week of `date` (the "This week" list), with no day or time of its own.
    public func moveToWeek(_ item: Item, weekOf date: Date) {
        item.scope = .week
        item.due = cal.startOfDay(for: date)
        item.dueHasTime = false
    }

    public func monthList(monthOf date: Date) -> [Item] {
        guard let month = cal.dateInterval(of: .month, for: date) else { return [] }
        return items(dueIn: month).filter { $0.scope == .month && $0.parent == nil }
    }

    public func graded(in interval: DateInterval) -> [Item] {
        items(dueIn: interval).filter { $0.kind.isGraded }
    }

    public func comingUp(from: Date, limit: Int = 4) -> [Item] {
        Array(allItems().filter { $0.kind.isGraded && !$0.isDone && ($0.due.map { $0 >= from } ?? false) }
            .sorted { $0.due! < $1.due! }.prefix(limit))
    }

    /// Unfinished day items from the past week that never got done.
    public func rolloverCandidates(today: Date) -> [Item] {
        let todayStart = cal.startOfDay(for: today)
        let floor = cal.date(byAdding: .day, value: -7, to: todayStart)!
        return items(dueIn: DateInterval(start: floor, end: todayStart))
            .filter { $0.scope == .day && !$0.isDone && !$0.kind.isGraded && $0.kind != .section && $0.parent == nil }
    }

    /// Moves items to `day`, keeping each one's time of day when it has one. A time block moves with it.
    public func moveToDay(_ items: [Item], day: Date) {
        let target = cal.startOfDay(for: day)
        func onTarget(_ date: Date) -> Date? {
            let t = cal.dateComponents([.hour, .minute], from: date)
            return cal.date(bySettingHour: t.hour ?? 0, minute: t.minute ?? 0, second: 0, of: target)
        }
        for item in items {
            // A Someday or weekly item given a day becomes a day item, or dayList would never show it there.
            if item.scope == .someday || item.scope == .week { item.scope = .day }
            if let block = item.blockStart { item.blockStart = onTarget(block) }
            guard let due = item.due, item.dueHasTime else { item.due = target; continue }
            item.due = onTarget(due)
        }
    }

    public func progress(day: Date) -> (done: Int, total: Int) {
        let list = dayList(day)
        return (list.filter(\.isDone).count, list.count)
    }
}

public enum FreeTime {
    /// Free gaps of at least `minutes` inside [dayStart, dayEnd) hours, around the busy intervals.
    public static func slots(day: Date, busy: [DateInterval], dayStart: Int = 8, dayEnd: Int = 21,
                             minutes: Int, calendar: Calendar = .current) -> [DateInterval] {
        let base = calendar.startOfDay(for: day)
        var cursor = calendar.date(byAdding: .hour, value: dayStart, to: base)!
        let end = calendar.date(byAdding: .hour, value: dayEnd, to: base)!
        var out: [DateInterval] = []
        for b in busy.sorted(by: { $0.start < $1.start }) where b.end > cursor && b.start < end {
            if b.start > cursor, b.start.timeIntervalSince(cursor) >= Double(minutes * 60) {
                out.append(DateInterval(start: cursor, end: b.start))
            }
            cursor = max(cursor, b.end)
        }
        if end.timeIntervalSince(cursor) >= Double(minutes * 60) { out.append(DateInterval(start: cursor, end: end)) }
        return out
    }
}

extension PlannerStore {
    /// Start of the first free stretch of `minutes` on `day`, at or after `after` (rounded up to 15 min),
    /// treating timed calendar events and blocked items as busy.
    public func firstFreeStart(day: Date, events: [CalEvent], minutes: Int, after: Date,
                               dayStart: Int = 8, dayEnd: Int = 21) -> Date? {
        let cal = Calendar.current
        let interval = cal.dateInterval(of: .day, for: day)!
        var busy = events.filter { !$0.isAllDay && $0.end > interval.start && $0.start < interval.end }
            .map { DateInterval(start: $0.start, end: $0.end) }
        busy += items(blockedIn: interval).flatMap(\.allBlocks).map { DateInterval(start: $0.start, end: $0.end) }
        // Everything before `after` counts as busy, rounded up to the next quarter hour.
        let quarter = (after.timeIntervalSince(interval.start) / 900).rounded(.up) * 900
        let earliest = interval.start.addingTimeInterval(quarter)
        if earliest > interval.start { busy.append(DateInterval(start: interval.start, end: earliest)) }
        // Blocks snap to quarter hours, so a gap opening at 11:20 is usable from 11:30.
        for slot in FreeTime.slots(day: day, busy: busy, dayStart: dayStart, dayEnd: dayEnd, minutes: minutes) {
            let offset = (slot.start.timeIntervalSince(interval.start) / 900).rounded(.up) * 900
            let start = interval.start.addingTimeInterval(offset)
            if start.addingTimeInterval(TimeInterval(minutes * 60)) <= slot.end { return start }
        }
        return nil
    }
}
