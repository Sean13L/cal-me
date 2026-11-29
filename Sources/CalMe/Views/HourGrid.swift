import SwiftUI
import CalMeCore

/// One day's 24 hours. Click empty time to add an Apple Calendar event there; click an event to edit it.
/// Drop a task to block time for it; drag a block's bottom edge to resize it.
struct HourGrid: View {
    @Environment(AppModel.self) private var model
    @State private var dropTargeted = false
    let day: Date
    let blocks: [BoardBlock]
    var hourHeight: CGFloat = 46
    static let hours = 24

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Color.clear.contentShape(Rectangle())
                    .onTapGesture { location in newEvent(atY: location.y) }
                ForEach(0..<Self.hours, id: \.self) { i in
                    Rectangle().fill(Ink.line).frame(height: 1).offset(y: CGFloat(i) * hourHeight).allowsHitTesting(false)
                }
                ForEach(blocks) { block in
                    BlockView(block: block, hourHeight: hourHeight, color: color(for: block))
                        .frame(width: geo.size.width / CGFloat(block.columns) - 3, height: max(16, height(of: block)))
                        .offset(x: geo.size.width / CGFloat(block.columns) * CGFloat(block.column) + 1, y: y(of: block.start))
                }
                if Calendar.current.isDateInToday(day) {
                    Rectangle().fill(Ink.now).frame(height: 2).offset(y: y(of: Date()))
                        .allowsHitTesting(false)
                        .accessibilityLabel("Now, \(TimeCopy.time(Date()))")
                }
            }
        }
        .frame(height: hourHeight * CGFloat(Self.hours))
        .overlay { if dropTargeted { Rectangle().strokeBorder(Ink.accent, style: StrokeStyle(lineWidth: 2, dash: [6, 4])) } }
        .dropDestination(for: String.self) { ids, location in
            guard let id = ids.first.flatMap(UUID.init(uuidString:)) else { return false }
            model.store.schedule(id: id, start: time(atY: location.y))
            model.changed()
            return true
        } isTargeted: { dropTargeted = $0 }
    }

    private func newEvent(atY y: CGFloat) {
        let start = time(atY: y)
        model.eventDraft = EventDraft(start: start, end: start.addingTimeInterval(3600),
                                      calendarTitle: model.classes.defaultCalendarTitle)
    }

    /// The grid time at a vertical position, snapped down to the half hour.
    private func time(atY y: CGFloat) -> Date {
        let minutes = Int(y / hourHeight * 60) / 30 * 30
        return Calendar.current.date(byAdding: .minute, value: max(0, minutes), to: Calendar.current.startOfDay(for: day))!
    }

    private func y(of date: Date) -> CGFloat {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return CGFloat((c.hour ?? 0) * 60 + (c.minute ?? 0)) / 60 * hourHeight
    }

    private func height(of b: BoardBlock) -> CGFloat { CGFloat(b.end.timeIntervalSince(b.start) / 3600) * hourHeight - 2 }

    private func color(for b: BoardBlock) -> Color {
        if b.kind == .graded, b.laneCode == nil { return Ink.red }
        return b.laneCode.flatMap { model.store.lane(code: $0)?.colorHex }.map { Color(hex: $0) } ?? Color(hex: "#A9B4C9")
    }
}

/// An event on the grid. Light theme: a solid course plate. Dark theme: a tinted card with a leading bar.
/// Dashed = a block Sean placed for a task.
struct BlockView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let block: BoardBlock
    let hourHeight: CGFloat
    let color: Color
    var compact = false
    @State private var stretch: CGFloat = 0

    private var placed: Bool { block.kind == .placed }

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 1) {
                Text(block.title).font(.body(12, bold: true)).lineLimit(compact ? 1 : 2)
                if block.kind == .graded && !compact {
                    Text(block.subtitle.isEmpty ? "graded" : "graded, \(block.subtitle)").font(.body(10, bold: true))
                } else if !compact, block.end.timeIntervalSince(block.start) >= 3000 {
                    Text("\(TimeCopy.time(block.start)) to \(TimeCopy.time(block.end))").font(.body(11)).opacity(0.85)
                }
            }
            .foregroundStyle(textColor)
            .padding(.horizontal, 6).padding(.vertical, 3)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(fill)
            .overlay(alignment: .leading) { if scheme == .dark && !placed { Rectangle().fill(color).frame(width: 3) } }
            .overlay { if placed { RoundedRectangle(cornerRadius: 5).strokeBorder(color, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3])) } }
            .clipShape(RoundedRectangle(cornerRadius: scheme == .dark ? 5 : 3))
        }
        .buttonStyle(.plain)
        .padding(.bottom, -stretch)
        .overlay(alignment: .bottom) { if placed && !compact { resizeHandle } }
        .modifier(DraggableIfPlaced(itemID: placed ? block.itemID : nil))
        .accessibilityLabel(Text("\(block.title), \(TimeCopy.time(block.start)) to \(TimeCopy.time(block.end))"))
    }

    private var fill: Color {
        if placed { return color.opacity(0.12) }
        return scheme == .dark ? color.opacity(0.28) : color
    }
    private var textColor: Color { scheme == .dark || placed ? Ink.fg : Ink.onFill }

    private func open() {
        if let id = block.itemID { model.inspecting = model.store.item(id: id); return }
        let eventID = String(block.id.dropFirst(3))
        guard let e = model.events.first(where: { $0.id == eventID }) else { return }
        model.eventDraft = EventDraft(id: e.id, title: e.title, start: e.start, end: e.end, allDay: e.isAllDay, calendarTitle: e.calendarName)
    }

    private var resizeHandle: some View {
        Rectangle().fill(Color.clear).frame(height: 8).contentShape(Rectangle())
            .onHover { inside in inside ? NSCursor.resizeUpDown.push() : NSCursor.pop() }
            .gesture(DragGesture(minimumDistance: 2)
                .onChanged { stretch = $0.translation.height }
                .onEnded { value in
                    guard let id = block.itemID else { return }
                    let minutes = block.end.timeIntervalSince(block.start) / 60 + value.translation.height / hourHeight * 60
                    stretch = 0
                    model.store.resize(id: id, minutes: Int(minutes))
                    model.changed()
                })
    }
}

private struct DraggableIfPlaced: ViewModifier {
    let itemID: UUID?
    func body(content: Content) -> some View {
        if let itemID { content.draggable(itemID.uuidString) } else { content }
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
