import SwiftUI
import UniformTypeIdentifiers
import CalMeCore

/// Settings: one page, four sections, read top to bottom. No second sidebar.
struct SettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                section("Appearance", "paintbrush") { AppearanceSettings() }
                section("General", "gearshape") { GeneralSettings() }
                section("Calendars", "calendar") { CalendarSettings() }
                section("AI apps", "sparkles") { DataSettings(showAI: true) }
                section("Data", "externaldrive") { DataSettings(showAI: false) }
            }
            .padding(.horizontal, 20).padding(.bottom, 24)
            .frame(maxWidth: 680, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func section<C: View>(_ title: String, _ icon: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).font(.body(17, bold: true)).accessibilityAddTraits(.isHeader)
            content()
                .padding(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(Ink.surface))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Ink.line))
        }
    }
}

/// Mode, accent, graded-work colour, background tone and text size. Changes apply at once.
private struct AppearanceSettings: View {
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("accent") private var accent = "blue"
    @AppStorage("accentHex") private var accentHex = ""
    @AppStorage("graded") private var graded = "red"
    @AppStorage("tone") private var tone = "neutral"
    @AppStorage("textSize") private var textSize = "default"
    @AppStorage("themeKey") private var themeKey = 0
    @State private var custom = Color.blue

    var body: some View {
        Form {
            Picker("Mode", selection: $appearance) {
                Text("Match the system").tag("system"); Text("Light").tag("light"); Text("Dark").tag("dark")
            }
            .pickerStyle(.segmented).fixedSize()
            LabeledContent("Accent") {
                HStack(spacing: 4) {
                    ForEach(Theme.accents) { s in swatch(s, selected: accentHex.isEmpty && accent == s.id) { accent = s.id; accentHex = "" } }
                    ColorPicker("Custom accent", selection: $custom, supportsOpacity: false).labelsHidden()
                        .help("Pick any accent colour")
                        .onChange(of: custom) { accentHex = custom.hex }
                }
            }
            LabeledContent("Graded work") {
                HStack(spacing: 4) { ForEach(Theme.gradedColors) { s in swatch(s, selected: graded == s.id) { graded = s.id } } }
            }
            Picker("Background", selection: $tone) {
                ForEach(Theme.toneOrder, id: \.self) { Text(Theme.tones[$0]!.name).tag($0) }
            }
            .pickerStyle(.segmented).fixedSize()
            Picker("Text size", selection: $textSize) {
                ForEach(Theme.sizes, id: \.id) { Text($0.name).tag($0.id) }
            }
            .pickerStyle(.segmented).fixedSize()
            Button("Reset to default") { appearance = "system"; accent = "blue"; accentHex = ""; graded = "red"; tone = "neutral"; textSize = "default" }
                .buttonStyle(.link)
        }
        .padding()
        .onAppear { if !accentHex.isEmpty { custom = Color(hex: accentHex) } }
        .onChange(of: [appearance, accent, accentHex, graded, tone, textSize]) {
            AppModel.applyAppearance()
            Theme.current = Theme.load()
            themeKey += 1
        }
    }

    private func swatch(_ s: Theme.Swatch, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle().fill(Color(light: s.light, dark: s.dark)).frame(width: 18, height: 18)
                .overlay(Circle().strokeBorder(Ink.fg, lineWidth: selected ? 2 : 0).padding(-3))
                .frame(width: 28, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(s.name)
        .accessibilityLabel(s.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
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

private struct CalendarSettings: View {
    @Environment(AppModel.self) private var model
    @State private var enabled: Set<String> = []
    var body: some View {
        Form {
            Text("Events from the ticked calendars show in CalMe. Events you add or move in CalMe are saved to Apple Calendar.").font(.callout).foregroundStyle(.secondary)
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
    var showAI = false
    @State private var importing = false
    @State private var exporting = false
    @State private var confirmDelete = false
    @State private var message = ""
    @State private var exportDoc = JSONDoc(data: Data())

    var body: some View {
        Form {
            if showAI { Section("Connect your AI apps") {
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
            } } else { Section("Bring things in") {
                Button("Load the Fall 2026 sample term") {
                    do { try SeedImporter.importBundledSeed(into: model.store); model.changed(); message = "Loaded the Fall 2026 term map." }
                    catch { message = "The sample term couldn't load: \(error.localizedDescription)" }
                }
                .disabled(model.store.terms().contains { $0.name == "Fall 2026" })
                Text("A full University of Waterloo term with five courses, every lecture topic and graded item. Useful to see how CalMe works.")
                    .font(.callout).foregroundStyle(.secondary)
                Button("Import Notion export…") { importing = true }
                Text("In Notion: ••• › Export › Markdown & CSV, include subpages. Pick the .zip or its folder. Safe to run again.")
                    .font(.callout).foregroundStyle(.secondary)
                Button("Convert all-day course events to tasks", action: convertAllDay)
                Text("Turns all-day calendar events that start with a course code (like \"CS135 A09 Q1,2\") into tickable tasks.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Section("Your data") {
                Button("Export JSON…") {
                    exportDoc = JSONDoc(data: (try? Exporter.json(store: model.store)) ?? Data())
                    exporting = true
                }
                Button("Delete all data…", role: .destructive) { confirmDelete = true }
            } }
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
