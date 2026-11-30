import SwiftUI
import CalMeCore

/// One day's 24 hours, with Apple Calendar behaviour:
/// - click an event to select it, double-click to open it, Delete to remove it;
/// - drag an event to move it (also to another day), drag its top or bottom edge to resize it;
/// - double-click empty time for a one-hour event, or drag down across empty time to make one that long.
/// Tasks dropped here become time blocks, which move and resize the same way.
struct HourGrid: View {
    @Environment(AppModel.self) private var model
    @State private var dropTargeted = false
    @State private var creating: (from: CGFloat, to: CGFloat)?
    /// Pointer height over empty time; draws the skeleton of the event a double-click there would make.
    @State private var hoverY: CGFloat?
    let day: Date
    let blocks: [BoardBlock]
    var hourHeight: CGFloat = 46
    static let hours = 24

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                background
                // One shape for all hour lines (not a view per line): cheap to re-lay out on every resize frame.
                HourLines(hours: Self.hours, hourHeight: hourHeight).fill(Ink.line).allowsHitTesting(false)
                if let hoverY, creating == nil, model.eventDraft == nil, !dropTargeted {
                    // Same range as a double-click at this height, so the skeleton is exactly what you'd get.
                    let r = DragMath.range(day: day, fromY: hoverY, toY: hoverY, hourHeight: hourHeight)
                    Text("New Event · \(TimeCopy.time(r.start))").font(.body(11, bold: true)).foregroundStyle(Ink.muted)
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .frame(width: geo.size.width - 3, height: max(18, height(r.start, r.end)), alignment: .topLeading)
                        .background(RoundedRectangle(cornerRadius: 5).fill(Ink.fg.opacity(0.04)))
                        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Ink.muted.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [5, 3])))
                        .offset(x: 1, y: y(of: r.start))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)  // a pointer hint; the grid's own action makes events for VoiceOver
                }
                ForEach(blocks) { block in
                    BlockView(block: block, hourHeight: hourHeight, columnWidth: geo.size.width, color: model.color(for: block))
                        .frame(width: geo.size.width / CGFloat(block.columns) - 3, height: max(18, height(block.start, block.end)))
                        .offset(x: geo.size.width / CGFloat(block.columns) * CGFloat(block.column) + 1, y: y(of: block.start))
                }
                if let c = creating {
                    RoundedRectangle(cornerRadius: 5).fill(Ink.now.opacity(0.85))
                        .frame(width: geo.size.width - 3, height: max(10, abs(c.to - c.from)))
                        .offset(x: 1, y: min(c.from, c.to)).allowsHitTesting(false)
                }
                if let draft = model.eventDraft, draft.isNew, !draft.allDay, Calendar.current.isDate(draft.start, inSameDayAs: day) {
                    NewEventBlock(draft: draft)
                        .frame(width: geo.size.width - 3, height: max(18, height(draft.start, draft.end)))
                        .offset(x: 1, y: y(of: draft.start))
                }
                if Calendar.current.isDateInToday(day) {
                    Rectangle().fill(Ink.now).frame(height: 2).offset(y: y(of: Date())).allowsHitTesting(false)
                        .accessibilityLabel("Now, \(TimeCopy.time(Date()))")
                }
            }
        }
        .frame(height: hourHeight * CGFloat(Self.hours))
        .overlay { if dropTargeted { Rectangle().strokeBorder(Ink.accent, style: StrokeStyle(lineWidth: 2, dash: [6, 4])) } }
        .dropDestination(for: String.self) { ids, location in
            guard let id = ids.first.flatMap(UUID.init(uuidString:)) else { return false }
            model.store.schedule(id: id, start: DragMath.range(day: day, fromY: location.y, toY: location.y, hourHeight: hourHeight).start)
            model.changed()
            return true
        } isTargeted: { dropTargeted = $0 }
    }

    /// Empty time: click deselects, double-click adds an hour, drag adds exactly the span dragged.
    private var background: some View {
        Color.clear.contentShape(Rectangle())
            // Only empty time gets hover: events sit above this layer, so the skeleton steps aside for them.
            .onContinuousHover { phase in
                switch phase {
                // Snapped to the half hour a double-click would use, so the grid redraws once per slot, not per pixel.
                case .active(let p): hoverY = (p.y / (hourHeight / 2)).rounded(.down) * (hourHeight / 2)
                case .ended: hoverY = nil
                }
            }
            .onTapGesture(count: 2) { location in newEvent(fromY: location.y, toY: location.y) }
            .onTapGesture { model.selectedEventID = nil; model.eventDraft = nil }
            .gesture(DragGesture(minimumDistance: 6)
                .onChanged { creating = ($0.startLocation.y, $0.location.y) }
                .onEnded { value in
                    creating = nil
                    newEvent(fromY: value.startLocation.y, toY: value.location.y)
                })
            .accessibilityElement()
            .accessibilityLabel("\(TimeCopy.format(day, "EEEE")) hours")
            .accessibilityAction(named: "New event at 9 AM") { newEvent(fromY: 9 * hourHeight, toY: 9 * hourHeight) }
    }

    private func newEvent(fromY: CGFloat, toY: CGFloat) {
        let r = DragMath.range(day: day, fromY: fromY, toY: toY, hourHeight: hourHeight)
        model.selectedEventID = nil
        model.eventDraft = EventDraft(start: r.start, end: r.end, calendarTitle: model.classes.defaultCalendarTitle)
    }

    private func y(of date: Date) -> CGFloat {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return CGFloat((c.hour ?? 0) * 60 + (c.minute ?? 0)) / 60 * hourHeight
    }

    private func height(_ start: Date, _ end: Date) -> CGFloat { CGFloat(end.timeIntervalSince(start) / 3600) * hourHeight - 2 }
}

