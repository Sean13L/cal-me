import SwiftUI
import CalMeCore

/// Apple Calendar-style week: day headings, an all-day row, and a scrolling 24-hour grid.
struct WeekCalendarView: View {
    var body: some View {
        CalendarDays(visible: 7) }
}

/// The calendar as Apple Calendar does it on a Mac: one continuous strip of days that scrolls sideways with the
/// system's own trackpad momentum and rubber-banding, and settles on a day edge, so any 7 (or 1) days can be in
/// view. Day columns load lazily; the headings and all-day row mirror the scroll without redrawing the grid.
/// The hour gutter stays put and the vertical position carries across days.
struct CalendarDays: View {
    @Environment(AppModel.self) private var model
    let visible: Int
    private let hourHeight: CGFloat = 46
    private let gutter: CGFloat = 56
    /// Days either side of where the calendar opened; a lazy stack keeps the cost to what's on screen.
    private static let span = 371

    @State private var base = Date()
    /// The strip's days, built once (not on every scroll update).
    @State private var days: [Date] = []
    @State private var width: CGFloat = 0
    /// Columns split the day strip's own visible width (not the view's width minus a guessed gutter: scroll bars and
    /// sliding side panels make those disagree, and a column wider than the strip shows a day and a bit).
    private var colWidth: CGFloat { width > 0 ? max(1, width / CGFloat(visible)) : 0 }
    /// Set by point: day i starts at exactly i × column width (see DayStrip).
    @State private var position = ScrollPosition()
    @State private var mirror = ScrollMirror()
    /// The day this view last scrolled to itself, so an anchor change it caused doesn't scroll it again.
    @State private var settledOn: Date?
    /// Whether launch has placed the strip's origin (see ScrollMirror); after that nothing scrolls on a resize.
    @State private var placed = false
    @State private var frameInWindow: CGRect = .zero
    @State private var monitor: Any?
    /// Sideways tracking speed: days move this many points per point the fingers travel (system default is 1).
    static let swipeSpeed = 1.6

