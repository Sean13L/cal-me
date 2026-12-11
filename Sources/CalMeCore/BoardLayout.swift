import Foundation

/// One rectangle on a day's hour grid.
public struct BoardBlock: Identifiable, Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case classSession   // a class from the calendar: solid lane fill
        case graded         // graded work with a time: solid red
        case placed         // a task Sean blocked in CalMe: dashed lane outline, draggable
        case calendarBlock  // any other timed calendar event (study blocks, clubs): dashed
    }
    public let id: String
    public let kind: Kind
    public let title: String
    public let subtitle: String
    public let laneCode: String?
    public let start: Date
    public let end: Date
    public let itemID: UUID?
    /// Which of the task's blocks this is (Item.allBlocks): 0 is the first.
    public var blockIndex = 0
    /// The event's or task's notes, shown under the title when the block is tall enough.
    public var notes = ""
    /// Side-by-side placement inside a group of overlapping blocks.
    public var column = 0
    public var columns = 1
}

public enum BoardLayout {
    /// A graded item with no length of its own and no calendar copy or class slot to take one from.
    static let gradedMinutes = 60

    public static func blocks(day: Date, events: [CalEvent], items: [Item], calendar cal: Calendar = .current) -> [BoardBlock] {
        let dayStart = cal.startOfDay(for: day)
        let dayEnd = cal.date(byAdding: .day, value: 1, to: dayStart)!
        let inDay: (Date) -> Bool = { $0 >= dayStart && $0 < dayEnd }
        // Anything with a span shows on each day it touches, so one past midnight carries on into the next morning.
        let touchesDay: (Date, Date) -> Bool = { start, end in start < dayEnd && end > dayStart }

        let graded = items.filter { $0.kind.isGraded && $0.dueHasTime && ($0.due.map(inDay) ?? false) }
        var blocks: [BoardBlock] = []
        var copyEnds: [UUID: Date] = [:] // a graded item's calendar copy: how long it really runs

        for e in events where !e.isAllDay && touchesDay(e.start, e.end) {
            let code = e.courseCode
            let isClass = e.classKind != .other
            // A calendar copy of a graded item ("MATH 137: Quiz 9") is drawn from the item instead.
            if !isClass, let code, let g = graded.first(where: { $0.lane?.code == code && abs($0.due!.timeIntervalSince(e.start)) < 1800 }) {
                copyEnds[g.id] = g.due!.addingTimeInterval(e.end.timeIntervalSince(e.start))
                continue
            }
            blocks.append(BoardBlock(id: "ev:\(e.id)", kind: isClass ? .classSession : .calendarBlock,
                                     title: e.displayTitle, subtitle: "", laneCode: code,
                                     start: e.start, end: e.end, itemID: nil, notes: e.notes))
        }

        for item in graded {
            let start = item.due!
            var end = copyEnds[item.id] ?? start.addingTimeInterval(TimeInterval(gradedMinutes * 60))
            // Graded work held in a class slot of the same course (quiz in the tutorial) takes that slot.
            if let slot = blocks.firstIndex(where: { $0.kind == .classSession && $0.laneCode == item.lane?.code
                                                     && $0.start <= start && $0.end > start }) {
                if copyEnds[item.id] == nil { end = blocks[slot].end }
                blocks.remove(at: slot)
            }
            if let m = item.durationMinutes { end = start.addingTimeInterval(TimeInterval(max(m, 15) * 60)) }
            let compact = item.lane?.code.replacingOccurrences(of: " ", with: "") ?? ""
            blocks.append(BoardBlock(id: "item:\(item.id)", kind: .graded,
                                     title: [compact, item.shortTitle].filter { !$0.isEmpty }.joined(separator: " "),
                                     subtitle: item.coverage, laneCode: item.lane?.code,
                                     start: start, end: end, itemID: item.id, notes: item.notes))
        }

        for item in items {
            // A subtask says whose it is: "CS135 A09 · Q1".
            let title = item.parent.map { "\($0.title) · \(item.title)" } ?? item.title
            for (k, b) in item.allBlocks.enumerated() where touchesDay(b.start, b.end) {
                var block = BoardBlock(id: k == 0 ? "block:\(item.id)" : "block:\(item.id)#\(k)", kind: .placed, title: title,
                                       subtitle: "", laneCode: item.lane?.code, start: b.start, end: b.end,
                                       itemID: item.id, notes: item.notes)
                block.blockIndex = k
                blocks.append(block)
            }
        }

        return assignColumns(blocks.sorted { ($0.start, $0.end) < ($1.start, $1.end) })
    }

