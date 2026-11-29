import SwiftUI
import CalMeCore

/// A tickable row: green hand ink, struck through when done. Draggable onto the hour grid.
struct CheckRow: View {
    @Environment(AppModel.self) private var model
    let item: Item
    var ink: Color = Ink.green
    var size: CGFloat = 17
    var lineLimit: Int? = 2
    @State private var hovering = false

    var body: some View {
        Toggle(isOn: Binding(
            get: { item.isDone },
            set: { done in item.status = done ? .done : .todo; model.changed() })) {
            Text(item.title)
                .font(.hand(size))
                .foregroundStyle(ink)
                .strikethrough(item.isDone)
                .lineLimit(lineLimit)
                .fixedSize(horizontal: false, vertical: lineLimit == nil)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(InkCheckboxStyle(ink: ink))
        .accessibilityLabel(Text([item.title, item.lane?.code].compactMap { $0 }.joined(separator: ", ")))
        .accessibilityAction(named: "Open details") { model.inspecting = item }
        // A double-click handler here swallowed the checkbox's single click; details open from ⓘ instead.
        .overlay(alignment: .trailing) {
            if hovering {
                Button { model.inspecting = item } label: { Image(systemName: "info.circle") }
                    .buttonStyle(.borderless).accessibilityLabel("Details for \(item.title)")
            }
        }
        .onHover { hovering = $0 }
        .draggable(item.id.uuidString)
        .contextMenu {
            Button("Open details") { model.inspecting = item }
            if item.blockStart != nil { Button("Remove time block") { model.store.unschedule(id: item.id); model.changed() } }
        }
    }
}

struct InkCheckboxStyle: ToggleStyle {
    var ink: Color
    var minHeight: CGFloat = 28
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(ink, lineWidth: 2)
                    .background(RoundedRectangle(cornerRadius: 4).fill(configuration.isOn ? ink : .clear))
                    .frame(width: 18, height: 18)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 }
                configuration.label
            }
            .frame(minHeight: minHeight)
        }
        .buttonStyle(.plain)
    }
}

struct WeightPill: View {
    let text: String
    var body: some View {
        if !text.isEmpty {
            Text(text)
                .font(.body(11, bold: true))
                .foregroundStyle(Ink.onAccent)
                .padding(.horizontal, 8).padding(.vertical, 1)
                .background(Capsule().fill(Ink.red))
                .fixedSize()
        }
    }
}

/// Red "coming up" ticket: when, what, and its weight.
struct RedTicket: View {
    @Environment(AppModel.self) private var model
    let item: Item
    var body: some View {
        Button { model.inspecting = item } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(item.due.map(ticketTime) ?? "")
                    .font(.body(13)).foregroundStyle(Ink.muted)
                    .frame(width: 88, alignment: .leading)
                Text(ticketTitle).font(.hand(18)).foregroundStyle(Ink.red).fixedSize() // "MATH137 Quiz 9": short by construction
                WeightPill(text: item.weight)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Ink.red.opacity(0.45)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var ticketTitle: String {
        [item.lane?.code.replacingOccurrences(of: " ", with: ""), item.shortTitle].compactMap { $0 }.joined(separator: " ")
    }

    private func ticketTime(_ due: Date) -> String {
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: due)).day ?? 0
        let day = days < 7 ? TimeCopy.shortDay(due) : TimeCopy.format(due, "MMM d")
        return item.dueHasTime && days < 7 ? "\(day) \(TimeCopy.time(due))" : day
    }
}

/// A rounded panel used by the rail cards.
struct RailCard<Content: View>: View {
    let title: String
    var amber = false
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.hand(20)).foregroundStyle(amber ? Ink.amber : Ink.blue)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(amber ? Ink.amberSoft : Ink.surface))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(amber ? Ink.amber : Ink.line))
    }
}

/// Amber primary and plain secondary buttons for the rail.
struct InkButtonStyle: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body(13, bold: true))
            .foregroundStyle(primary ? Ink.onAccent : Ink.fg)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 8).fill(primary ? Ink.amber : Ink.surface2))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(primary ? Ink.amber : Ink.line))
            .offset(y: configuration.isPressed ? 1 : 0)
    }
}
