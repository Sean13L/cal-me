import SwiftUI
import CalMeCore

/// One day on the week board: head, red graded pin, hour grid, then that day's ticks.
struct DayColumn: View {
    @Environment(AppModel.self) private var model
    let day: Date

    private var isToday: Bool { Calendar.current.isDateInToday(day) }

    var body: some View {
        let _ = model.revision
        let dayInterval = Calendar.current.dateInterval(of: .day, for: day)!
        let dayItems = model.store.items(dueIn: dayInterval) + model.store.items(blockedIn: dayInterval)
        let blocks = BoardLayout.blocks(day: day, events: model.events, items: Array(Set(dayItems)))
        let list = model.store.dayList(day)
        let pins = model.store.graded(in: dayInterval)

        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(TimeCopy.dayHead(day)).font(.hand(22)).foregroundStyle(Ink.blue)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if isToday {
                    Text("today").font(.body(11, bold: true)).foregroundStyle(Ink.onAccent)
                        .padding(.horizontal, 8).background(Capsule().fill(Ink.amber))
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                // One graded item may wrap to two lines; two or more get a line each.
                ForEach(pins.prefix(2)) { pin in
                    Toggle(isOn: Binding(get: { pin.isDone },
                                         set: { pin.status = $0 ? .done : .todo; model.changed() })) {
                        Text(pinText(pin)).font(.hand(16)).foregroundStyle(Ink.red)
                            .lineLimit(pins.count == 1 ? 2 : 1)
                            .fixedSize(horizontal: false, vertical: true)
                            .strikethrough(pin.isDone)
                    }
                    .toggleStyle(InkCheckboxStyle(ink: Ink.red, minHeight: 20))
                    .accessibilityLabel(Text("Graded: \(pinText(pin))"))
                }
                if pins.count > 2 {
                    Text("and \(pins.count - 2) more graded").font(.hand(14)).foregroundStyle(Ink.red)
                }
            }
            .frame(height: 44, alignment: .topLeading) // same height in every column keeps the hour grids aligned
            HourGrid(day: day, blocks: blocks)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(list) { CheckRow(item: $0) }
                    if list.isEmpty && blocks.isEmpty {
                        Text("Nothing yet. Drag a task here.").font(.hand(16)).foregroundStyle(Ink.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.never)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: 12).fill(Ink.surface.opacity(0.8)).overlay(
            RoundedRectangle(cornerRadius: 12).fill(isToday ? Ink.amber.opacity(0.07) : .clear)))
        .overlay {
            RoundedRectangle(cornerRadius: 12).strokeBorder(isToday ? Ink.amber : Ink.line,
                                                            style: StrokeStyle(lineWidth: isToday ? 2 : 1, dash: isToday ? [6, 4] : []))
        }
        .dropDestination(for: String.self) { ids, _ in
            let items = ids.compactMap(UUID.init(uuidString:)).compactMap(model.store.item(id:))
            model.store.moveToDay(items, day: day)
            model.changed()
            return !items.isEmpty
        }
    }

    /// "Quiz 9, 4.5 to 4.7" or "A09 due 9 pm".
    private func pinText(_ item: Item) -> String {
        if !item.coverage.isEmpty { return "\(item.title), \(item.coverage.replacingOccurrences(of: "–", with: " to "))" }
        let name = item.shortTitle
        return item.dueHasTime ? "\(name) due \(TimeCopy.time(item.due!))" : "\(name) due"
    }
}