    // Fill the space offered, then clip: nothing inside can widen the window's contents.
    var body: some View {
        GeometryReader { g in
            content
                .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                .clipped()
                .onAppear { frameInWindow = g.frame(in: .global) }
                .onChange(of: g.size) { frameInWindow = g.frame(in: .global) }
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            if visible > 1 {
                HStack(spacing: 0) {
                    Color.clear.frame(width: gutter, height: 1)
                    MirroredDays(base: base, count: days.count, colWidth: colWidth, visible: visible, mirror: mirror) { day in
                        Button { model.selectedDay = day } label: { DayHeading(day: day, selected: Calendar.current.isDate(day, inSameDayAs: model.selectedDay)) }
                            .buttonStyle(RowPressStyle(cornerRadius: 6)).hoverHighlight(6).frame(maxWidth: .infinity)
                            .accessibilityHint("Shows this day's to-dos in the side panel")
                    }
                }
                .padding(.bottom, 4)
            }
            LeadingDayReporter(base: base, mirror: mirror)
            HStack(alignment: .top, spacing: 0) {
                Text("all-day").font(.body(11)).foregroundStyle(Ink.muted).frame(width: gutter - 4, alignment: .trailing).padding(.trailing, 4).padding(.top, 6)
                MirroredDays(base: base, count: days.count, colWidth: colWidth, visible: visible, mirror: mirror) { AllDayCell(day: $0) }
            }
            .surface()
            .overlay(alignment: .top) { Rectangle().fill(Ink.line).frame(height: 1) }
            .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
            ScrollViewReader { proxy in
                ScrollView(.vertical) {
                    HStack(alignment: .top, spacing: 0) {
                        HourGutter(hourHeight: hourHeight).padding(.trailing, 4)
                        ScrollView(.horizontal) {
                            DayStrip(days: days, colWidth: colWidth, visible: visible, hourHeight: hourHeight, mirror: mirror)
                        }
                        .scrollIndicators(.never)
                        .scrollTargetBehavior(DaySnap(visible: visible, mirror: mirror)) // momentum ends on a day edge
                        .scrollPosition($position)
                        .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.x }) { _, x in mirror.update(x) }
                        // Columns split the strip's visible width; the mirror recounts its first day in the new columns.
                        .onScrollGeometryChange(for: CGFloat.self, of: { $0.containerSize.width }) { _, w in
                            width = w; mirror.resize(max(1, w / CGFloat(visible)))
                        }
                        // The strip's length changes only when its columns resize (launch, window, side panels): by then
                        // the new layout exists, so the anchor day's offset is exact.
                        .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentSize.width }) { _, _ in align() }
                        .onScrollPhaseChange { _, phase in
                            mirror.swiping = phase == .tracking || phase == .interacting || phase == .decelerating
                            if phase == .idle { settle() }
                        }
                    }
                    .padding(.top, 8)
                }
                .task {
                    try? await Task.sleep(for: .milliseconds(60))
                    let start = UserDefaults.standard.object(forKey: "dayStart") as? Int ?? 8
                    let hour = Calendar.current.component(.hour, from: Date()) - 1
                    proxy.scrollTo(min(max(0, model.showsToday(visible) ? hour : start - 1), HourGrid.hours - 10), anchor: .top)
                }
            }
        }
        .onAppear(perform: startBoosting)
        .onDisappear { if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil }
        .onAppear {
            let target = target(for: model.anchorDate)
            base = Calendar.current.date(byAdding: .day, value: -Self.span, to: target)!
            mirror.base = base
            days = (0..<(2 * Self.span)).map { Calendar.current.date(byAdding: .day, value: $0, to: base)! }
            // No scroll here: align() places the strip once its columns have a width. A scroll asked for now was
            // applied after align's, in the old columns, and snapped to day 0 (a year back).
        }
        // Arrows, Today, the term map or a heading link moved the anchor: scroll there (springy, interruptible).
        .onChange(of: model.anchorDate) {
            // Against the anchor itself, not its target: settling on today would otherwise read as "go to Sunday".
            if let settledOn, Calendar.current.isDate(settledOn, inSameDayAs: model.anchorDate) { return }
            let target = target(for: model.anchorDate)
            mirror.reorigin(at: index(of: target)) // a resize mid-scroll keeps the destination still
            if model.instantNav { model.instantNav = false; position.scrollTo(x: x(of: target)); return }
            withAnimation(Motion.standard) { position.scrollTo(x: x(of: target)) }
        }
    }

    /// Speeds up sideways trackpad scrolling over the day columns (tracking and momentum alike) by handing the
    /// scroll view a copy of each event with its horizontal distance scaled. Vertical scrolling is untouched.
    private func startBoosting() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            // Local monitors run on the main thread, so handing the event to main-actor code is safe.
            nonisolated(unsafe) let e = event
            nonisolated(unsafe) var out = event
            MainActor.assumeIsolated { out = boosted(e) }
            return out
        }
    }

    private func boosted(_ e: NSEvent) -> NSEvent {
        guard e.hasPreciseScrollingDeltas, e.scrollingDeltaX != 0, let content = e.window?.contentView else { return e }
        let p = CGPoint(x: e.locationInWindow.x, y: content.bounds.height - e.locationInWindow.y)
        var days = frameInWindow
        days.origin.x += gutter; days.size.width -= gutter // the hour labels don't scroll
        guard days.contains(p), let c = e.cgEvent?.copy() else { return e }
        c.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: c.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2) * Self.swipeSpeed)
        c.setIntegerValueField(.scrollWheelEventPointDeltaAxis2,
                               value: Int64((Double(c.getIntegerValueField(.scrollWheelEventPointDeltaAxis2)) * Self.swipeSpeed).rounded()))
        return NSEvent(cgEvent: c) ?? e
    }

    /// Where a day starts in the strip.
    private func x(of day: Date) -> CGFloat { mirror.dayX(index(of: day), colWidth: colWidth) }

    /// A day's place in the strip, counted from `base` (days outside the strip's two years clamp to its ends).
    private func index(of day: Date) -> Int {
        let cal = Calendar.current
        let i = cal.dateComponents([.day], from: cal.startOfDay(for: base), to: cal.startOfDay(for: day)).day ?? 0
        return i < 0 ? 0 : i >= days.count ? max(0, days.count - visible) : i
    }

    /// Places the strip once its columns have a width: the anchor day at the leading edge, with slack before day 0
    /// (widening columns around the origin moves day 0 left; the slack keeps it ≥ 0).
    /// After this, resizes don't scroll at all: the origin day keeps its x and the columns move around it.
    private func align() {
        guard colWidth > 0, !placed, !days.isEmpty else { return }
        placed = true
        let i = index(of: target(for: model.anchorDate))
        // Slack for columns up to 4000 pt wide (a Day view on the largest display), not just today's width:
        // launch places the strip while the window is still settling on its size.
        mirror.place(at: i, x: CGFloat(i) * max(colWidth, 4000))
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { position.scrollTo(x: mirror.originX) }
    }

    /// Week view lines Today up with the start of its week; anything else (arrows, a picked day) stays put.
    private func target(for date: Date) -> Date {
        let day = Calendar.current.startOfDay(for: date)
        if visible == 7 && Calendar.current.isDateInToday(day) { return model.store.weekInterval(of: day).start }
        return day
    }

    /// When the scroll comes to rest, the first day in view becomes the anchor (title, side panel, event loading).
    private func settle() {
        guard days.indices.contains(mirror.first) else { return }
        let first = days[mirror.first]
        settledOn = first
        if !Calendar.current.isDate(first, inSameDayAs: model.anchorDate) { model.anchorDate = first }
        mirror.reorigin(at: mirror.first) // the next resize (a panel, the details column, the window) keeps this day still
        // shortcut: many widen-after-scroll cycles can use up the slack before day 0; re-place then, which jumps once
        // for a frame. Only after a year's worth of drift.
        if mirror.dayX(0, colWidth: colWidth) < 0 { placed = false; align() }
    }
}

