import SwiftUI
import CalMeCore

/// A tickable row. The box ticks (its whole square, not just the outline); the title opens details beside it.
/// Graded work is red. Drag the title onto the calendar to block time.
struct CheckRow: View {
    @Environment(AppModel.self) private var model
    let item: Item
    var ink: Color = Ink.fg
    var size: CGFloat = 14
    var lineLimit: Int? = 2
    /// Off where the column already says the course (the term map).
    var showLane = true
    /// "Lec 3–5 · Φ2.1 · truth tables…": the first part as the label, the rest muted underneath.
    var splitDetail = false

    var body: some View {
        let graded = item.kind.isGraded
        let parts = splitDetail ? item.title.components(separatedBy: " · ") : [item.title]
        let selected = model.inspecting == item || model.picked.contains(item)
        HStack(alignment: .top, spacing: 4) {
            Button {
                if !item.isDone { Haptics.tick() }
                // A ticked row leaving a filtered list fades out and the rest close the gap, instead of jumping.
                withAnimation(.easeOut(duration: 0.2)) { item.setDone(!item.isDone); model.changed() }
            } label: {
                CheckBox(on: item.isDone, ink: graded ? Ink.red : Ink.accent)
                    .frame(width: 26, height: 24).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(item.title))
            .accessibilityValue(item.isDone ? "done" : "not done")
            HStack(alignment: .top, spacing: 6) {
                if showLane, let hex = item.lane?.colorHex {
                    RoundedRectangle(cornerRadius: 2).fill(Color(hex: hex)).frame(width: 4, height: 14).padding(.top, 4).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(parts[0])
                        .font(.body(size))
                        .foregroundStyle(graded ? Ink.red : (item.isDone ? Ink.muted : ink))
                        .strikethrough(item.isDone)
                        .lineLimit(lineLimit)
                        .fixedSize(horizontal: false, vertical: lineLimit == nil)
                    if parts.count > 1 {
                        Text(parts.dropFirst().joined(separator: " · ")).font(.body(size - 1)).foregroundStyle(Ink.muted).lineLimit(2)
                    }
                }
                .padding(.top, 3)
            }
            .frame(maxWidth: .infinity, minHeight: 24, alignment: .topLeading)
            .contentShape(Rectangle())
            .help(item.title)
            .onTapGesture { click() }
            .draggable(item.id.uuidString)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Shows details")
            .accessibilityAction { model.inspecting = item }
        }
        .padding(.horizontal, 2)
        .hoverHighlight()
        .background(RoundedRectangle(cornerRadius: 6).fill(selected ? Ink.accent.opacity(0.14) : .clear))
        .contextMenu {
            let targets = model.targets(for: item)
            let movable = targets.filter { !$0.isDone && $0.kind != .section }
            if targets.count == 1 { Button("Details") { model.inspecting = item } }
            if !movable.isEmpty {
                Menu(targets.count > 1 ? "Move \(movable.count) Tasks To" : "Move To") {
                    ForEach(Self.moveChoices(from: .now), id: \.day) { choice in
                        Button(choice.label) { move(movable, to: choice.day) }
                    }
                    Divider()
                    Button("Someday") { model.store.moveToSomeday(movable); model.picked = []; model.changed() }
                }
                Menu("Wait Until") {
                    ForEach(Self.moveChoices(from: .now), id: \.day) { choice in
                        Button(choice.label) { model.store.wait(movable, until: choice.day); model.picked = []; model.changed() }
                    }
                }
                Menu("Takes") {
                    ForEach(Self.estimates, id: \.self) { m in
                        Button(Self.duration(m)) { movable.forEach { $0.blockMinutes = m }; model.changed() }
                    }
                }
                Button("Block Time") { Task { await model.autoBlock(movable) } }
            }
            if targets.count == 1, item.blockStart != nil { Button("Remove time block") { model.store.unschedule(id: item.id); model.changed() } }
            Button(targets.count > 1 ? "Delete \(targets.count) Tasks" : "Delete", role: .destructive) {
                targets.forEach(model.delete)
            }
        }
    }

