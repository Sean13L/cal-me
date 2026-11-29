import SwiftUI
import CalMeCore

/// 8 am to 9 pm for one day. Classes are solid lane fills, graded work solid red, Sean's blocks dashed.
/// Dropping a task here blocks it at that time; dragging a block's bottom edge resizes it.
struct HourGrid: View {
    @Environment(AppModel.self) private var model
    @State private var dropTargeted = false
    let day: Date
    let blocks: [BoardBlock]
    var hourHeight: CGFloat = 38
    var showHours = false
    static let firstHour = 8, lastHour = 21

    var body: some View {
        GeometryReader { geo in
            let inset: CGFloat = showHours ? 36 : 0
            let width = geo.size.width - inset
            ZStack(alignment: .topLeading) {
                ForEach(0...(Self.lastHour - Self.firstHour), id: \.self) { i in
                    Rectangle().fill(Ink.line).frame(width: width, height: 1).offset(x: inset, y: CGFloat(i) * hourHeight)
                    if showHours, i < Self.lastHour - Self.firstHour {
                        Text(hourLabel(Self.firstHour + i)).font(.hand(15)).foregroundStyle(Ink.muted)
                            .frame(width: 28, alignment: .trailing)
                            .offset(y: CGFloat(i) * hourHeight + 2)
                    }
                }
                ForEach(blocks) { block in
                    BlockView(block: block, hourHeight: hourHeight, color: color(for: block))
                        .frame(width: width / CGFloat(block.columns) - 2,
                               height: max(14, height(of: block)))
                        .offset(x: inset + width / CGFloat(block.columns) * CGFloat(block.column), y: y(of: block.start))
                }
                if Calendar.current.isDateInToday(day) { nowLine }
            }
        }
        .frame(height: hourHeight * CGFloat(Self.lastHour - Self.firstHour))
        .clipped() // late items (a 9 pm deadline) live in the day's red pin, not below the grid
        .overlay { if dropTargeted { RoundedRectangle(cornerRadius: 6).strokeBorder(Ink.amber, style: StrokeStyle(lineWidth: 2, dash: [6, 4])) } }
        .contentShape(Rectangle())
        .dropDestination(for: String.self) { ids, location in
            guard let id = ids.first.flatMap(UUID.init(uuidString:)) else { return false }
            let minutes = Int(location.y / hourHeight * 60) + Self.firstHour * 60
            let start = Calendar.current.date(byAdding: .minute, value: minutes, to: Calendar.current.startOfDay(for: day))!
            model.store.schedule(id: id, start: start)
            model.changed()
            return true
        } isTargeted: { dropTargeted = $0 }
    }

    private var nowLine: some View {
        Rectangle().fill(Ink.amber).frame(height: 2)
            .padding(.leading, showHours ? 36 : 0)
            .offset(y: y(of: Date()))
            .accessibilityLabel("Now, \(TimeCopy.time(Date()))")
    }

    private func y(of date: Date) -> CGFloat {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0) - Self.firstHour * 60
        return CGFloat(minutes) / 60 * hourHeight
    }

    private func height(of b: BoardBlock) -> CGFloat { CGFloat(b.end.timeIntervalSince(b.start) / 3600) * hourHeight - 2 }

    private func hourLabel(_ h: Int) -> String { String(h > 12 ? h - 12 : h) }

    private func color(for b: BoardBlock) -> Color {
        if b.kind == .graded { return Ink.red }
        return b.laneCode.flatMap { model.store.lane(code: $0)?.colorHex }.map { Color(hex: $0) } ?? Color(hex: "#A9B4C9")
    }
}

struct BlockView: View {
    @Environment(AppModel.self) private var model
    let block: BoardBlock
    let hourHeight: CGFloat
    let color: Color
    @State private var stretch: CGFloat = 0

    /// Dashed = a block Sean placed (in CalMe, or a course study block in his calendar); everything else solid.
    private var solid: Bool { !(block.kind == .placed || (block.kind == .calendarBlock && block.laneCode != nil)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(block.title).font(.body(12, bold: true)).lineLimit(2)
            if !block.subtitle.isEmpty { Text(block.subtitle).font(.body(11)).lineLimit(1) }
        }
        .foregroundStyle(block.kind == .graded ? Ink.onAccent : solid ? Ink.onFill : Ink.fg)
        .padding(.horizontal, 6).padding(.vertical, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 7).fill(solid ? color : color.opacity(0.10)))
        .overlay {
            if !solid {
                RoundedRectangle(cornerRadius: 7).strokeBorder(color, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
            }
        }
        .padding(.bottom, -stretch)
        .overlay(alignment: .bottom) { if block.kind == .placed { resizeHandle } }
        .clipped()
        .modifier(DraggableIfPlaced(itemID: block.kind == .placed ? block.itemID : nil))
        .modifier(OpensInspector(itemID: block.itemID))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(block.title), \(TimeCopy.time(block.start)) to \(TimeCopy.time(block.end))"))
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

/// Blocks tied to an item are buttons, so the keyboard can open their details too.
private struct OpensInspector: ViewModifier {
    @Environment(AppModel.self) private var model
    let itemID: UUID?
    func body(content: Content) -> some View {
        if let itemID {
            Button { model.inspecting = model.store.item(id: itemID) } label: { content }.buttonStyle(.plain)
        } else { content }
    }
}

private struct DraggableIfPlaced: ViewModifier {
    let itemID: UUID?
    func body(content: Content) -> some View {
        if let itemID { content.draggable(itemID.uuidString) } else { content }
    }
}