/// The days near the screen, between two spacers standing in for all the others, so day i starts at exactly
/// i × width and offsets stay exact while columns resize. (A lazy row estimates its length from what it has drawn
/// and lands mid-day after a resize; a spacer per day made each resize frame lay out ~740 views.)
private struct DayStrip: View {
    let days: [Date]
    let colWidth: CGFloat
    let visible: Int
    let hourHeight: CGFloat
    let mirror: ScrollMirror
    var body: some View {
        // The days in view plus two either side; re-evaluated once per column crossed.
        let near = (mirror.first - 2)...(mirror.first + visible + 1)
        let lo = min(max(0, near.lowerBound), days.count), hi = min(max(lo, near.upperBound + 1), days.count)
        HStack(spacing: 0) {
            Color.clear.frame(width: max(0, mirror.dayX(lo, colWidth: colWidth)))
            ForEach(days[lo..<hi], id: \.self) { DayGrid(day: $0, hourHeight: hourHeight).frame(width: colWidth) }
            Color.clear.frame(width: CGFloat(days.count - hi) * colWidth)
        }
    }
}

/// Snaps where the trackpad's momentum would end to a day edge. (Flicks already travel further because the
/// momentum events are sped up with the rest of the swipe; `carry` can push them further still.)
struct DaySnap: ScrollTargetBehavior {
    let visible: Int
    let mirror: ScrollMirror
    private let carry: CGFloat = 1.0

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        // Width from the live context, not a stored copy: SwiftUI also runs this when the strip resizes, and a stale
        // width snapped the newly aligned day back off by a fraction of a column.
        let colWidth = context.containerSize.width / CGFloat(visible)
        guard colWidth > 0 else { return }
        let start = MainActor.assumeIsolated { mirror.x } // where the fingers lifted
        let x = start + (target.rect.minX - start) * carry
        let maxX = max(0, context.contentSize.width - context.containerSize.width)
        let (i0, x0) = MainActor.assumeIsolated { (mirror.originIndex, mirror.originX) }
        let day0 = x0 - CGFloat(i0) * colWidth // day 0's edge: day edges are day0 + k × width
        var snapped = min(max(max(0, day0), day0 + ((x - day0) / colWidth).rounded() * colWidth), maxX)
        // As in Apple Calendar, a flick that would carry past the 1st of a month stops on it (a drag can still cross).
        if MainActor.assumeIsolated({ mirror.swiping }),
           let k = ScrollMirror.monthStop(from: (start - day0) / colWidth, to: Int(((snapped - day0) / colWidth).rounded()),
                                               base: MainActor.assumeIsolated { mirror.base }) {
            snapped = day0 + CGFloat(k) * colWidth
        }
        target.rect.origin.x = snapped
    }
}

/// Tells the title which day leads the strip while it scrolls, so "December 2026" changes as the 1st passes, not
/// when the scroll stops. Its own view, so only it (not the whole calendar) re-runs once per column crossed.
private struct LeadingDayReporter: View {
    @Environment(AppModel.self) private var model
    let base: Date
    let mirror: ScrollMirror
    var body: some View {
        Color.clear.frame(width: 0, height: 0)
            .onChange(of: mirror.first) { model.scrolledDay = Calendar.current.date(byAdding: .day, value: mirror.first, to: base) }
            .onDisappear { model.scrolledDay = nil }
    }
}

