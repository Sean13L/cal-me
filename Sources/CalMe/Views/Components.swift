import SwiftUI
import CalMeCore

/// A tickable row; graded work is red. Hover shows ⓘ for details; drag it onto the calendar to block time.
struct CheckRow: View {
    @Environment(AppModel.self) private var model
    let item: Item
    var ink: Color = Ink.fg
    var size: CGFloat = 14
    var lineLimit: Int? = 2
    @State private var hovering = false

    var body: some View {
        let graded = item.kind.isGraded
        Toggle(isOn: Binding(
            get: { item.isDone },
            set: { done in item.status = done ? .done : .todo; model.changed() })) {
            HStack(spacing: 6) {
                if let hex = item.lane?.colorHex {
                    RoundedRectangle(cornerRadius: 2).fill(Color(hex: hex)).frame(width: 4, height: 14).accessibilityHidden(true)
                }
                Text(item.title)
                    .font(.body(size))
                    .foregroundStyle(graded ? Ink.red : (item.isDone ? Ink.muted : ink))
                    .strikethrough(item.isDone)
                    .lineLimit(lineLimit)
                    .fixedSize(horizontal: false, vertical: lineLimit == nil)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(InkCheckboxStyle(ink: graded ? Ink.red : Ink.accent))
        .accessibilityLabel(Text([item.title, item.lane?.code].compactMap { $0 }.joined(separator: ", ")))
        .accessibilityAction(named: "Open details") { model.inspecting = item }
        .overlay(alignment: .trailing) {
            if hovering {
                Button { model.inspecting = item } label: { Image(systemName: "info.circle") }
                    .buttonStyle(.borderless).accessibilityLabel("Details for \(item.title)")
            }
        }
        .onHover { hovering = $0 }
        .draggable(item.id.uuidString)
        .contextMenu {
            Button("Details") { model.inspecting = item }
            if item.blockStart != nil { Button("Remove time block") { model.store.unschedule(id: item.id); model.changed() } }
            Button("Delete", role: .destructive) { model.delete(item) }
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
                    .strokeBorder(configuration.isOn ? ink : Ink.muted, lineWidth: 1.5)
                    .background(RoundedRectangle(cornerRadius: 4).fill(configuration.isOn ? ink : .clear))
                    .overlay { if configuration.isOn { Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(Ink.onAccent) } }
                    .frame(width: 16, height: 16)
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
                    .frame(width: 78, alignment: .leading)
                Text(ticketTitle).font(.body(13, bold: true)).foregroundStyle(Ink.red)
                    .lineLimit(1).truncationMode(.tail).layoutPriority(1)
                Spacer(minLength: 4)
                WeightPill(text: item.weight)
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

/// A rounded panel used by the rail cards, with an optional + in its heading.
struct RailCard<Content: View>: View {
    let title: String
    var amber = false
    var addLabel: String? = nil
    var onAdd: (() -> Void)? = nil
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.body(13, bold: true)).foregroundStyle(amber ? Ink.accent : Ink.fg)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let onAdd { PlusButton(label: addLabel ?? "Add", action: onAdd) }
            }
            content
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(amber ? Ink.amberSoft : Ink.surface))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(amber ? Ink.accent.opacity(0.5) : Ink.line))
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
