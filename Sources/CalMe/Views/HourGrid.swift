import SwiftUI
import CalMeCore

/// One day's 24 hours, with Apple Calendar behaviour:
/// - click an event to select it, double-click to open it, Delete to remove it;
/// - drag an event to move it (also to another day), drag its top or bottom edge to resize it;
/// - double-click empty time for a one-hour event, or drag down across empty time to make one that long.
/// Tasks dropped here become time blocks, which move and resize the same way.
struct HourGrid: View {
    @Environment(AppModel.self) private var model
    /// Pointer height while a task is dragged over; draws where it would be blocked.
    @State private var dropY: CGFloat?
    @State private var creating: (from: CGFloat, to: CGFloat)?
    /// Pointer height over empty time; draws the skeleton of the event a double-click there would make.
    @State private var hoverY: CGFloat?
    let day: Date
    let blocks: [BoardBlock]
    /// The day's tasks by id, so a task block finds its tick box state without a store fetch per redraw.
    var items: [UUID: Item] = [:]
    var hourHeight: CGFloat = 46
    static let hours = 24

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                background
                // One shape for all hour lines (not a view per line): cheap to re-lay out on every resize frame.
                HourLines(hours: Self.hours, hourHeight: hourHeight).fill(Ink.line).allowsHitTesting(false)
                // Draft reads live in DraftGate, so opening an event redraws these two overlays, not every block.
                if let hoverY, creating == nil, dropY == nil { DraftGate { draft in if draft == nil {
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
                } } }
                ForEach(blocks) { block in
                    // Only this day's piece of a block that crosses midnight: from 12 am, or up to midnight.
                    let top = max(block.start, dayStart), bottom = min(block.end, dayEnd)
                    BlockView(block: block, hourHeight: hourHeight, columnWidth: geo.size.width, color: model.color(for: block),
                              task: block.kind == .placed ? block.itemID.flatMap { items[$0] } : nil,
                              startsHere: block.start >= dayStart, endsHere: block.end <= dayEnd)
                        .frame(width: geo.size.width / CGFloat(block.columns) - 3, height: max(18, height(top, bottom)))
                        .offset(x: geo.size.width / CGFloat(block.columns) * CGFloat(block.column) + 1, y: y(of: top))
                }
                if let dropY {
                    // The same start the drop will use, and the task's own length (an hour without an estimate).
                    let start = DragMath.range(day: day, fromY: dropY, toY: dropY, hourHeight: hourHeight).start
                    let task = model.dragging
                    let end = start.addingTimeInterval(TimeInterval((task.map { $0.blockMinutes > 0 ? $0.blockMinutes : 60 } ?? 60) * 60))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(task?.title ?? "Task").font(.body(11, bold: true)).lineLimit(1)
                        Text("\(TimeCopy.time(start)) to \(TimeCopy.time(end))").font(.body(11))
                    }
                    .foregroundStyle(Ink.fg)
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .frame(width: geo.size.width - 3, height: max(18, height(start, end)), alignment: .topLeading)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Ink.accent.opacity(0.18)))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Ink.accent, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3])))
                    .offset(x: 1, y: y(of: start))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
                if let c = creating {
                    RoundedRectangle(cornerRadius: 5).fill(Ink.now.opacity(0.85))
                        .frame(width: geo.size.width - 3, height: max(10, abs(c.to - c.from)))
                        .offset(x: 1, y: min(c.from, c.to)).allowsHitTesting(false)
                }
                DraftGate { draft in
                    if let draft, draft.isNew, !draft.allDay, Calendar.current.isDate(draft.start, inSameDayAs: day) {
                        NewEventBlock(draft: draft)
                            .frame(width: geo.size.width - 3, height: max(18, height(draft.start, draft.end)))
                            .offset(x: 1, y: y(of: draft.start))
                    }
                }
                // Only this line redraws each minute, not the grid around it; it also hops columns at midnight.
                TimelineView(.everyMinute) { ctx in
                    if Calendar.current.isDate(ctx.date, inSameDayAs: day) {
                        Rectangle().fill(Ink.now).frame(height: 2).offset(y: y(of: ctx.date)).allowsHitTesting(false)
                            .accessibilityLabel("Now, \(TimeCopy.time(ctx.date))")
                    }
                }
            }
        }
        .frame(height: hourHeight * CGFloat(Self.hours))
        .onDrop(of: [.plainText], delegate: GridDrop(y: $dropY) { text, y in
            guard let id = UUID(uuidString: text) else { return }
            model.store.schedule(id: id, start: DragMath.range(day: day, fromY: y, toY: y, hourHeight: hourHeight).start)
            model.dragging = nil
            model.changed()
        })
    }

    /// Empty time: click deselects, double-click adds an hour, drag adds exactly the span dragged.
    private var background: some View {
        Color.clear.contentShape(Rectangle())
            // Only empty time gets hover: events sit above this layer, so the skeleton steps aside for them.
            .onContinuousHover { phase in
                switch phase {
                // Snapped to the half hour a double-click would use, so the grid redraws once per slot, not per pixel.
                case .active(let p):
                    hoverY = (p.y / (hourHeight / 2)).rounded(.down) * (hourHeight / 2)
                    model.pasteSpot = DragMath.range(day: day, fromY: p.y, toY: p.y, hourHeight: hourHeight).start
                case .ended: hoverY = nil
                }
            }
            .onTapGesture(count: 2) { location in newEvent(fromY: location.y, toY: location.y) }
            .onTapGesture { model.selectedEventID = nil; model.eventDraft = nil }
            // hoverY is where the pointer was when the menu opened (the menu takes no location of its own).
            // The menu is told no location; pasteSpot is the half hour under the pointer when it opened.
            .contextMenu {
                Button("New Event") {
                    let y = model.pasteSpot.map { CGFloat($0.timeIntervalSince(Calendar.current.startOfDay(for: day)) / 3600) * hourHeight } ?? 9 * hourHeight
                    newEvent(fromY: y, toY: y)
                }
                Button("Paste") { model.paste() }.disabled(model.clipboard == nil)
            }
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

    private var dayStart: Date { Calendar.current.startOfDay(for: day) }
    private var dayEnd: Date { Calendar.current.date(byAdding: .day, value: 1, to: dayStart)! }

    private func y(of date: Date) -> CGFloat {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return CGFloat((c.hour ?? 0) * 60 + (c.minute ?? 0)) / 60 * hourHeight
    }

    /// On the grid's wall clock, as y(of:) places things, so a daylight-saving night doesn't stretch or squash a block.
    /// Anything reaching the next midnight runs to the bottom (24:00).
    private func height(_ start: Date, _ end: Date) -> CGFloat {
        (end >= dayEnd ? CGFloat(Self.hours) * hourHeight : y(of: end)) - y(of: start) - 2
    }
}