    /// Shift- or ⌘-click adds or removes a task from the picked set; a plain click picks just this one.
    /// shortcut: shift toggles rather than selecting a range, since a row doesn't know its list's order.
    private func click() {
        guard NSEvent.modifierFlags.contains(.shift) || NSEvent.modifierFlags.contains(.command) else {
            model.picked = []
            model.inspecting = item
            return
        }
        if model.picked.isEmpty, let current = model.inspecting { model.picked.insert(current) }
        if model.picked.remove(item) == nil { model.picked.insert(item) }
    }

    private func move(_ items: [Item], to day: Date) {
        model.store.moveToDay(items, day: day)
        model.picked = []
        model.changed()
    }

    static let estimates = [15, 30, 45, 60, 90, 120, 180]
    /// 90 → "1h 30m".
    static func duration(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        return h == 0 ? "\(m)m" : m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }

    /// Tomorrow, each day of the coming week by name, next week and the week after.
    static func moveChoices(from now: Date, cal: Calendar = .current) -> [(label: String, day: Date)] {
        let today = cal.startOfDay(for: now)
        let day = { (n: Int) in cal.date(byAdding: .day, value: n, to: today)! }
        return [("Tomorrow", day(1))]
            + (2...6).map { (TimeCopy.format(day($0), "EEEE, MMM d"), day($0)) }
            + [("In 1 Week · \(TimeCopy.format(day(7), "MMM d"))", day(7)),
               ("In 2 Weeks · \(TimeCopy.format(day(14), "MMM d"))", day(14))]
    }
}

/// A list row with fixed trailing columns (weight, date), so every row in a list lines up like a table.
struct ItemLine: View {
    let item: Item
    var dateFormat = "EEE MMM d"
    var showLane = true
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            CheckRow(item: item, showLane: showLane)
            Text(item.kind.isGraded ? item.weight : "").font(.body(12)).foregroundStyle(Ink.muted)
                .lineLimit(1).frame(width: 110, alignment: .leading).padding(.top, 5)
            Text(item.due.map { TimeCopy.format($0, dateFormat) } ?? "").font(.body(12).monospacedDigit()).foregroundStyle(Ink.muted)
                .lineLimit(1).frame(width: 84, alignment: .leading).padding(.top, 5)
        }
        .accessibilityElement(children: .contain)
    }
}

/// The square tick box.
struct CheckBox: View {
    let on: Bool
    let ink: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .strokeBorder(on ? ink : Ink.muted, lineWidth: 1.5)
            .background(RoundedRectangle(cornerRadius: 4).fill(on ? ink : .clear))
            .overlay {
                Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(Ink.onAccent)
                    .scaleEffect(on || reduceMotion ? 1 : 0.8).opacity(on ? 1 : 0) // never from (near) zero
            }
            .frame(width: 16, height: 16)
            // Ticking lands with a hint of bounce; unticking is a quick fade (exit faster than enter).
            .animation(reduceMotion ? .easeOut(duration: 0.12) : (on ? Motion.tick : .easeOut(duration: 0.1)), value: on)
    }
}

struct InkCheckboxStyle: ToggleStyle {
    var ink: Color
    var minHeight: CGFloat = 28
    func makeBody(configuration: Configuration) -> some View {
        Button { if !configuration.isOn { Haptics.tick() }; configuration.isOn.toggle() } label: {
            HStack(spacing: 8) {
                CheckBox(on: configuration.isOn, ink: ink)
                configuration.label
            }
            .frame(minHeight: minHeight)
            .contentShape(Rectangle()) // the whole row ticks, not only the drawn pixels
        }
        .buttonStyle(.plain)
    }
}

