import SwiftUI
import UniformTypeIdentifiers
import CalMeCore

struct SettingsView: View {
    enum Section: String, CaseIterable, Identifiable {
        case general = "General", term = "Term", lanes = "Courses & lanes", calendars = "Calendars", data = "Data & AI apps"
        var id: Self { self }
        var icon: String {
            switch self { case .general: "gearshape"; case .term: "graduationcap"; case .lanes: "square.stack"; case .calendars: "calendar"; case .data: "externaldrive" }
        }
    }
    @State private var section = Section.general

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Settings").font(.title(18)).padding(.horizontal, 10).padding(.bottom, 8)
                ForEach(Section.allCases) { s in
                    Button { section = s } label: {
                        Label(s.rawValue, systemImage: s.icon).frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 6).fill(section == s ? Ink.accent.opacity(0.18) : .clear))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(14)
            .frame(width: 200)
            .background(Ink.surface2.opacity(0.4))
            Divider()
            ScrollView {
                Group {
                    switch section {
                    case .general: GeneralSettings()
                    case .term: TermSettings()
                    case .lanes: LaneSettings()
                    case .calendars: CalendarSettings()
                    case .data: DataSettings()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .frame(width: 780, height: 520)
    }
}

private struct GeneralSettings: View {
    @AppStorage("dayStart") private var dayStart = 8
    @AppStorage("dayEnd") private var dayEnd = 21
    @AppStorage("autoMove") private var autoMove = false
    var body: some View {
        Form {
            Stepper("Day starts at \(dayStart):00", value: $dayStart, in: 5...12)
            Stepper("Day ends at \(dayEnd):00", value: $dayEnd, in: 15...24)
            Toggle("Move unfinished tasks to today by themselves", isOn: $autoMove)
            Text("When this is off, a \"From yesterday\" card asks first. Two hours before your day ends, a \"Still on your plate\" card offers to move what's left to tomorrow.")
                .font(.callout).foregroundStyle(.secondary)
        }
        .padding()
    }
}

private struct TermSettings: View {
    @Environment(AppModel.self) private var model
    @State private var confirmNew = false
    var body: some View {
        Form {
            if let term = model.term {
                @Bindable var term = term
                TextField("Name", text: $term.name)
                DatePicker("Week 0 starts (a Sunday)", selection: $term.start, displayedComponents: .date)
                Stepper("Reading week: week \(term.readingWeek)", value: $term.readingWeek, in: 0...20)
                Stepper("Exam week: week \(term.examWeek)", value: $term.examWeek, in: 1...20)
            }
            Button("Start a new term…") { confirmNew = true }
            Text("The current term is archived (still browsable) and an empty one starts. Add its courses under Lanes.")
                .font(.callout).foregroundStyle(.secondary)
        }
        .padding()
        .onDisappear { model.changed() }
        .confirmationDialog("Start a new term?", isPresented: $confirmNew) {
            Button("Archive this term and start a new one") {
                model.term?.archived = true
                let next = model.store.weekInterval(of: Date()).end
                model.store.context.insert(Term(name: "New term", start: next, readingWeek: 6, examWeek: 13))
                model.changed()
            }
        }
    }
}

private struct LaneSettings: View {
    @Environment(AppModel.self) private var model
    @State private var newCode = ""
    @State private var newKind = LaneKind.course
    static let palette = ["#F2A65A", "#B79CFF", "#5FD4C8", "#D9B48A", "#F48FB8", "#A9B4C9", "#B8C4D6", "#C9A98F", "#E6D47A", "#9CC5F0"]

    var body: some View {
        let _ = model.revision
        let lanes = model.store.allLanes().filter { $0.kind != .course || $0.term == model.term }
            .sorted { ($0.kind.rawValue, $0.code) < ($1.kind.rawValue, $1.code) }
        Form {
            ForEach(lanes) { lane in
                @Bindable var lane = lane
                HStack {
                    Menu {
                        ForEach(Self.palette, id: \.self) { hex in
                            Button { lane.colorHex = hex; model.changed() } label: { Label(hex, systemImage: "circle.fill") }
                        }
                    } label: { Circle().fill(Color(hex: lane.colorHex)).frame(width: 14, height: 14) }
                    .menuStyle(.borderlessButton).fixedSize().accessibilityLabel("Colour for \(lane.code)")
                    TextField("Code", text: $lane.code).frame(width: 120)
                    TextField("Name", text: $lane.name)
                    Text(lane.kind.rawValue).foregroundStyle(.secondary)
                }
            }
            HStack {
                Picker("New", selection: $newKind) { ForEach(LaneKind.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                    .fixedSize()
                TextField("Code, like MATH 136 or wat.ai", text: $newCode)
                Button("Add") {
                    let code = CourseCode.normalize(newCode) ?? newCode.trimmingCharacters(in: .whitespaces)
                    guard !code.isEmpty else { return }
                    let lane = Lane(kind: newKind, code: code, name: code, colorHex: Self.palette[lanes.count % Self.palette.count])
                    model.store.insert(lane)
                    if newKind == .course { lane.term = model.term }
                    newCode = ""
                    model.changed()
                }
            }
        }
        .padding()
        .onDisappear { model.changed() }
    }
}

private struct CalendarSettings: View {
    @Environment(AppModel.self) private var model
    @State private var enabled: Set<String> = []
    var body: some View {
        Form {
            Text("CalMe only reads these calendars. It never changes them.").font(.callout).foregroundStyle(.secondary)
            ForEach(model.classes.calendarTitles(), id: \.self) { title in
                Toggle(title, isOn: Binding(
                    get: { enabled.contains(title) },
                    set: { on in
                        if on { enabled.insert(title) } else { enabled.remove(title) }
                        UserDefaults.standard.set(Array(enabled), forKey: "calendars")
                        Task { await model.reloadClasses() }
                    }))
            }
        }
        .padding()
        .onAppear { enabled = model.classes.enabledTitles }
    }
}

private struct DataSettings: View {
    @Environment(AppModel.self) private var model
    @State private var importing = false
    @State private var exporting = false
    @State private var confirmDelete = false
    @State private var message = ""
    @State private var exportDoc = JSONDoc(data: Data())

    var body: some View {
        Form {
            Section("Bring things in") {
                Button("Import Notion export…") { importing = true }
                Text("In Notion: ••• › Export › Markdown & CSV, include subpages. Pick the .zip or its folder. Safe to run again.")
                    .font(.callout).foregroundStyle(.secondary)
                Button("Convert all-day course events to tasks", action: convertAllDay)
                Text("Turns all-day calendar events that start with a course code (like \"CS135 A09 Q1,2\") into tickable tasks.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Section("Connect your AI apps") {
                if let error = model.mcpError {
                    Text("AI apps can't connect right now: \(error)").foregroundStyle(.red)
                }
                Text("CalMe must be open. These apps then read your planner and can make changes; each asks you before using a CalMe tool.")
                    .font(.callout).foregroundStyle(.secondary)
                copyRow("Claude Code", "claude mcp add calme -- \"\(CLIProvider.relayPath)\"")
                copyRow("Codex", "codex mcp add calme -- \"\(CLIProvider.relayPath)\"")
                copyRow("Claude app", "\"calme\": { \"command\": \"\(CLIProvider.relayPath)\" }")
                Text("For the Claude app, add that line under \"mcpServers\" in Settings › Developer › Edit Config. ChatGPT can use it too if your version supports local MCP servers.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Section("Your data") {
                Button("Export JSON…") {
                    exportDoc = JSONDoc(data: (try? Exporter.json(store: model.store)) ?? Data())
                    exporting = true
                }
                Button("Delete all data…", role: .destructive) { confirmDelete = true }
            }
            if !message.isEmpty { Text(message).font(.callout) }
        }
        .padding()
        .fileImporter(isPresented: $importing, allowedContentTypes: [.zip, .folder]) { result in
            guard case .success(let url) = result else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let folder = url.pathExtension == "zip" ? try NotionImporter.unzip(url) : url
                let r = try NotionImporter.importExport(folder: folder, into: model.store)
                model.changed()
                message = "Imported from Notion: \(r.created) new, \(r.updated) updated, \(r.skipped) skipped."
            } catch {
                message = "That export couldn't be read: \(error.localizedDescription). Try exporting again as Markdown & CSV."
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDoc, contentType: .json, defaultFilename: "CalMe export") { result in
            if case .failure(let error) = result { message = "Export failed: \(error.localizedDescription)" }
        }
        .confirmationDialog("Delete all CalMe data?", isPresented: $confirmDelete) {
            Button("Delete everything", role: .destructive) {
                do {
                    // Close anything still showing a record before it disappears.
                    model.inspecting = nil
                    model.openCourse = nil
                    model.pendingProposals.removeAll()
                    try Exporter.deleteAll(store: model.store)
                    model.changed()
                    message = "All data deleted. Your calendars and Notion are untouched."
                } catch { message = "Delete failed: \(error.localizedDescription)" }
            }
        } message: {
            Text("Every term, course, task, tick and note in CalMe is removed. This cannot be undone. Export first if you might want it back.")
        }
    }

    private func copyRow(_ label: String, _ text: String) -> some View {
        HStack {
            Text(label).frame(width: 90, alignment: .leading)
            Text(text).font(.system(.caption, design: .monospaced)).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
            Spacer()
            Button("Copy") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                message = "Copied the \(label) setup."
            }
        }
    }

    private func convertAllDay() {
        Task {
            let now = Date()
            let range = DateInterval(start: now.addingTimeInterval(-14 * 86_400), end: now.addingTimeInterval(60 * 86_400))
            let events = await model.classes.events(in: range)
            let lanes = Set(model.store.allLanes().map(\.code))
            var count = 0
            for event in events where event.isAllDay {
                guard let task = AllDayConverter.tasks(from: [event], knownLanes: lanes).first else { continue }
                model.store.addTask(task, externalId: "allday:\(event.id)")
                count += 1
            }
            model.changed()
            message = count == 0 ? "No all-day course events found in the last two weeks or next two months." : "Converted \(count) all-day events into tasks."
        }
    }
}

struct JSONDoc: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
