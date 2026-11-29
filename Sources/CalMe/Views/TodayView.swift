import SwiftUI
import CalMeCore

/// One wide day: hour grid on the left, the day's ticks and graded work beside it.
struct TodayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let day = model.anchorDate
        let interval = Calendar.current.dateInterval(of: .day, for: day)!
        let items = Array(Set(model.store.items(dueIn: interval) + model.store.items(blockedIn: interval)))
        let blocks = BoardLayout.blocks(day: day, events: model.events, items: items)
        let list = model.store.dayList(day)
        let graded = model.store.graded(in: interval)
        let progress = model.store.progress(day: day)

        HStack(alignment: .top, spacing: 24) {
            ScrollView {
                HourGrid(day: day, blocks: blocks, hourHeight: 56, showHours: true)
                    .padding(.top, 10)
            }
            .scrollIndicators(.never)
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 12) {
                Text(progress.total == 0 ? "Nothing planned yet" : "\(progress.done) of \(progress.total) done")
                    .font(.body(15)).foregroundStyle(Ink.muted)
                if !graded.isEmpty {
                    RailCard(title: "Graded today") {
                        ForEach(graded) { CheckRow(item: $0, ink: Ink.red, size: 19) }
                    }
                }
                RailCard(title: "Ticks for today") {
                    if list.isEmpty {
                        Text("Drag a task from the Inbox or a week onto the hours to plan it.")
                            .font(.hand(16)).foregroundStyle(Ink.muted)
                    }
                    ForEach(list) { item in
                        CheckRow(item: item, size: 19)
                        ForEach(item.children) { CheckRow(item: $0, size: 16).padding(.leading, 26) }
                    }
                }
                Spacer()
            }
            .frame(width: 360)
        }
        .padding(.bottom, 16)
    }
}