/// Follows the pointer while a task is dragged over the hours (dropDestination only reports the spot on drop).
private struct GridDrop: DropDelegate {
    @Binding var y: CGFloat?
    let perform: @MainActor (String, CGFloat) -> Void

    func dropUpdated(info: DropInfo) -> DropProposal? {
        if y != info.location.y { y = info.location.y }
        return DropProposal(operation: .move)
    }

    func dropExited(info: DropInfo) { y = nil }

    func performDrop(info: DropInfo) -> Bool {
        let at = y ?? info.location.y
        y = nil
        guard let provider = info.itemProviders(for: [.plainText]).first else { return false }
        _ = provider.loadTransferable(type: String.self) { result in
            if case .success(let text) = result { Task { @MainActor in perform(text, at) } }
        }
        return true
    }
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

/// An event or time block on the grid: a tinted card with a leading bar, filled solid when selected, as in Apple Calendar.
/// Dashed = a task's time block.
struct BlockView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let block: BoardBlock
    let hourHeight: CGFloat
    var columnWidth: CGFloat = 0
    let color: Color
    /// The task behind a time block, for its tick box (placed blocks only).
    var task: Item? = nil
    var compact = false
    /// False on a piece cut at midnight: that edge isn't the block's real start or end, so it can't be dragged.
    var startsHere = true
    var endsHere = true
    @State private var move: CGSize = .zero
    @State private var topDrag: CGFloat = 0
    @State private var bottomDrag: CGFloat = 0

