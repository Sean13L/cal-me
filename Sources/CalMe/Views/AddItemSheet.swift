import SwiftUI
import CalMeCore

/// The one add form behind every + button: a to-do, a weekly to-do, an assessment, or a term-map section.
struct AddItemSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let kind: AddKind
    @State private var title = ""
    @State private var laneCode = ""
    @State private var date = Date()
    @State private var hasTime = false
    @State private var itemKind = ItemKind.assignment
    @State private var weight = ""

    var body: some View {
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }.sorted { $0.code < $1.code }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(heading).font(.title(20))
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 18)) }
                    .buttonStyle(.borderless).foregroundStyle(Ink.muted).keyboardShortcut(.cancelAction).accessibilityLabel("Close")
            }
            TextField(placeholder, text: $title).textFieldStyle(.roundedBorder).font(.body(15)).onSubmit(add)
            Picker("Course or lane", selection: $laneCode) {
                Text("None").tag("")
                ForEach(lanes) { Text($0.code).tag($0.code) }
            }
            switch kind {
            case .assessment:
                Picker("Type", selection: $itemKind) {
                    ForEach([ItemKind.assignment, .quiz, .test, .midterm, .final], id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                TextField("Weight, like 15% or part of 20%", text: $weight).textFieldStyle(.roundedBorder)
                Toggle("Has a time", isOn: $hasTime)
                DatePicker("Due", selection: $date, displayedComponents: hasTime ? [.date, .hourAndMinute] : [.date])
            case .todo:
                DatePicker("Day", selection: $date, displayedComponents: [.date])
            case .weekly, .section:
                EmptyView()
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Add", action: add).keyboardShortcut(.defaultAction)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 420)
        .onAppear(perform: prefill)
    }

    private var heading: String {
        switch kind {
        case .todo: "New to-do"
        case .weekly: "New weekly to-do"
        case .assessment: "New assessment"
        case .section(let code, _): "New \(code) topic"
        }
    }

    private var placeholder: String {
        switch kind {
        case .assessment: "Name, like Quiz 11 or Assignment A11"
        case .section: "Section, like 4.10 Optimization"
        default: "What needs doing? Like MATH137 4.7 problems"
        }
    }

    private func prefill() {
        switch kind {
        case .todo(let day): date = day
        case .weekly(let day): date = day
        case .assessment(let code): laneCode = code ?? ""
        case .section(let code, _): laneCode = code
        }
    }

    private func add() {
        let text = title.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        let lane = laneCode.isEmpty ? CourseCode.normalize(text).flatMap(model.store.lane(code:)) : model.store.lane(code: laneCode)
        let cal = Calendar.current
        let item = Item(title: text)
        model.store.insert(item)
        item.lane = lane
        switch kind {
        case .todo:
            item.due = cal.startOfDay(for: date); item.scope = .day
        case .weekly:
            item.due = cal.startOfDay(for: date); item.scope = .week
        case .assessment:
            item.kind = itemKind; item.weight = weight
            item.due = hasTime ? date : cal.startOfDay(for: date); item.dueHasTime = hasTime; item.scope = .day
        case .section(_, let week):
            item.kind = .section; item.week = week; item.scope = .week
            item.due = model.term?.calendar.weekInterval(week).start
        }
        model.changed()
        dismiss()
    }
}

/// A small + button for card and cell headers.
struct PlusButton: View {
    let label: String
    let action: () -> Void
    var body: some View {
        Button(action: action) { Image(systemName: "plus").font(.system(size: 11, weight: .bold)).frame(width: 22, height: 22) }
            .buttonStyle(.borderless)
            .background(RoundedRectangle(cornerRadius: 6).fill(Ink.surface2))
            .foregroundStyle(Ink.fg)
            .accessibilityLabel(label)
            .help(label)
    }
}
