import SwiftUI
import CalMeCore

/// Woday-style navigation: pages, then courses and lanes.
struct Sidebar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let now = Date()
        let todayOpen = model.store.dayList(now).filter { !$0.isDone }.count
        let overdue = model.store.rolloverCandidates(today: now).count
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term?.archived == false }
            .sorted { ($0.kind == .course ? 0 : 1, $0.code) < ($1.kind == .course ? 0 : 1, $1.code) }

        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(AppModel.Page.allCases.filter { $0 != .courses }) { page in
                    row(page.rawValue, icon: page.icon, selected: model.page == page,
                        badge: page == .today ? todayOpen + overdue : nil) { model.page = page }
                }
                Text("Courses & lanes").font(.body(11, bold: true)).foregroundStyle(Ink.muted)
                    .padding(.horizontal, 10).padding(.top, 16).padding(.bottom, 4)
                ForEach(lanes) { lane in
                    let next = model.store.comingUp(from: now, limit: 30).first { $0.lane == lane }
                    Button { model.openCourse = lane } label: {
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 3).fill(Color(hex: lane.colorHex)).frame(width: 10, height: 10)
                            Text(lane.code).font(.body(13)).lineLimit(1)
                            Spacer(minLength: 4)
                            if let next { Text(next.shortTitle).font(.body(11)).foregroundStyle(Ink.red).lineLimit(1) }
                        }
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens the course page")
                }
                row("Manage courses & terms", icon: "slider.horizontal.3", selected: model.page == .courses, badge: nil) { model.page = .courses }
                    .padding(.top, 4)
            }
            .padding(10)
        }
        .frame(width: 220)
        .background(Ink.surface)
        .overlay(alignment: .trailing) { Rectangle().fill(Ink.line).frame(width: 1) }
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
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
