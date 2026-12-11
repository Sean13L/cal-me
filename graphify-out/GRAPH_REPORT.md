# Graph Report - cal-me  (2026-12-08)

## Corpus Check
- 96 files · ~87,171 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 2, .csv 2, .icns 1)

## Summary
- 1577 nodes · 4155 edges · 86 communities (64 shown, 22 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 748 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `afc835b7`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .run
- .tools
- Pages.swift
- .format
- Design System: CalMe
- DateTimeFields.swift
- Lane
- Ink
- Lane
- d
- .parse
- RemindersSync
- Review Focus
- AppRelease
- PlannerStore
- LanePalette
- .load
- CalMeCore
- Color
- RowDrop
- BlockView
- .detect
- AppModel
- ItemKind
- .importExport
- CLIProvider
- Sendable
- PlannerStore
- .respond
- .apply
- Product
- Item
- Page
- JSONDoc
- FinalReviewTests
- .add
- AddWithDetails
- .moved
- .content
- CGFloat
- emptyStore
- BoardBlock
- CalMeApp
- Theme.swift
- Kind
- String
- PlannerStore
- EventDraft
- View
- RowPressStyle
- CalEvent
- View
- Main window (Week board with a fold-away desk rail)
- Calculus 1 for Honours Mathematics
- SettingsView.swift
- Package.swift
- bundle.sh
- CalMe design spec (2026-11-29)
- SwiftData
- AIImportPanel
- RowPressStyle
- ev
- Marks
- ReviewPage
- .body
- CalEvent
- d
- .blocks
- DateInterval
- .body
- HourGrid.swift
- draw
- .changed
- BoardBlock
- AIPanel.swift
- WodayTests
- .step
- ClassKind
- .body
- SocketHost.swift
- GridDrop
- MonthCell
- AIPanel
- Scope
- Scope
- RailCard

## God Nodes (most connected - your core abstractions)
1. `AppModel` - 165 edges
2. `Item` - 116 edges
3. `d()` - 85 edges
4. `emptyStore()` - 60 edges
5. `CalMeCore` - 53 edges
6. `CalEvent` - 45 edges
7. `addItem()` - 42 edges
8. `Ink` - 41 edges
9. `Lane` - 41 edges
10. `BlockView` - 34 edges

## Surprising Connections (you probably didn't know these)
- `Task 14: AI panel and providers` --references--> `CLIProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/CLIProvider.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `AppModel`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AppModel.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `Ink`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Theme.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `CheckRow`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Views/Components.swift
- `Task 10: Today, Month, Term views, course page, inspector, inbox` --references--> `HourGrid`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Views/HourGrid.swift

## Import Cycles
- None detected.

## Communities (86 total, 22 thin omitted)

### Community 0 - ".run"
Cohesion: 0.07
Nodes (20): Task 13: MCP handler, socket host, `calme-mcp` relay, SocketHost, .path, Args, AssistantTools, JSON, ProposedChange, ToolError (+12 more)

### Community 1 - ".tools"
Cohesion: 0.20
Nodes (4): args(), AssistantToolsTests, FakeClasses, object()

### Community 2 - "Pages.swift"
Cohesion: 0.21
Nodes (6): OptionalListDrop, TaskGroup, .adopt, .body, .laterDay, TasksPage

### Community 3 - ".format"
Cohesion: 0.13
Nodes (11): CheckRow, .body, BlockTimePicker, .body, .body, .body, .body, MenuBarPanel (+3 more)

### Community 4 - "Design System: CalMe"
Cohesion: 0.06
Nodes (31): Buttons (InkButtonStyle), Checklist rows (CheckRow + InkCheckboxStyle), Clickable rows, cards and pills (RowPressStyle + hoverHighlight), Colors, Components, Contrast (computed, WCAG 2), Course Lanes, Day columns (DayColumn) (+23 more)

### Community 5 - "DateTimeFields.swift"
Cohesion: 0.17
Nodes (17): PillPressStyle, DayField, .body, DayPopover, .body, DueFields, .body, .cal (+9 more)

### Community 6 - "Lane"
Cohesion: 0.14
Nodes (12): Habit, Note, PlannerStore, .cal, SearchHit, habit, .id, item (+4 more)

### Community 7 - "Ink"
Cohesion: 0.14
Nodes (16): Ink, .accent, .amber, .amberSoft, .blue, .green, .ground, .line (+8 more)

### Community 8 - "Lane"
Cohesion: 0.21
Nodes (10): ColourBox, .body, ColourSwatches, CoursePage, LaneEditor, MaterialsCard, .body, FolderFilter (+2 more)

### Community 9 - "d"
Cohesion: 0.14
Nodes (6): require(), defaultLanesCreatedOnce(), ExporterTests, NotionImportTests, seededStore(), SeedTests

### Community 10 - ".parse"
Cohesion: 0.12
Nodes (4): PlannerStore, QuickAddParser, QuickAddResult, QuickAddParserTests

### Community 11 - "RemindersSync"
Cohesion: 0.13
Nodes (4): RemindersSync, .enabled, .lastSync, .linked

### Community 12 - "Review Focus"
Cohesion: 0.21
Nodes (7): Task 4: Store and term-map seed, ItemDTO, LaneDTO, SectionDTO, Seed, SeedImporter, TermDTO

### Community 13 - "AppRelease"
Cohesion: 0.18
Nodes (3): AppRelease, UpdateCheck, UpdateCheckTests

### Community 14 - "PlannerStore"
Cohesion: 0.17
Nodes (4): Task 12: Assistant tools, FreeTime, PlannerStore, .cal

### Community 16 - ".load"
Cohesion: 0.24
Nodes (3): .efforts, CodexModels, CodexModelsTests

### Community 17 - "CalMeCore"
Cohesion: 0.16
Nodes (5): CalMeCore, Foundation, FoundationModels, Testing, UndoTests

### Community 18 - "Color"
Cohesion: 0.16
Nodes (10): Color, .hex, SurfaceBackground, CheckBox, .body, InkCheckboxStyle, LinkHeading, .body (+2 more)

### Community 19 - "RowDrop"
Cohesion: 0.13
Nodes (5): InsertLine, .body, ListDrop, ReorderDrop, RowDrop

### Community 20 - "BlockView"
Cohesion: 0.21
Nodes (8): BlockView, .body, .dayDelta, .editable, .moveGesture, .placed, .selected, .textColor

### Community 21 - ".detect"
Cohesion: 0.24
Nodes (3): CourseDetector, DetectedCourse, CourseImportTests

### Community 22 - "AppModel"
Cohesion: 0.07
Nodes (22): AppModel, .appVersion, .inspecting, .openCourse, .page, .picked, .selectedTab, .sidebarHidden (+14 more)

### Community 23 - "ItemKind"
Cohesion: 0.22
Nodes (9): ItemKind, assignment, `final`, .isGraded, midterm, quiz, section, task (+1 more)

### Community 24 - ".importExport"
Cohesion: 0.07
Nodes (17): CryptoKit, Review Focus, Task 11: Quick add, shortcuts, settings, import, export, delete, Task 15: Finish: states, light variant, accessibility, review, DESIGN.md, Task 2: Models and term math, Task 3: Course codes, class events, dedupe, Task 5: Planner queries and rollover, Task 6: Quick-add parser (+9 more)

### Community 25 - "CLIProvider"
Cohesion: 0.20
Nodes (8): CLIProvider, .environment, .name, .relayPath, Status, AIProviders, ModelChoice, .body

### Community 26 - "Sendable"
Cohesion: 0.24
Nodes (10): Kind, calendarBlock, classSession, graded, placed, Model, Assessment, ImportedCourse (+2 more)

### Community 28 - ".respond"
Cohesion: 0.08
Nodes (11): Task 14: AI panel and providers, AppleIntelligenceProvider, .isAvailable, CalMeTool, ClaudeStream, CLIArgs, Event, error (+3 more)

### Community 29 - ".apply"
Cohesion: 0.20
Nodes (6): CourseLink, .stored, ImportError, .errorDescription, noJSON, SyllabusImport

### Community 30 - "Product"
Cohesion: 0.15
Nodes (12): Accessibility & Inclusion, Brand Commitments, Capabilities and Constraints, Evidence on Hand, Operating Context, Platform, Positioning, Product (+4 more)

### Community 31 - "Item"
Cohesion: 0.10
Nodes (12): ItemLine, .body, .menu, .body, .body, TermLine, .body, .body (+4 more)

### Community 32 - "Page"
Cohesion: 0.12
Nodes (16): Page, assistant, calendar, courses, .destinations, folder, .icon, .id (+8 more)

### Community 35 - ".add"
Cohesion: 0.31
Nodes (4): TermCell, TermView, TermWeekRow, .body

### Community 36 - "AddWithDetails"
Cohesion: 0.19
Nodes (4): AddWithDetails, .body, ItemInspector, QuickDetails

### Community 37 - ".moved"
Cohesion: 0.14
Nodes (6): .preview, DragMath, Edge, bottom, top, DragMathTests

### Community 38 - ".content"
Cohesion: 0.09
Nodes (19): AllDayCell, CalendarDays, .body, .colWidth, .content, DayGrid, DayHeading, DaySnap (+11 more)

### Community 39 - "CGFloat"
Cohesion: 0.16
Nodes (4): Font, HoverHighlight, PanelTransition, View

### Community 42 - "CalMeApp"
Cohesion: 0.18
Nodes (6): CalMe Implementation Plan, Global Constraints, Task 1: Package skeleton, app bundle, fonts, CalMeApp, CalMeCore, versionIsSet()

### Community 43 - "Theme.swift"
Cohesion: 0.23
Nodes (6): BehindWindowBlur, Haptics, Motion, SidebarMaterial, WhiteboardBackground, .body

### Community 44 - "Kind"
Cohesion: 0.14
Nodes (13): Kind, claude, codex, .effort, gemini, .hasTools, .id, .install (+5 more)

### Community 45 - "String"
Cohesion: 0.15
Nodes (12): .term, GradeBar, .body, .body, GradePart, .allBlocks, makeContainer(), Term (+4 more)

### Community 46 - "PlannerStore"
Cohesion: 0.16
Nodes (4): MonthStats, .habitRate, PlannerStore, .cal

### Community 47 - "EventDraft"
Cohesion: 0.06
Nodes (17): CalendarSource, .defaultCalendarTitle, .enabledTitles, .store, AddKind, assessment, section, todo (+9 more)

### Community 48 - "View"
Cohesion: 0.21
Nodes (12): PDFKit, .body, TrashPage, UpcomingPage, .body, CoursesPage, HabitStrip, HabitTile (+4 more)

### Community 49 - "RowPressStyle"
Cohesion: 0.33
Nodes (4): DaySummary, .body, .greeting, EveningReview

### Community 50 - "CalEvent"
Cohesion: 0.11
Nodes (15): Tab, day, .id, month, week, Command, CommandPalette, .body (+7 more)

### Community 54 - "SettingsView.swift"
Cohesion: 0.24
Nodes (8): AIAppsSettings, .body, CalendarSettings, GeneralSettings, .body, SettingsView, .body, UniformTypeIdentifiers

### Community 57 - "CalMe design spec (2026-11-29)"
Cohesion: 0.22
Nodes (8): Approaches considered, CalMe design spec (2026-11-29), Constraints, Data model (from the plan, updated), Decided after plan approval, Goals, non-goals and anti-goals, Intent, Left to the builder

### Community 60 - "RowPressStyle"
Cohesion: 0.12
Nodes (25): Task 9: Main window shell, week board, desk rail, .proposals, ButtonStyle, .row, RowPressStyle, FoldStyle, InkButtonStyle, PopoverCard (+17 more)

### Community 61 - "ev"
Cohesion: 0.26
Nodes (4): Task 8: Theme and calendar source (app), EventDeduper, CalEventTests, ev()

### Community 62 - "Marks"
Cohesion: 0.27
Nodes (5): .eventDraft, .selectedEventID, Flag, Marks, MarksTests

### Community 64 - ".body"
Cohesion: 0.31
Nodes (8): .fill, HourGrid, .background, .body, .dayEnd, .dayStart, NewEventBlock, .body

### Community 65 - "CalEvent"
Cohesion: 0.23
Nodes (4): CalEvent, .classKind, .component, .displayTitle

### Community 66 - "d"
Cohesion: 0.12
Nodes (8): addItem(), emptyStore(), FreeStartTests, GradedSeparationTests, PlannerQueriesTests, SubtaskOrderTests, PlanningTests, d()

### Community 67 - ".blocks"
Cohesion: 0.20
Nodes (3): AllDayRowTests, BoardLayoutTests, ev()

### Community 68 - "DateInterval"
Cohesion: 0.26
Nodes (5): DateInterval, Access, denied, granted, unknown

### Community 69 - ".body"
Cohesion: 0.27
Nodes (3): DataSettings, .body, Exporter

### Community 70 - "HourGrid.swift"
Cohesion: 0.20
Nodes (5): DraftGate, .body, HourGutter, .body, HourLines

### Community 71 - "draw"
Cohesion: 0.14
Nodes (4): AppKit, EventKit, draw(), Synchronization

### Community 72 - ".changed"
Cohesion: 0.11
Nodes (13): .palette, InlineAdd, .body, .body, .body, .body, .body, NoteEditor (+5 more)

### Community 73 - "BoardBlock"
Cohesion: 0.28
Nodes (4): .eventID, .task, BoardBlock, BoardLayout

### Community 77 - "ClassKind"
Cohesion: 0.29
Nodes (7): ClassKind, lab, lecture, other, otherClass, seminar, tutorial

### Community 83 - "Scope"
Cohesion: 0.40
Nodes (5): Scope, day, month, someday, week

### Community 84 - "Scope"
Cohesion: 0.12
Nodes (15): Repeat, daily, monthly, never, weekly, yearly, LaneKind, club (+7 more)

### Community 91 - "RailCard"
Cohesion: 0.13
Nodes (8): ThemedRoot, .body, MainWindow, .darkGlass, .lightGlass, TopBar, .lightGlass, SwiftUI

## Knowledge Gaps
- **154 isolated node(s):** `PackageDescription`, `FoundationModels`, `.isAvailable`, `claude`, `codex` (+149 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 387 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **22 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppModel` connect `AppModel` to `.run`, `Pages.swift`, `.format`, `Lane`, `Lane`, `RemindersSync`, `AppRelease`, `LanePalette`, `CalMeCore`, `RowDrop`, `BlockView`, `CLIProvider`, `Sendable`, `.respond`, `Item`, `Page`, `AddWithDetails`, `.content`, `CalMeApp`, `String`, `EventDraft`, `View`, `CalEvent`, `SwiftData`, `RowPressStyle`, `Marks`, `ReviewPage`, `.body`, `CalEvent`, `DateInterval`, `.body`, `.changed`, `BoardBlock`, `.step`?**
  _High betweenness centrality (0.273) - this node is a cross-community bridge._
- **Are the 71 inferred relationships involving `AppModel` (e.g. with `Task 9: Main window shell, week board, desk rail` and `.proposals`) actually correct?**
  _`AppModel` has 71 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `FoundationModels`, `.isAvailable` to the rest of the system?**
  _154 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `.run` be split into smaller, more focused modules?**
  _Cohesion score 0.07108478341355054 - nodes in this community are weakly interconnected._
- **Why does `Item` connect `Item` to `.run`, `Pages.swift`, `.format`, `DateTimeFields.swift`, `Lane`, `Lane`, `.parse`, `RemindersSync`, `Review Focus`, `PlannerStore`, `RowDrop`, `BlockView`, `AppModel`, `ItemKind`, `.importExport`, `PlannerStore`, `.apply`, `AddWithDetails`, `BoardBlock`, `String`, `PlannerStore`, `EventDraft`, `RowPressStyle`, `CalEvent`, `View`, `CalMe design spec (2026-11-29)`, `RowPressStyle`, `.body`, `d`, `.blocks`, `.changed`, `BoardBlock`, `Scope`, `Scope`?**
  _High betweenness centrality (0.147) - this node is a cross-community bridge._
- **Are the 20 inferred relationships involving `Item` (e.g. with `Data model (from the plan, updated)` and `.syncBlocks()`) actually correct?**
  _`Item` has 20 INFERRED edges - model-reasoned connections that need verification._
- **Should `.format` be split into smaller, more focused modules?**
  _Cohesion score 0.13446969696969696 - nodes in this community are weakly interconnected._