/// "+ Add …": a text field that looks like a row. Click it and type; Return adds the line and leaves a fresh
/// one; Esc or clicking away stops (keeping anything typed). It's always a real field: swapping a button for a
/// field let macOS hand focus to the next field in the window (the day's notes) before this one could take it.
struct InlineAdd: View {
    let prompt: String
    /// Bump to focus the line from elsewhere (the top bar's +).
    var focusRequest = 0
    /// Width of the leading icon slot: 26 lines up with tick boxes in lists, 10 with the sidebar's colour dots.
    var iconWidth: CGFloat = 26
    /// Notion-style: when set, the line shows only while this is true (its group is hovered), and stays while typing.
    var reveal: Bool? = nil
    let onAdd: (String) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        let shown = reveal ?? true || focused || !text.isEmpty
        HStack(spacing: 8) {
            Group {
                if focused {
                    if iconWidth >= 16 { CheckBox(on: false, ink: Ink.accent).opacity(0.5) }
                    else { RoundedRectangle(cornerRadius: 3).strokeBorder(Ink.muted).frame(width: 10, height: 10) }
                } else {
                    Image(systemName: "plus").font(.system(size: iconWidth >= 16 ? 12 : 10, weight: .semibold)).foregroundStyle(Ink.accent)
                }
            }
            .frame(width: iconWidth)
            TextField(prompt, text: $text).textFieldStyle(.plain).font(.body(14)).focused($focused)
                .onSubmit(commit)
                .onExitCommand { text = ""; focused = false }
        }
        .frame(minHeight: 28)
        .padding(.horizontal, 2) // same inset as CheckRow, so + lines up under the tick boxes
        .contentShape(Rectangle())
        .onTapGesture { focused = true } // the + and the empty end of the row focus the field too
        .hoverHighlight()
        .opacity(shown ? 1 : 0) // hidden lines still take a click, so the row works the moment it appears
        .animation(.easeOut(duration: 0.12), value: shown)
        .onChange(of: focused) { if !focused && !text.trimmingCharacters(in: .whitespaces).isEmpty { commit() } }
        .onChange(of: focusRequest) { focused = true }
    }

    private func commit() {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        withAnimation(.easeOut(duration: 0.2)) { onAdd(t) } // the new row fades in and the line moves down under it
        text = ""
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
            VStack(alignment: .leading, spacing: 3) {
                Text(ticketTitle).font(.body(13, bold: true)).foregroundStyle(Ink.red).lineLimit(1)
                HStack(spacing: 6) {
                    Text(item.due.map(ticketTime) ?? "").font(.body(12)).foregroundStyle(Ink.muted)
                    WeightPill(text: item.weight)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Ink.red.opacity(0.45)))
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 8)).hoverHighlight(8)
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
    /// When set, the heading is a link to the page this card summarises.
    var open: (() -> Void)? = nil
    /// When set, the card shows a close button.
    var close: (() -> Void)? = nil
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                if let open {
                    LinkHeading(title: title, size: 13, color: amber ? Ink.accent : Ink.fg, action: open)
                } else {
                    Text(title).font(.body(13, bold: true)).foregroundStyle(amber ? Ink.accent : Ink.fg)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer()
                if let close {
                    Button(action: close) { Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).frame(width: 20, height: 20).contentShape(Rectangle()) }
                        .buttonStyle(.plain).foregroundStyle(Ink.muted).hoverHighlight()
                        .accessibilityLabel("Close \(title)")
                }
            }
            content
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(amber ? Ink.amberSoft : Ink.surface))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(amber ? Ink.accent.opacity(0.5) : Ink.line))
    }
}

/// A heading that opens its page: a quiet › says it goes somewhere; the whole heading is the click target.
struct LinkHeading: View {
    let title: String
    var size: CGFloat = 13
    var color: Color = Ink.fg
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(title).font(.body(size, bold: true)).foregroundStyle(color)
                Image(systemName: "chevron.right").font(.system(size: size * 0.7, weight: .semibold)).foregroundStyle(Ink.muted)
            }
            .padding(.horizontal, 4).padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 5))
        .hoverHighlight(5)
        .padding(.horizontal, -4)
        .accessibilityAddTraits(.isHeader)
        .accessibilityHint("Opens \(title)")
    }
}

/// A grouped block of fields, as in Calendar's event popover. Shared by the event and task popovers.
struct PopoverCard<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 8).fill(Ink.surface2.opacity(0.6)))
    }
}

/// Every fold in the app: the arrow and the name both open and close it (macOS's own only answers the arrow).
struct FoldStyle: DisclosureGroupStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Button { withAnimation(Motion.or(Motion.quick, reduce: reduceMotion)) { configuration.isExpanded.toggle() } } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                        .rotationEffect(.degrees(configuration.isExpanded ? 90 : 0))
                    configuration.label
                }
                .padding(.horizontal, 4).padding(.vertical, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle(cornerRadius: 5))
            .hoverHighlight(5)
            .padding(.horizontal, -4)
            .accessibilityValue(configuration.isExpanded ? "expanded" : "collapsed")
            if configuration.isExpanded { configuration.content }
        }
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
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.97 : 1) // responds on press-down, not release
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
    }
}
