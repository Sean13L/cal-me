import SwiftUI
import CalMeCore

struct TopBar: View {
    @Environment(AppModel.self) private var model
    @State private var quickAdd = ""
    @State private var showingInbox = false
    @State private var confirmation = ""
    @FocusState private var quickAddFocused: Bool

    var body: some View {
        @Bindable var model = model
        let _ = model.revision // inbox count and progress refresh on every change
        HStack(spacing: 16) {
            Text("CalMe").font(.hand(28))
            Picker("View", selection: $model.selectedTab) {
                ForEach(AppModel.Tab.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden().fixedSize()
            HStack(spacing: 4) {
                Button { model.step(-1) } label: { Image(systemName: "chevron.left") }.accessibilityLabel("Previous")
                Text(periodTitle).font(.hand(30)).foregroundStyle(Ink.blue).lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                Button { model.step(1) } label: { Image(systemName: "chevron.right") }.accessibilityLabel("Next")
                if model.selectedTab == .today {
                    let p = model.store.progress(day: model.anchorDate)
                    if p.total > 0 { Text("\(p.done) of \(p.total) done").font(.body(14)).foregroundStyle(Ink.muted).padding(.leading, 8) }
                }
            }
            .buttonStyle(.borderless)
            Spacer(minLength: 8)
            if !confirmation.isEmpty {
                Text(confirmation).font(.body(13)).foregroundStyle(Ink.muted).lineLimit(1)
            }
            TextField("Add a task, like CS135 A09 Q3 tue 2pm 1h", text: $quickAdd)
                .textFieldStyle(.roundedBorder).font(.body(15)).frame(width: 300)
                .focused($quickAddFocused)
                .accessibilityLabel("Quick add")
                .onSubmit {
                    confirmation = model.quickAdd(quickAdd)
                    quickAdd = ""
                }
                .onChange(of: model.quickAddFocusRequest) { quickAddFocused = true }
            Button("Inbox \(model.store.inbox().count)") { showingInbox.toggle() }
                .buttonStyle(InkButtonStyle())
                .popover(isPresented: $showingInbox, arrowEdge: .bottom) { InboxPopover().environment(model) }
            Button("Ask AI") { model.showingAI = true }.buttonStyle(InkButtonStyle())
            Button { model.railFolded.toggle() } label: { Image(systemName: "sidebar.right") }
                .buttonStyle(.borderless)
                .accessibilityLabel(model.railFolded ? "Show the rail" : "Fold the rail")
        }
        .padding(.leading, 84) // clears the window buttons: the bar sits in the title bar row
        .padding(.trailing, 24).padding(.top, 4).padding(.bottom, 10)
        .background(Ink.surface)
        .overlay(alignment: .bottom) { Rectangle().fill(Ink.line).frame(height: 1) }
    }

    private var periodTitle: String {
        switch model.selectedTab {
        case .today: return TimeCopy.format(model.anchorDate, "EEEE, MMM d")
        case .month: return TimeCopy.format(model.anchorDate, "MMMM yyyy")
        case .term: return model.term?.name ?? "Term"
        case .week:
            let start = model.store.weekInterval(of: model.anchorDate).start
            return TermCalendar(start: start, readingWeek: -1, examWeek: -1).weekLabel(0)
        }
    }
}
