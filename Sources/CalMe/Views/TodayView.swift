import SwiftUI
import CalMeCore

/// One wide day: the hour grid gets the width; that day's ticks live in the rail (day desk layout).
struct TodayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let _ = model.revision
        let day = model.anchorDate
        let interval = Calendar.current.dateInterval(of: .day, for: day)!
        let items = Array(Set(model.store.items(dueIn: interval) + model.store.items(blockedIn: interval)))
        ScrollView {
            HourGrid(day: day, blocks: BoardLayout.blocks(day: day, events: model.events, items: items),
                     hourHeight: 56, showHours: true)
                .padding(.top, 10)
        }
        .scrollIndicators(.never)
        .padding(.bottom, 16)
    }
}
