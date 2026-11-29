import Foundation

/// Calendar-grid arithmetic for moving, resizing and drag-creating events (Apple Calendar behaviour).
public enum DragMath {
    public enum Edge: Sendable { case top, bottom }
    static let quarter: TimeInterval = 900

    /// Moves an event by a vertical drag (snapped to 15 min) and a whole number of days; length is kept.
    public static func moved(start: Date, end: Date, dy: Double, dayDelta: Int, hourHeight: Double,
                             calendar cal: Calendar = .current) -> (start: Date, end: Date) {
        let shift = (dy / hourHeight * 3600 / quarter).rounded() * quarter
        let newStart = cal.date(byAdding: .day, value: dayDelta, to: start)!.addingTimeInterval(shift)
        return (newStart, newStart.addingTimeInterval(end.timeIntervalSince(start)))
    }

    /// Drags one edge (snapped to 15 min); the event never gets shorter than 15 minutes.
    public static func resized(start: Date, end: Date, dy: Double, edge: Edge, hourHeight: Double) -> (start: Date, end: Date) {
        let shift = (dy / hourHeight * 3600 / quarter).rounded() * quarter
        switch edge {
        case .bottom: return (start, max(end.addingTimeInterval(shift), start.addingTimeInterval(quarter)))
        case .top: return (min(start.addingTimeInterval(shift), end.addingTimeInterval(-quarter)), end)
        }
    }

    /// The span a drag on empty time covers (start floors, end ceils to 15 min). A click (no movement)
    /// gives one hour starting at the half hour at or above the click.
    public static func range(day: Date, fromY: Double, toY: Double, hourHeight: Double,
                             calendar cal: Calendar = .current) -> (start: Date, end: Date) {
        let base = cal.startOfDay(for: day)
        let a = min(fromY, toY) / hourHeight * 3600, b = max(fromY, toY) / hourHeight * 3600
        if b - a < quarter / 2 {
            let s = base.addingTimeInterval((a / 1800).rounded(.down) * 1800)
            return (s, s.addingTimeInterval(3600))
        }
        return (base.addingTimeInterval((a / quarter).rounded(.down) * quarter),
                base.addingTimeInterval((b / quarter).rounded(.up) * quarter))
    }
}