    private var eventID: String? { block.id.hasPrefix("ev:") ? String(block.id.dropFirst(3)) : nil }
    private var placed: Bool { block.kind == .placed }
    private var selected: Bool { model.selectedMarks.isOn(block.id) }
    private var editable: Bool {
        if compact { return false }
        if placed || block.kind == .graded { return true }
        return eventID.map(model.classes.canEdit(id:)) ?? false
    }

    var body: some View {
        card
            .padding(.top, -topDrag)
            .padding(.bottom, -bottomDrag)
            .offset(move)
            .overlay(alignment: .top) { if editable && startsHere { edgeHandle(.top) } }
            .overlay(alignment: .bottom) { if editable && endsHere { edgeHandle(.bottom) } }
            .contentShape(Rectangle())
            .onTapGesture(count: 2, perform: open)
            // Simultaneous, so the highlight lands on the first click instead of after the double-click wait.
            .simultaneousGesture(TapGesture().onEnded { select() })
            .gesture(editable ? moveGesture : nil)
            .zIndex(move == .zero ? 0 : 10)
            .popover(isPresented: Binding(get: { eventID.map(model.draftMarks.isOn) ?? false },
                                          set: { if !$0 { model.eventDraft = nil } }), arrowEdge: .trailing) {
                if let d = model.eventDraft { EventPopover(draft: d).environment(model) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(block.title), \(TimeCopy.time(block.start)) to \(TimeCopy.time(block.end))"))
            .accessibilityHint(Text(block.notes))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: "Open") { open() }
            .accessibilityActions {
                if let task { Button(task.isDone ? "Mark as not done" : "Mark as done") { toggleDone(task) } }
            }
            .contextMenu { if !compact { menu } }
    }

    /// Right-click, as in Apple Calendar. Task blocks get the task's own actions instead.
    @ViewBuilder private var menu: some View {
        if let id = block.itemID, let item = model.store.item(id: id) {
            Button("Get Info", action: open)
            Button(item.isDone ? "Mark as Not Done" : "Mark as Done") { item.setDone(!item.isDone); model.changed() }
            if item.parent == nil { Button("Add Subtasks…") { model.addSubtasks(to: item) } }
            Divider()
            Button("Cut") { select(); model.copySelection(cut: true) }
            Button("Copy") { select(); model.copySelection() }
            // Another block of the same task, at the same time as Calendar's Duplicate does; drag it where it goes.
            Button("Duplicate") {
                model.store.addBlock(to: item, start: block.start, minutes: Int(block.end.timeIntervalSince(block.start) / 60))
                model.changed()
            }
            Divider()
            Button(item.allBlocks.count > 1 ? "Remove This Block" : "Remove from Calendar") {
                model.store.unschedule(id: id, block: block.blockIndex); model.changed()
            }
            Divider()
            Button("Delete Task", role: .destructive) { model.delete(item) }
        } else if let id = eventID {
            Button("Get Info", action: open)
            if editable {
                Menu("Calendar") {
                    let current = model.classes.draft(id: id)?.calendarTitle
                    ForEach(model.classes.writableCalendarTitles(), id: \.self) { title in
                        Toggle(title, isOn: Binding(get: { title == current }, set: { _ in setCalendar(title, id: id) }))
                    }
                }
            }
            Divider()
            if editable { Button("Delete") { remove(id) } }
            if editable { Button("Cut") { select(); model.copySelection(cut: true) } }
            Button("Copy") { select(); model.copySelection() }
            Button("Duplicate") { if let d = model.eventCopy(id: id, start: block.start, end: block.end) { model.saveEvent(d) } }
        }
    }

    private func setCalendar(_ title: String, id: String) {
        guard var d = model.classes.draft(id: id) else { return }
        d.calendarTitle = title
        model.saveEvent(d)
    }

    private func remove(_ id: String) {
        do { try model.classes.delete(id: id) } catch { model.lastError = error.localizedDescription }
        if model.selectedEventID == block.id { model.selectedEventID = nil }
        Task { await model.reloadClasses() }
    }



    private func toggleDone(_ item: Item) {
        if !item.isDone { Haptics.tick() }
        item.setDone(!item.isDone)
        model.changed()
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .top, spacing: 5) {
                // A task's block ticks off right here, as its row does in the lists.
                if let task, !compact {
                    Button { toggleDone(task) } label: { CheckBox(on: task.isDone, ink: color).padding(.top, 1).contentShape(Rectangle()) }
                        .buttonStyle(.plain)
                        .help(task.isDone ? "Mark as not done" : "Mark as done")
                }
                Text(block.title).font(.body(12, bold: true)).lineLimit(compact ? 1 : 2)
                    .strikethrough(task?.isDone == true)
            }
            if block.kind == .graded && !compact {
                Text(block.subtitle.isEmpty ? "graded" : "graded, \(block.subtitle)").font(.body(10, bold: true))
            } else if !compact, block.end.timeIntervalSince(block.start) >= 2700 {
                Text("\(TimeCopy.time(preview.start)) to \(TimeCopy.time(preview.end))").font(.body(11)).opacity(0.85)
            }
            // Whatever lines fit the block's height; the card clips the rest.
            if !compact && !block.notes.isEmpty {
                Text(block.notes).font(.body(10)).opacity(0.75)
            }
        }
        .foregroundStyle(textColor)
        .padding(.horizontal, 6).padding(.vertical, 3)
        // min 0: take the slot's size even when the text needs more, so a short block clips instead of spilling over its neighbours.
        .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .topLeading)
        .background(fill)
        .overlay(alignment: .leading) { if !placed && !selected { Rectangle().fill(color).frame(width: 3) } }
        .overlay { if placed { RoundedRectangle(cornerRadius: 5).strokeBorder(color, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3])) } }
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .shadow(color: .black.opacity(move == .zero ? 0 : 0.25), radius: 6, y: 3)
    }

    private var fill: Color {
        if placed { return color.opacity(selected ? 0.3 : 0.12) }
        if selected { return color }
        return color.opacity(scheme == .dark ? 0.3 : 0.2)
    }
    private var textColor: Color {
        if placed { return Ink.fg }
        guard selected else { return Ink.fg }
        // Palette colours all suit dark text; a dark colour picked by hand gets white.
        return Color.luminance(color.hex) > 0.2 ? Ink.onFill : .white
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
            .onChanged { move = $0.translation; select() }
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
        } else if let id = block.itemID, block.kind == .graded {
            model.store.retimeGraded(id: id, start: r.start, end: r.end)
            model.changed()
        } else if let id = block.itemID {
            model.store.schedule(id: id, start: r.start, minutes: Int(r.end.timeIntervalSince(r.start) / 60), block: block.blockIndex)
            model.changed()
        }
    }

    /// Selected, with this occurrence's times for ⌘C / ⌘X.
    private func select() {
        model.selectedEventID = block.id
        model.selectedTimes = (block.start, block.end)
    }

    private func open() {
        select()
        // Double-clicking the task whose details are open closes them.
        if let id = block.itemID { model.inspecting = model.inspecting?.id == id ? nil : model.store.item(id: id); return }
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

/// Reads the model's event draft for its content alone, so a draft opening or changing redraws this, not its parent.
private struct DraftGate<Content: View>: View {
    @Environment(AppModel.self) private var model
    @ViewBuilder let content: (EventDraft?) -> Content
    var body: some View { content(model.eventDraft) }
}
