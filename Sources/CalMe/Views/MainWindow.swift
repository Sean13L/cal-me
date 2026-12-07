import SwiftUI
import CalMeCore

/// Toolbar, the period header, the selected view, and the side panel.
struct MainWindow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.undoManager) private var undoManager
    @State private var clearedLaunchFocus = false
    @AppStorage("glass") private var glass = false
    @Environment(\.colorScheme) private var scheme
    /// Light mode with glass: floating panes over the desktop. Dark mode keeps the first look (glass cards, glass bar).
    private var lightGlass: Bool { glass && scheme != .dark }
    private var darkGlass: Bool { glass && scheme == .dark }

    var body: some View {
        VStack(spacing: 0) {
            TopBar()
            HStack(alignment: .top, spacing: 0) {
                // Always present; only its width animates. Inserting and removing it with a transition let a quick
                // double-click put two sidebars side by side, widening the window's content and shifting everything left.
                Sidebar().equatable().glassPane(lightGlass)
                    .frame(width: 220) // its content keeps its size and is clipped, not re-laid out, as it slides
                    .frame(width: model.sidebarHidden ? 0 : 220, alignment: .trailing)
                    .clipped()
                    .opacity(model.sidebarHidden ? 0 : 1)
                    .allowsHitTesting(!model.sidebarHidden)
                    .accessibilityHidden(model.sidebarHidden)
                VStack(spacing: 0) {
                    if ![.folder, .assistant].contains(model.page) { PeriodHeader() }
                    if let err = model.lastError {
                        HStack {
                            Text(err).font(.body(12)).foregroundStyle(Ink.red)
                            Spacer()
                            Button("Dismiss") { model.lastError = nil }.buttonStyle(.borderless)
                        }
                        .padding(.horizontal, 20).padding(.bottom, 6)
                    }
                    if let update = model.availableUpdate {
                        HStack(spacing: 10) {
                            Image(systemName: "arrow.down.circle.fill").foregroundStyle(Ink.accent).accessibilityHidden(true)
                            Text("CalMe \(update.version) is available. You have \(AppModel.appVersion ?? "an older version").").font(.body(12))
                            Spacer()
                            // Opens the release page; replacing the app is up to the user (no Sparkle: no third-party dependencies).
                            Button("Download") { NSWorkspace.shared.open(update.url); model.availableUpdate = nil }.buttonStyle(InkButtonStyle())
                            Button("Skip This Version") {
                                UserDefaults.standard.set(update.version, forKey: "skippedVersion"); model.availableUpdate = nil
                            }.buttonStyle(.borderless)
                            Button("Later") { model.availableUpdate = nil }.buttonStyle(.borderless)
                        }
                        .padding(.horizontal, 20).padding(.bottom, 6)
                    } else if let note = model.updateNote {
                        HStack {
                            Text(note).font(.body(12)).foregroundStyle(Ink.muted)
                            Spacer()
                            Button("Dismiss") { model.updateNote = nil }.buttonStyle(.borderless)
                        }
                        .padding(.horizontal, 20).padding(.bottom, 6)
                    }
                    Group {
                        switch model.page {
                        case .today: TodayPage()
                        case .calendar:
                            switch model.selectedTab {
                            case .week: WeekCalendarView()
                            case .day: CalendarDays(visible: 1)
                            case .month: MonthView().padding(.horizontal, 20)
                            }
                        case .term: TermView().padding(.horizontal, 20)
                        case .tasks: TasksPage()
                        case .notes: NotesPage()
                        case .folder:
                            if let lane = model.openCourse { CoursePage(lane: lane).id(lane.id) } else { TodayPage() }
                        case .courses: CoursesPage()
                        case .assistant: AIPanel().frame(maxWidth: 820).frame(maxWidth: .infinity, alignment: .leading)
                        case .settings: SettingsView()
                        case .upcoming: UpcomingPage()
                        case .review: ReviewPage()
                        case .trash: TrashPage()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                // With glass, the content sits on its own rounded panel so it reads over the desktop:
                // solid in light mode, darker glass in dark mode. Glass goes in the background so it doesn't
                // also apply its foreground effects to the events and text on top.
                .background {
                    let panel = RoundedRectangle(cornerRadius: 16)
                    if lightGlass { panel.fill(Ink.ground) }
                    if darkGlass { Color.clear.glassEffect(.regular.tint(Ink.frontGlassTint), in: panel) }
                }
                .clipShape(RoundedRectangle(cornerRadius: glass ? 16 : 0))
                .padding(.vertical, glass ? 8 : 0)
                .padding(.leading, darkGlass ? 8 : 0) // light mode's sidebar pane already leaves this gap
                if model.page == .calendar {
                    let folded = model.railFolded
                    Rail().equatable().padding(.horizontal, 12)
                        .background { if !glass { Ink.surface } }
                        .overlay(alignment: .leading) { if !glass { Rectangle().fill(Ink.line).frame(width: 1) } }
                        .glassPane(glass)
                        .frame(width: 340)
                        .frame(width: folded ? 0 : 340, alignment: .leading) // same: width animates, never two copies
                        .clipped()
                        .opacity(folded ? 0 : 1)
                        .allowsHitTesting(!folded)
                        .accessibilityHidden(folded)
                }
            }
        }
        .ignoresSafeArea(.container, edges: .top) // the toolbar shares the window buttons' row
        .background(WhiteboardBackground())
        .foregroundStyle(Ink.fg)
        .tint(Ink.accent)
        // Springs, so a second ⌃⌘S mid-slide reverses from where the sidebar is, not from the end.
        .animation(Motion.or(Motion.standard, reduce: reduceMotion), value: model.railFolded)
        .animation(Motion.or(Motion.standard, reduce: reduceMotion), value: model.sidebarHidden)
        .task(id: model.anchorDate) { await model.reloadClasses() }
        .onChange(of: model.anchorDate) { model.selectedDay = model.anchorDate }
        .inspector(isPresented: Binding(get: { model.inspecting != nil }, set: { if !$0 { model.inspecting = nil } })) {
            if let item = model.inspecting { ItemInspector(item: item).inspectorColumnWidth(min: 320, ideal: 360) }
        }
        // ⌘K is used many times a day, so it appears and disappears instantly (no sheet drop-down).
        .overlay(alignment: .top) {
            if model.showingPalette {
                ZStack(alignment: .top) {
                    Color.black.opacity(0.15).ignoresSafeArea().onTapGesture { model.showingPalette = false }
                    CommandPalette()
                        .frame(width: 620, height: 440)
                        .surface(12)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Ink.line))
                        .shadow(color: .black.opacity(0.25), radius: 24, y: 10)
                        .padding(.top, 80)
                        .onExitCommand { model.showingPalette = false }
                }
                .transaction { $0.disablesAnimations = true }
            }
        }
        // Every change on the main context (clicks, adds, AI applies) is undoable with ⌘Z.
        .onAppear { model.store.context.undoManager = undoManager }
        // An undone or redone move is saved and its Apple Calendar copy follows, as after any other change.
        .onReceive(NotificationCenter.default.publisher(for: .NSUndoManagerDidUndoChange, object: undoManager)) { _ in model.changed() }
        .onReceive(NotificationCenter.default.publisher(for: .NSUndoManagerDidRedoChange, object: undoManager)) { _ in model.changed() }
        // macOS focuses the window's first text field when the window first becomes key (the sidebar's "Add course"),
        // which may be later than launch if CalMe opened behind another app. Clear it that first time only, so
        // switching apps never drops a half-typed line.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
            guard !clearedLaunchFocus, let window = note.object as? NSWindow else { return }
            clearedLaunchFocus = true
            DispatchQueue.main.async { window.makeFirstResponder(nil) }
        }
        .onDeleteCommand { model.deleteSelection() }
    }
}