/// The red "New Event" block that holds the editor while a new event is being made.
private struct NewEventBlock: View {
    @Environment(AppModel.self) private var model
    let draft: EventDraft
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(draft.title.isEmpty ? "New Event" : draft.title).font(.body(12, bold: true))
            Text("\(TimeCopy.time(draft.start)) to \(TimeCopy.time(draft.end))").font(.body(11))
        }
        .foregroundStyle(Ink.onAccent)
        .padding(.horizontal, 6).padding(.vertical, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 5).fill(Ink.now))
        .popover(isPresented: Binding(get: { model.eventDraft?.formID == draft.formID }, set: { if !$0 { model.eventDraft = nil } }),
                 arrowEdge: .trailing) {
            EventPopover(draft: draft).environment(model)
        }
    }
}

/// An event or time block on the grid. Light: solid plate. Dark: tinted card with a leading bar.
/// Dashed = a task's time block. Selected events fill solid, as in Apple Calendar.
struct BlockView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let block: BoardBlock
    let hourHeight: CGFloat
    var columnWidth: CGFloat = 0
    let color: Color
    var compact = false
    @State private var move: CGSize = .zero
    @State private var topDrag: CGFloat = 0
    @State private var bottomDrag: CGFloat = 0

    private var eventID: String? { block.id.hasPrefix("ev:") ? String(block.id.dropFirst(3)) : nil }
    private var placed: Bool { block.kind == .placed }
    private var selected: Bool { model.selectedEventID == block.id }
    private var editable: Bool {
        if compact { return false }
        if placed { return true }
        return eventID.map(model.classes.canEdit(id:)) ?? false
    }

    var body: some View {
        card
            .padding(.top, -topDrag)
            .padding(.bottom, -bottomDrag)
            .offset(move)
            .overlay(alignment: .top) { if editable { edgeHandle(.top) } }
            .overlay(alignment: .bottom) { if editable { edgeHandle(.bottom) } }
            .contentShape(Rectangle())
            .onTapGesture(count: 2, perform: open)
            .onTapGesture { model.selectedEventID = block.id }
            .gesture(editable ? moveGesture : nil)
            .zIndex(move == .zero ? 0 : 10)
            .popover(isPresented: Binding(get: { eventID != nil && model.eventDraft?.id == eventID },
                                          set: { if !$0 { model.eventDraft = nil } }), arrowEdge: .trailing) {
                if let d = model.eventDraft { EventPopover(draft: d).environment(model) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(block.title), \(TimeCopy.time(block.start)) to \(TimeCopy.time(block.end))"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: "Open") { open() }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(block.title).font(.body(12, bold: true)).lineLimit(compact ? 1 : 2)
            if block.kind == .graded && !compact {
                Text(block.subtitle.isEmpty ? "graded" : "graded, \(block.subtitle)").font(.body(10, bold: true))
            } else if !compact, block.end.timeIntervalSince(block.start) >= 2700 {
                Text("\(TimeCopy.time(preview.start)) to \(TimeCopy.time(preview.end))").font(.body(11)).opacity(0.85)
            }
        }
        .foregroundStyle(textColor)
        .padding(.horizontal, 6).padding(.vertical, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(fill)
        .overlay(alignment: .leading) { if scheme == .dark && !placed && !selected { Rectangle().fill(color).frame(width: 3) } }
        .overlay { if placed { RoundedRectangle(cornerRadius: 5).strokeBorder(color, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3])) } }
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .shadow(color: .black.opacity(move == .zero ? 0 : 0.25), radius: 6, y: 3)
    }

    private var fill: Color {
        if placed { return color.opacity(selected ? 0.3 : 0.12) }
        if selected { return color }
        return scheme == .dark ? color.opacity(0.3) : color
    }
    private var textColor: Color {
        if placed { return Ink.fg }
        return scheme == .dark && !selected ? Ink.fg : Ink.onFill
    }

    /// Live times while dragging, so the label shows where it will land.
    private var preview: (start: Date, end: Date) {
        if move != .zero {
            return DragMath.moved(start: block.start, end: block.end, dy: move.height, dayDelta: dayDelta, hourHeight: hourHeight)
        }
        if topDrag != 0 { return DragMath.resized(start: block.start, end: block.end, dy: -topDrag, edge: .top, hourHeight: hourHeight) }
        if bottomDrag != 0 { return DragMath.resized(start: block.start, end: block.end, dy: bottomDrag, edge: .bottom, hourHeight: hourHeight) }
        return (block.start, block.end)
    }

    private var dayDelta: Int { columnWidth > 0 ? Int((move.width / columnWidth).rounded()) : 0 }

    private var moveGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { move = $0.translation; model.selectedEventID = block.id }
            .onEnded { _ in
                let r = DragMath.moved(start: block.start, end: block.end, dy: move.height, dayDelta: dayDelta, hourHeight: hourHeight)
                move = .zero
                commit(r)
            }
    }

    private func edgeHandle(_ edge: DragMath.Edge) -> some View {
        Rectangle().fill(Color.clear).frame(height: 6).contentShape(Rectangle())
            .onHover { inside in inside ? NSCursor.resizeUpDown.push() : NSCursor.pop() }
            .gesture(DragGesture(minimumDistance: 1)
                .onChanged { v in if edge == .top { topDrag = -v.translation.height } else { bottomDrag = v.translation.height } }
                .onEnded { v in
                    let r = DragMath.resized(start: block.start, end: block.end, dy: v.translation.height, edge: edge, hourHeight: hourHeight)
                    topDrag = 0; bottomDrag = 0
                    commit(r)
                })
    }

    private func commit(_ r: (start: Date, end: Date)) {
        guard r.start != block.start || r.end != block.end else { return }
        if let id = eventID {
            do { try model.classes.retime(id: id, start: r.start, end: r.end) } catch { model.lastError = error.localizedDescription }
            Task { await model.reloadClasses() }
        } else if let id = block.itemID {
            model.store.schedule(id: id, start: r.start, minutes: Int(r.end.timeIntervalSince(r.start) / 60))
            model.changed()
        }
    }

    private func open() {
        model.selectedEventID = block.id
        if let id = block.itemID { model.inspecting = model.store.item(id: id); return }
        if let id = eventID { model.eventDraft = model.classes.draft(id: id) }
    }
}

/// Hour labels for the left gutter: "8 AM", "Noon".
struct HourGutter: View {
    var hourHeight: CGFloat = 46
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<HourGrid.hours, id: \.self) { h in
                Text(label(h)).font(.body(11)).foregroundStyle(Ink.muted)
                    .frame(width: 52, height: hourHeight, alignment: .topTrailing)
                    .offset(y: h == 0 ? 0 : -7)
                    .id(h)
            }
        }
    }
    private func label(_ h: Int) -> String {
        switch h { case 0: "12 AM"; case 12: "Noon"; case 13...: "\(h - 12) PM"; default: "\(h) AM" }
    }
}

private struct HourLines: Shape {
    let hours: Int
    let hourHeight: CGFloat
    func path(in rect: CGRect) -> Path {
        Path { p in for i in 0..<hours { p.addRect(CGRect(x: 0, y: CGFloat(i) * hourHeight, width: rect.width, height: 1)) } }
    }
}
