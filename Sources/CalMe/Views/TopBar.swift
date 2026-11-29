import SwiftUI
import CalMeCore

struct TopBar: View {
    @Environment(AppModel.self) private var model
    @State private var quickAdd = ""
    @State private var showingInbox = false

    var body: some View {
        @Bindable var model = model
        HStack(spacing: 16) {
            Text("CalMe").font(.hand(28))
            Picker("View", selection: $model.selectedTab) {
                ForEach(AppModel.Tab.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden().fixedSize()
            HStack(spacing: 4) {
                Button { step(-1) } label: { Image(systemName: "chevron.left") }.accessibilityLabel("Previous")
                Text(periodTitle).font(.hand(30)).foregroundStyle(Ink.blue).lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                Button { step(1) } label: { Image(systemName: "chevron.right") }.accessibilityLabel("Next")
            }
            .buttonStyle(.borderless)
            Spacer(minLength: 8)
            TextField("Add a task, like CS135 A09 Q3 tue 2pm 1h", text: $quickAdd)
                .textFieldStyle(.roundedBorder).font(.body(15)).frame(width: 300)
                .accessibilityLabel("Quick add")
            Button("Inbox \(model.store.inbox().count)") { showingInbox.toggle() }
                .buttonStyle(InkButtonStyle())
                .popover(isPresented: $showingInbox, arrowEdge: .bottom) { InboxPopover().environment(model) }
            Button("Ask AI") { model.showingAI = true }.buttonStyle(InkButtonStyle())
            Button { model.railFolded.toggle() } label: { Image(systemName: "sidebar.right") }
                .buttonStyle(.borderless)
                .accessibilityLabel(model.railFolded ? "Show the rail" : "Fold the rail")
        }
        .padding(.horizontal, 24).padding(.vertical, 10)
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

    private func step(_ direction: Int) {
        let unit: Calendar.Component = switch model.selectedTab {
        case .today: .day
        case .week, .term: .weekOfYear
        case .month: .month
        }
        model.anchorDate = Calendar.current.date(byAdding: unit, value: direction, to: model.anchorDate)!
    }
}