    /// The all-day row: all-day calendar events, then graded work with no time.
    public static func allDay(day: Date, events: [CalEvent], items: [Item], calendar cal: Calendar = .current) -> [BoardBlock] {
        let interval = cal.dateInterval(of: .day, for: day)!
        let evs = events.filter { $0.isAllDay && $0.start < interval.end && $0.end > interval.start }.map {
            BoardBlock(id: "ev:\($0.id)", kind: .calendarBlock, title: $0.displayTitle, subtitle: "",
                       laneCode: $0.courseCode, start: $0.start, end: $0.end, itemID: nil, notes: $0.notes)
        }
        let graded = items.filter { $0.kind.isGraded && !$0.dueHasTime && ($0.due.map(interval.contains) ?? false) }.map {
            BoardBlock(id: "item:\($0.id)", kind: .graded,
                       title: [$0.lane?.code.replacingOccurrences(of: " ", with: ""), $0.shortTitle].compactMap { $0 }.joined(separator: " "),
                       subtitle: $0.weight, laneCode: $0.lane?.code, start: $0.due!, end: $0.due!, itemID: $0.id, notes: $0.notes)
        }
        return evs + graded
    }

    /// Greedy columns within each cluster of overlapping blocks.
    static func assignColumns(_ sorted: [BoardBlock]) -> [BoardBlock] {
        var out = sorted
        var i = 0
        while i < out.count {
            var j = i
            var clusterEnd = out[i].end
            var columnEnds: [Date] = []
            repeat {
                if let free = columnEnds.firstIndex(where: { $0 <= out[j].start }) {
                    out[j].column = free; columnEnds[free] = out[j].end
                } else {
                    out[j].column = columnEnds.count; columnEnds.append(out[j].end)
                }
                clusterEnd = max(clusterEnd, out[j].end)
                j += 1
            } while j < out.count && out[j].start < clusterEnd
            for k in i..<j { out[k].columns = columnEnds.count }
            i = j
        }
        return out
    }
}

extension PlannerStore {
    /// Blocks an item at `start` (snapped to 15 min). Without `minutes` it keeps its length, or takes 1 h.
    /// A task moves to the day it was blocked on; graded work keeps its due date.
    /// `block` > 0 moves that one of the task's extra blocks instead, and leaves the task's day alone.
    public func schedule(id: UUID, start: Date, minutes: Int? = nil, block: Int = 0) {
        guard let item = item(id: id) else { return }
        if block > 0 {
            guard item.extraBlocks.indices.contains(block - 1) else { return }
            item.extraBlocks[block - 1].start = Self.snap(start)
            if let minutes { item.extraBlocks[block - 1].minutes = Self.snapMinutes(minutes) }
            return
        }
        item.blockStart = Self.snap(start)
        item.blockMinutes = Self.snapMinutes(minutes ?? (item.blockMinutes > 0 ? item.blockMinutes : 60))
        if !item.kind.isGraded {
            moveToDay([item], day: start)
        }
    }

    /// One more block for the same task (Duplicate, paste): its first block if it has none yet, else an extra.
    public func addBlock(to item: Item, start: Date, minutes: Int) {
        guard item.blockStart != nil else { return schedule(id: item.id, start: start, minutes: minutes) }
        item.extraBlocks.append(TimeBlock(start: Self.snap(start), minutes: Self.snapMinutes(minutes)))
    }

    /// Moves or resizes graded work on the calendar: its due time is the start, and the length is kept as its own.
    public func retimeGraded(id: UUID, start: Date, end: Date) {
        guard let item = item(id: id) else { return }
        item.due = Self.snap(start)
        item.dueHasTime = true
        item.durationMinutes = Self.snapMinutes(Int(end.timeIntervalSince(start) / 60))
    }

    public func resize(id: UUID, minutes: Int) {
        item(id: id)?.blockMinutes = Self.snapMinutes(minutes)
    }

    /// Takes one block off the calendar (`block` as in Item.allBlocks). Removing the first moves the next one up.
    /// A dropped block's Apple Calendar copy is deleted by the next block sync (its id is no longer referenced).
    public func unschedule(id: UUID, block: Int = 0) {
        guard let item = item(id: id) else { return }
        if block > 0 {
            if item.extraBlocks.indices.contains(block - 1) { item.extraBlocks.remove(at: block - 1) }
            return
        }
        if item.extraBlocks.isEmpty {
            item.blockStart = nil
            item.blockMinutes = 0
        } else {
            let next = item.extraBlocks.removeFirst()
            item.blockStart = next.start
            item.blockMinutes = next.minutes
            item.blockEventId = next.eventId
        }
    }

    static func snap(_ date: Date, calendar cal: Calendar = .current) -> Date {
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        var snapped = c
        snapped.minute = Int((Double(c.minute ?? 0) / 15).rounded(.down)) * 15
        return cal.date(from: snapped) ?? date
    }

    static func snapMinutes(_ m: Int) -> Int { max(15, Int((Double(m) / 15).rounded()) * 15) }
}
