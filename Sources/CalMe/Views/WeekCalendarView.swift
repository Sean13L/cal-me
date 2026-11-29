import SwiftUI
import CalMeCore

/// Apple Calendar-style week: day headings, an all-day row, and a scrolling 24-hour grid.
struct WeekCalendarView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let start = model.store.weekInterval(of: model.anchorDate).start
        let days = (0..<7).map { Calendar.current.date(byAdding: .day, value: $0, to: start)! }
        CalendarDays(days: days)
    }
}

/// Shared by Week (7 days) and Day (1 day). A two-finger horizontal swipe pages through weeks (or days):
/// the columns track the fingers 1:1 with the next page beside them, the release velocity is projected
/// to decide whether to turn the page, and a critically damped spring finishes it. The hour gutter stays put.
struct CalendarDays: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let days: [Date]
    private let hourHeight: CGFloat = 46
    private let gutter: CGFloat = 56

    @State private var dragX: CGFloat = 0
    @State private var pageWidth: CGFloat = 1
    @State private var frameInWindow: CGRect = .zero
    @State private var swipe = SwipeTracker()
    @State private var monitor: Any?

    var body: some View {
        let n = days.count
        let pages = [-1, 0, 1].map { p in days.map { Calendar.current.date(byAdding: .day, value: p * n, to: $0)! } }
        VStack(spacing: 0) {
            // Day view: the page title already says which day it is.
            if n > 1 {
                HStack(spacing: 0) {
                    Color.clear.frame(width: gutter, height: 1)
                    pager(pages) { week in
                        ForEach(week, id: \.self) { day in
                            Button { model.selectedDay = day } label: { DayHeading(day: day, selected: Calendar.current.isDate(day, inSameDayAs: model.selectedDay)) }
                                .buttonStyle(.plain).frame(maxWidth: .infinity)
                                .accessibilityHint("Shows this day's to-dos in the side panel")
                        }
                    }
                }
                .padding(.bottom, 4)
            }
            HStack(alignment: .top, spacing: 0) {
                Text("all-day").font(.body(11)).foregroundStyle(Ink.muted).frame(width: gutter - 4, alignment: .trailing).padding(.trailing, 4).padding(.top, 6)
                pager(pages) { week in ForEach(week, id: \.self) { day in AllDayCell(day: day).frame(maxWidth: .infinity) } }
            }
            .background(Ink.surface)
            .overlay(alignment: .top) { Rectangle().fill(Ink.line).frame(height: 1) }
            .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
            ScrollViewReader { proxy in
                ScrollView {
                    HStack(alignment: .top, spacing: 0) {
                        HourGutter(hourHeight: hourHeight).padding(.trailing, 4)
                        pager(pages) { week in
                            ForEach(week, id: \.self) { day in
                                let interval = Calendar.current.dateInterval(of: .day, for: day)!
                                let items = Array(Set(model.store.items(dueIn: interval) + model.store.items(blockedIn: interval)))
                                HourGrid(day: day, blocks: BoardLayout.blocks(day: day, events: model.events, items: items), hourHeight: hourHeight)
                                    .overlay(alignment: .leading) { Rectangle().fill(Ink.line).frame(width: 1) }
                            }
                        }
                    }
                    .padding(.top, 8)
                }
                // Opens at now (an hour of context above) when today is showing, else at the start of the day.
                // Only on first appearance: paging to another week keeps the hours where you left them.
                .task {
                    try? await Task.sleep(for: .milliseconds(60))
                    let showsToday = days.contains { Calendar.current.isDateInToday($0) }
                    let start = UserDefaults.standard.object(forKey: "dayStart") as? Int ?? 8
                    let hour = showsToday ? Calendar.current.component(.hour, from: Date()) - 1 : start - 1
                    proxy.scrollTo(min(max(0, hour), HourGrid.hours - 10), anchor: .top)
                }
            }
        }
        // Fill the space first, then measure it: the columns are sized from this width, so it can't come from them.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(GeometryReader { g in
            Color.clear
                .onAppear { pageWidth = max(1, g.size.width - gutter); frameInWindow = g.frame(in: .global) }
                .onChange(of: g.size) { pageWidth = max(1, g.size.width - gutter); frameInWindow = g.frame(in: .global) }
        })
        .onAppear(perform: startMonitoring)
        .onDisappear { if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil }
    }

    /// Previous, current and next page side by side, shifted so the current one fills the columns.
    private func pager<C: View>(_ pages: [[Date]], @ViewBuilder _ row: @escaping ([Date]) -> C) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { i in
                HStack(spacing: 0) { row(pages[i]) }.frame(width: pageWidth)
                    // Clipping hides the neighbours but doesn't stop clicks: only the visible page takes them,
                    // or a click on the sidebar could land on last week's hidden grid.
                    .allowsHitTesting(i == 1)
                    .accessibilityHidden(i != 1)
            }
        }
        .offset(x: -pageWidth + dragX)
        .frame(width: pageWidth, alignment: .leading)
        .clipped()
        .contentShape(Rectangle())
    }

    // MARK: Swipe

    private func startMonitoring() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            // Local monitors run on the main thread, so handing the event to main-actor code is safe.
            nonisolated(unsafe) let e = event
            return MainActor.assumeIsolated { handle(e) } ? nil : event
        }
    }

    /// Returns true when the event belongs to a horizontal swipe (so the vertical scroll view never sees it).
    private func handle(_ e: NSEvent) -> Bool {
        guard e.hasPreciseScrollingDeltas else { return false } // a mouse wheel scrolls; trackpads swipe
        if e.phase == .began {
            guard let window = e.window, let content = window.contentView else { return false }
            let p = CGPoint(x: e.locationInWindow.x, y: content.bounds.height - e.locationInWindow.y)
            swipe = SwipeTracker(state: frameInWindow.contains(p) ? .undecided : .ignored)
        }
        switch swipe.state {
        case .ignored:
            return false
        case .momentum:
            // The fling's momentum events after a page turn belong to the swipe, not the scroll view.
            if e.momentumPhase == .ended || e.momentumPhase == .cancelled { swipe.state = .ignored }
            return !e.momentumPhase.isEmpty
        case .undecided:
            let dx = e.scrollingDeltaX, dy = e.scrollingDeltaY
            if dx == 0 && dy == 0 { return false }
            swipe.state = abs(dx) > abs(dy) ? .horizontal : .ignored // commit to a direction on the first real movement
            if swipe.state == .ignored { return false }
            fallthrough
        case .horizontal:
            if e.phase == .ended || e.phase == .cancelled { finish(); return true }
            dragX += e.scrollingDeltaX
            swipe.record(dx: e.scrollingDeltaX, at: e.timestamp)
            return true
        }
    }

    private func finish() {
        swipe.state = .momentum
        let width = pageWidth
        // Where the fling would come to rest (Apple's momentum projection, deceleration 0.998).
        let projected = dragX + swipe.velocity / 1000 * 0.998 / (1 - 0.998)
        let turn = projected < -width / 2 ? 1 : projected > width / 2 ? -1 : 0
        guard turn != 0 else {
            withAnimation(Motion.or(Motion.standard, reduce: reduceMotion)) { dragX = 0 }
            return
        }
        if reduceMotion { model.step(turn); dragX = 0; return }
        withAnimation(Motion.standard) { dragX = CGFloat(-turn) * width } completion: {
            // The page beside it is now the current one: swap the dates and drop the offset in the same frame.
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { model.step(turn); dragX = 0 }
        }
    }
}

/// The state of one two-finger swipe, and its recent speed.
private struct SwipeTracker {
    enum State { case ignored, undecided, horizontal, momentum }
    var state = State.ignored
    private var samples: [(t: TimeInterval, dx: CGFloat)] = []

    init(state: State = .ignored) { self.state = state }

    mutating func record(dx: CGFloat, at t: TimeInterval) {
        samples.append((t, dx))
        samples.removeAll { t - $0.t > 0.1 }
    }

    /// Points per second over the last 100 ms.
    var velocity: CGFloat {
        guard let first = samples.first, let last = samples.last, last.t > first.t else { return 0 }
        return samples.dropFirst().reduce(0) { $0 + $1.dx } / CGFloat(last.t - first.t)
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
        let interval = Calendar.current.dateInterval(of: .day, for: day)!
        let row = BoardLayout.allDay(day: day, events: model.events, items: model.store.items(dueIn: interval))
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

