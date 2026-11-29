import SwiftUI
import CalMeCore

/// Apple Calendar-style event editor, shown beside the event. Changes save when it closes.
struct EventPopover: View {
    @Environment(AppModel.self) private var model
    @State var draft: EventDraft
    @State private var original: EventDraft?
    @State private var deleted = false
    @State private var error = ""
    @FocusState private var titleFocused: Bool

    private var readOnly: Bool { draft.id.map { !model.classes.canEdit(id: $0) } ?? false }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4)
                VStack(alignment: .leading, spacing: 6) {
                    TextField("New Event", text: $draft.title)
                        .textFieldStyle(.plain).font(.system(size: 18, weight: .semibold))
                        .focused($titleFocused)
                    Toggle("All-day", isOn: $draft.allDay).toggleStyle(.checkbox).font(.body(12))
                    HStack(spacing: 6) {
                        DatePicker("Date", selection: $draft.start, displayedComponents: .date).labelsHidden()
                        if !draft.allDay {
                            DatePicker("Starts", selection: $draft.start, displayedComponents: .hourAndMinute).labelsHidden()
                            Text("to").font(.body(12)).foregroundStyle(Ink.muted)
                            DatePicker("Ends", selection: $draft.end, in: draft.start..., displayedComponents: .hourAndMinute).labelsHidden()
                        }
                    }
                    .datePickerStyle(.field)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            group {
                Picker("Alert", selection: $draft.alertMinutes) {
                    Text("None").tag(Int?.none)
                    Text("At time of event").tag(Int?.some(0))
                    ForEach([5, 15, 30], id: \.self) { Text("\($0) minutes before").tag(Int?.some($0)) }
                    Text("1 hour before").tag(Int?.some(60))
                    Text("1 day before").tag(Int?.some(1440))
                }
                Picker("Repeat", selection: $draft.repeats) {
                    ForEach(EventDraft.Repeat.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
            }
            group { TextField("Add Location", text: $draft.location).textFieldStyle(.plain) }
            group {
                Picker("Calendar", selection: $draft.calendarTitle) {
                    ForEach(model.classes.writableCalendarTitles(), id: \.self) { title in
                        Label { Text(title) } icon: { Image(systemName: "circle.fill").foregroundStyle(Ink.lane(model.classes.colorHex(calendarTitle: title))) }.tag(title)
                    }
                }
                .labelsHidden()
            }
            group {
                TextField("Add URL", text: $draft.url).textFieldStyle(.plain)
                TextField("Add Notes", text: $draft.notes, axis: .vertical).textFieldStyle(.plain).lineLimit(1...5)
            }
            if readOnly {
                Text("This calendar is read-only, so this event can't be changed here.").font(.body(12)).foregroundStyle(Ink.muted)
            }
            if !error.isEmpty { Text(error).font(.body(12)).foregroundStyle(Ink.red) }
            HStack {
                if !draft.isNew && !readOnly {
                    Button("Delete", role: .destructive) { delete() }
                }
                Spacer()
                Button("Done") { model.eventDraft = nil }.keyboardShortcut(.defaultAction)
            }
        }
        .font(.body(13))
        .disabled(readOnly)
        .padding(14)
        .frame(width: 330)
        .onAppear {
            original = draft
            if draft.isNew { titleFocused = true }
        }
        .onChange(of: draft.start) { old, new in if !draft.allDay { draft.end = draft.end.addingTimeInterval(new.timeIntervalSince(old)) } }
        .onDisappear(perform: commit)
    }

    private var color: Color {
        Ink.lane(CourseCode.normalize(draft.title).flatMap { model.store.lane(code: $0)?.colorHex }
                 ?? model.classes.colorHex(calendarTitle: draft.calendarTitle))
    }

    @ViewBuilder private func group<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) { content() }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 8).fill(Ink.surface2.opacity(0.6)))
    }

    /// Apple behaviour: whatever was edited is saved when the editor closes.
    private func commit() {
        guard !deleted, !readOnly, draft != original || draft.isNew else { return }
        do {
            try model.classes.save(draft)
        } catch {
            model.lastError = "Couldn't save to Apple Calendar: \(error.localizedDescription)"
        }
        Task { await model.reloadClasses() }
    }

    private func delete() {
        guard let id = draft.id else { return }
        do {
            try model.classes.delete(id: id)
            deleted = true
            model.eventDraft = nil
            Task { await model.reloadClasses() }
        } catch { self.error = error.localizedDescription }
    }
}
