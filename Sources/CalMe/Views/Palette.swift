import SwiftUI
import CalMeCore

/// ⌘K: find anything (to-dos, assessments, notes, courses, habits) or create a to-do from what you typed.
struct CommandPalette: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""
    @FocusState private var focused: Bool

    var body: some View {
        let hits = model.store.search(query)
        let pages = AppModel.Page.destinations.filter { query.isEmpty || $0.rawValue.localizedCaseInsensitiveContains(query) }
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(Ink.muted)
                TextField("Search, or type a to-do like CS135 A10 Q1 tue 2pm", text: $query)
                    .textFieldStyle(.plain).font(.body(16)).focused($focused)
                    .onSubmit { if let first = hits.first { open(first) } else { create() } }
            }
            .padding(14)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                        result(icon: "plus.circle", title: "Create to-do: \(query)", detail: "Return when nothing else matches", action: create)
                        result(icon: "sparkles", title: "Ask AI: \(query)", detail: "Your AI reads your planner and calendar") {
                            dismiss(); model.ask(query)
                        }
                    }
                    ForEach(hits) { hit in
                        switch hit {
                        case .item(let i): result(icon: i.kind.isGraded ? "exclamationmark.circle" : "checkmark.circle", title: i.title,
                                                  detail: [i.lane?.code, i.due.map { TimeCopy.format($0, "EEE MMM d") }].compactMap { $0 }.joined(separator: ", ")) { open(hit) }
                        case .note(let n): result(icon: "note.text", title: n.title.isEmpty ? "Untitled note" : n.title, detail: "Note") { open(hit) }
                        case .lane(let l): result(icon: "book.closed", title: l.code, detail: l.name) { open(hit) }
                        case .habit(let h): result(icon: "repeat", title: h.title, detail: "Habit") { open(hit) }
                        }
                    }
                    ForEach(pages) { page in
                        result(icon: page.icon, title: "Go to \(page.rawValue)", detail: "") { model.page = page; dismiss() }
                    }
                }
                .padding(8)
            }
            .frame(maxHeight: 380)
        }
        .frame(width: 560)
        .onAppear { focused = true }
    }

    private func result(icon: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).frame(width: 18).foregroundStyle(Ink.muted)
                Text(title).font(.body(14)).lineLimit(1)
                Spacer()
                Text(detail).font(.body(12)).foregroundStyle(Ink.muted).lineLimit(1)
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func dismiss() { model.showingPalette = false }

    private func open(_ hit: SearchHit) {
        dismiss()
        switch hit {
        case .item(let i): model.inspecting = i
        case .note(let n): model.selectedNote = n; model.page = .notes
        case .lane(let l): model.openCourse = l
        case .habit: model.page = .today
        }
    }

    private func create() {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        model.lastError = nil
        _ = model.quickAdd(text)
        dismiss()
    }
}

/// Menu-bar quick add: works while CalMe is in the background.
struct MenuBarPanel: View {
    @Environment(AppModel.self) private var model
    @State private var text = ""
    @State private var confirmation = ""

    var body: some View {
        let _ = model.revision
        VStack(alignment: .leading, spacing: 8) {
            TextField("Add a to-do, like CS135 A10 Q1 tue 2pm", text: $text)
                .textFieldStyle(.roundedBorder)
                .onSubmit { confirmation = model.quickAdd(text); text = "" }
            if !confirmation.isEmpty { Text(confirmation).font(.body(11)).foregroundStyle(Ink.muted) }
            Text("Today").font(.body(12, bold: true))
            let todos = model.store.dayList(Date())
            if todos.isEmpty { Text("Nothing yet.").font(.body(12)).foregroundStyle(Ink.muted) }
            ForEach(todos) { CheckRow(item: $0, size: 13) }
            if let next = model.store.comingUp(from: Date(), limit: 1).first {
                Text("Next graded: \(next.lane?.code ?? "") \(next.shortTitle)").font(.body(12)).foregroundStyle(Ink.red)
            }
            Divider()
            Button("Open CalMe") { NSApp.activate(ignoringOtherApps: true) }
        }
        .padding(12)
        .frame(width: 300)
    }
}
