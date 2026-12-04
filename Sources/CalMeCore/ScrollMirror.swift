import Foundation
import Observation

/// The horizontal scroll offset. Rows read `first` (changes once per column crossed) to choose their cells, and
/// only a tiny offset modifier reads `x`, so a scroll frame moves pixels without rebuilding any cell.
@MainActor @Observable public final class ScrollMirror {
    public init() {}
    public private(set) var x: CGFloat = 0
    public private(set) var first = 0
    /// Kept here, not captured by the scroll callbacks: a callback built before a resize (a side panel folding)
    /// carried the old width, so `first` was counted in old columns and the headings and all-day row drew a part
    /// column off until the next scroll.
    @ObservationIgnored private var colWidth: CGFloat = 0
    /// True while the fingers or their momentum drive the scroll, so arrows and Today glide past month stops.
    @ObservationIgnored public var swiping = false
    /// Day 0's date, for the month stops. Kept here so the snap behavior's own values never change.
    @ObservationIgnored public var base = Date()
    /// Day `originIndex` starts at content x `originX`, and every other day a whole number of columns from it.
    /// A resize moves the columns around that day, not the day, so the scroll offset never has to follow. (It did:
    /// SwiftUI applies a scroll a frame after the layout it corrects, so each frame of a side panel's slide drew
    /// the strip days off, and the events jumped.)
    public private(set) var originIndex = 0
    public private(set) var originX: CGFloat = 0
    public func dayX(_ k: Int, colWidth w: CGFloat) -> CGFloat { originX + CGFloat(k - originIndex) * w }
    public func place(at k: Int, x: CGFloat) { originIndex = k; originX = x; recount() }
    /// The same layout, measured from day `k`: nothing moves.
    public func reorigin(at k: Int) {
        guard k != originIndex, colWidth > 0 else { return }
        originX = dayX(k, colWidth: colWidth)
        originIndex = k
    }
    public func update(_ x: CGFloat) { self.x = x; recount() }
    public func resize(_ colWidth: CGFloat) { self.colWidth = colWidth; recount() }
    private func recount() {
        // The epsilon keeps x on a day edge (float noise just under it) on that day rather than a whole column back.
        let f = colWidth > 0 ? originIndex + Int(((x - originX) / colWidth + 0.001).rounded(.down)) : 0
        if f != first { first = f }
    }

    /// Apple Calendar's month stop: of the days strictly past `from` (a fractional day index) up to `to`, the nearest
    /// to `from` that is the 1st of a month, counting day k as `base` + k days. Nil when the scroll crosses none.
    public nonisolated static func monthStop(from: CGFloat, to: Int, base: Date, calendar cal: Calendar = .current) -> Int? {
        let step = CGFloat(to) > from ? 1 : -1
        var k = step > 0 ? Int((from + 0.001).rounded(.down)) + 1 : Int((from - 0.001).rounded(.up)) - 1
        while step > 0 ? k <= to : k >= to {
            if cal.component(.day, from: cal.date(byAdding: .day, value: k, to: base)!) == 1 { return k }
            k += step
        }
        return nil
    }
}
