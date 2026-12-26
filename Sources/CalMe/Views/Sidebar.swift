import SwiftUI
import CalMeCore

/// Navigation: the five pages, then folders (courses first, then your own lists), then setup.
struct Sidebar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let now = Date()
        let todayOpen = model.store.dayList(now).filter { !$0.isDone }.count + model.store.rolloverCandidates(today: now).count
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }
        let courses = lanes.filter { $0.kind == .course && $0.term == model.term }.sorted { $0.code < $1.code }
        let lists = lanes.filter { $0.kind != .course }.sorted { $0.code < $1.code }
        let coming = model.store.comingUp(from: now, limit: 40)

        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                // The crane without its icon plate; the plated version is only for the Dock (scripts/CalMe.icon).
                if let mark = Bundle.main.image(forResource: "CalMe-mark") {
                    HStack(spacing: 8) {
                        Image(nsImage: mark).resizable().scaledToFit()
                            .frame(width: 44, height: 44).accessibilityHidden(true)
                        Text("CalMe").font(.title2.weight(.bold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                }
                ForEach([AppModel.Page.today, .upcoming, .calendar, .term, .tasks, .goals, .notes]) { page in
                    row(page.rawValue, icon: page.icon, selected: model.page == page, badge: page == .today ? todayOpen : nil) { model.page = page }
                }
                LinkHeading(title: "Courses", size: 11, color: Ink.muted) { model.page = .courses }
                    .padding(.horizontal, 10).padding(.top, 16).padding(.bottom, 4)
                ForEach(courses) { lane in
                    folderRow(lane, next: coming.first { $0.lane == lane })
                }
                if model.term == nil {
                    row("Set up your term", icon: "plus", selected: false, badge: nil) { model.page = .courses }
                } else {
                    InlineAdd(prompt: "Add course", iconWidth: 10) { model.addCourse($0) }.padding(.horizontal, 8)
                }
                heading("Folders")
                ForEach(lists) { lane in folderRow(lane, next: nil) }
                InlineAdd(prompt: "New folder", iconWidth: 10) { model.addFolder($0) }
                    .padding(.horizontal, 8)
                Divider().padding(.vertical, 10)
                ForEach([AppModel.Page.courses, .review, .assistant, .settings, .trash]) { page in
                    row(page.rawValue, icon: page.icon, selected: model.page == page, badge: nil) { model.page = page }
                }
            }
            .padding(10)
        }
        .frame(width: 220)
        .fixedSize(horizontal: true, vertical: false) // a wide page never squeezes the sidebar
        .background(SidebarMaterial()) // the structural layer: the system's heavier sidebar material
        .overlay(alignment: .trailing) { Rectangle().fill(Ink.line).frame(width: 1) }
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.body(11, bold: true)).foregroundStyle(Ink.muted)
            .padding(.horizontal, 10).padding(.top, 16).padding(.bottom, 4)
            .accessibilityAddTraits(.isHeader)
    }

    private func folderRow(_ lane: Lane, next: Item?) -> some View {
        let selected = model.page == .folder && model.openCourse == lane
        return Button { model.openCourse = lane } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: lane.colorHex)).frame(width: 10, height: 10)
                Text(lane.code).font(.body(13, bold: selected)).lineLimit(1)
                Spacer(minLength: 4)
                if let next { Text(next.shortTitle).font(.body(11)).foregroundStyle(Ink.red).lineLimit(1) }
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 7).fill(selected ? Ink.accent.opacity(0.15) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 7))
        .hoverHighlight(7)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func row(_ title: String, icon: String, selected: Bool, badge: Int?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).frame(width: 18).foregroundStyle(selected ? Ink.accent : Ink.muted)
                Text(title).font(.body(13, bold: selected))
                Spacer(minLength: 4)
                if let badge, badge > 0 {
                    Text("\(badge)").font(.body(11, bold: true)).foregroundStyle(Ink.muted)
                        .accessibilityLabel("\(badge) open")
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 7).fill(selected ? Ink.accent.opacity(0.15) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle(cornerRadius: 7))
        .hoverHighlight(7)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// No inputs, so a new copy from the window's body is always the same panel. Without this, its @AppStorage
/// wrappers make SwiftUI treat every copy as changed and re-run the body (and its store fetches) on each
/// sidebar, rail or details toggle. What the body reads from the model still redraws it.
extension Sidebar: Equatable { nonisolated static func == (_: Self, _: Self) -> Bool { true } }