/// A row (headings, all-day) that follows the grid's scroll: only the few days in view are built.
private struct MirroredDays<Cell: View>: View {
    let base: Date
    /// The strip's day count: outside 0..<count is the strip's blank slack, so blank here too.
    let count: Int
    let colWidth: CGFloat
    let visible: Int
    let mirror: ScrollMirror
    @ViewBuilder let cell: (Date) -> Cell

    var body: some View {
        let first = mirror.first
        HStack(spacing: 0) {
            ForEach(first..<(first + visible + 1), id: \.self) { i in
                // Outside the strip, the cell is drawn hidden: same height as a real one (a Color.clear here took
                // all the height offered, and the heading and all-day rows each grew to a third of the window).
                cell(Calendar.current.date(byAdding: .day, value: i, to: base)!).frame(width: colWidth)
                    .opacity((0..<count).contains(i) ? 1 : 0)
                    .allowsHitTesting((0..<count).contains(i))
                    .accessibilityHidden(!(0..<count).contains(i))
            }
        }
        .modifier(MirrorOffset(mirror: mirror, colWidth: colWidth))
        .frame(width: max(0, colWidth * CGFloat(visible)), alignment: .leading)
        .clipped()
        .contentShape(Rectangle())
    }
}

/// The only view that reads the per-frame offset.
private struct MirrorOffset: ViewModifier {
    let mirror: ScrollMirror
    let colWidth: CGFloat
    func body(content: Content) -> some View {
        content.offset(x: -(mirror.x - mirror.dayX(mirror.first, colWidth: colWidth)))
    }
}

/// One day's grid; builds its own blocks so scrolling elsewhere doesn't recompute it.
private struct DayGrid: View {
    @Environment(AppModel.self) private var model
    let day: Date
    let hourHeight: CGFloat
    var body: some View {
        let _ = model.revision
        let items = Array(Set(model.itemsDue(on: day) + model.itemsBlocked(on: day)))
        HourGrid(day: day, blocks: BoardLayout.blocks(day: day, events: model.events, items: items),
                 items: Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a }), hourHeight: hourHeight)
            .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
    }
}

private struct DayHeading: View {
    let day: Date
    let selected: Bool
    var body: some View {
        let today = Calendar.current.isDateInToday(day)
        HStack(spacing: 4) {
            Text(TimeCopy.shortDay(day)).foregroundStyle(Ink.muted)
            Text(TimeCopy.format(day, "d")).fontWeight(.semibold)
                .foregroundStyle(today ? Ink.onAccent : Ink.fg)
                .padding(.horizontal, today ? 7 : 0).padding(.vertical, 1)
                .background(Capsule().fill(today ? Ink.todayPill : .clear))
        }
        .font(.body(14))
        .padding(.vertical, 4).padding(.horizontal, 8)
        .background(RoundedRectangle(cornerRadius: 6).fill(selected ? Ink.surface2 : .clear))
    }
}

/// One day's all-day events and untimed graded work; click empty space to add an all-day event.
private struct AllDayCell: View {
    @Environment(AppModel.self) private var model
    let day: Date
    var body: some View {
        let _ = model.revision
        let row = BoardLayout.allDay(day: day, events: model.events, items: model.itemsDue(on: day))
        VStack(alignment: .leading, spacing: 2) {
            ForEach(row) { block in
                BlockView(block: block, hourHeight: 20, color: model.color(for: block), compact: true).frame(height: 20)
            }
        }
        .padding(3)
        .frame(maxWidth: .infinity, minHeight: 28, alignment: .topLeading)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            let start = Calendar.current.startOfDay(for: day)
            model.eventDraft = EventDraft(start: start, end: start, allDay: true, calendarTitle: model.classes.defaultCalendarTitle)
        }
        .onTapGesture { model.selectedEventID = nil }
        .popover(isPresented: Binding(get: { model.eventDraft.map { $0.isNew && $0.allDay && Calendar.current.isDate($0.start, inSameDayAs: day) } ?? false },
                                      set: { if !$0 { model.eventDraft = nil } }), arrowEdge: .bottom) {
            if let d = model.eventDraft { EventPopover(draft: d).environment(model) }
        }
        .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
    }
}
