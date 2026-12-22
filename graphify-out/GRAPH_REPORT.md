# Graph Report - cal-me  (2026-12-22)

## Corpus Check
- 97 files · ~88,911 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: (none) 2, .csv 2, .plist 1)

## Summary
- 1583 nodes · 4173 edges · 81 communities (63 shown, 18 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 752 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f7b09d68`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .run
- .tools
- Pages.swift
- CalEvent
- Design System: CalMe
- DateTimeFields.swift
- Lane
- Ink
- Lane
- MCPHandler
- .parse
- RemindersSync
- Review Focus
- AppRelease
- Item
- LanePalette
- .load
- CalMeCore
- EventDraft
- AssistantTools
- BlockView
- .detect
- AppModel
- .deleteSelection
- .importExport
- TermCalendar
- Sendable
- emptyStore
- .respond
- .apply
- Product
- CalendarSource
- Page
- SocketHost
- MainWindow
- .add
- AddWithDetails
- .moved
- .content
- InlineAdd
- emptyStore
- BoardBlock
- .body
- .format
- Kind
- CLIProvider
- RowPressStyle
- ToolError
- View
- RowPressStyle
- CalEvent
- GradePart
- Main window (Week board with a fold-away desk rail)
- Calculus 1 for Honours Mathematics
- SettingsView.swift
- Package.swift
- bundle.sh
- ImportError
- Models.swift
- .changed
- ClassKind
- Kind
- Marks
- .reloadClasses
- .body
- AppleIntelligenceProvider.swift
- d
- .blocks
- .menu
- .body
- HourGrid.swift
- draw
- ItemKind
- seededStore
- CalendarSource.swift
- AIPanel.swift
- SocketHost.swift
- GridDrop
- AIPanel
- Scope
- SwiftUI

## God Nodes (most connected - your core abstractions)
1. `AppModel` - 167 edges
2. `Item` - 118 edges
3. `d()` - 84 edges
4. `emptyStore()` - 60 edges
5. `CalMeCore` - 53 edges
6. `CalEvent` - 46 edges
7. `Ink` - 41 edges
8. `Lane` - 41 edges
9. `addItem()` - 41 edges
10. `BlockView` - 33 edges

## Surprising Connections (you probably didn't know these)
- `Task 5: Planner queries and rollover` --references--> `TermCalendar`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMeCore/TermCalendar.swift
- `Task 14: AI panel and providers` --references--> `CLIProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/CLIProvider.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `AppModel`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AppModel.swift
- `Task 1: Package skeleton, app bundle, fonts` --references--> `CalMeApp`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/CalMeApp.swift
- `Task 13: MCP handler, socket host, `calme-mcp` relay` --references--> `SocketHost`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/SocketHost.swift

## Import Cycles
- None detected.

## Communities (81 total, 18 thin omitted)

### Community 1 - ".tools"
Cohesion: 0.25
Nodes (3): args(), AssistantToolsTests, object()

### Community 2 - "Pages.swift"
Cohesion: 0.14
Nodes (13): PDFKit, ItemLine, NoteEditor, NotesPage, .body, OptionalListDrop, SetupSteps, .body (+5 more)

### Community 3 - "CalEvent"
Cohesion: 0.13
Nodes (9): Task 8: Theme and calendar source (app), CalEvent, .classKind, .component, .courseCode, .displayTitle, EventDeduper, CalEventTests (+1 more)

### Community 4 - "Design System: CalMe"
Cohesion: 0.06
Nodes (31): Buttons (InkButtonStyle), Checklist rows (CheckRow + InkCheckboxStyle), Clickable rows, cards and pills (RowPressStyle + hoverHighlight), Colors, Components, Contrast (computed, WCAG 2), Course Lanes, Day columns (DayColumn) (+23 more)

### Community 5 - "DateTimeFields.swift"
Cohesion: 0.15
Nodes (19): PillPressStyle, BlockTimePicker, .body, DayField, .body, DayPopover, .body, DueFields (+11 more)

### Community 6 - "Lane"
Cohesion: 0.13
Nodes (12): Habit, Note, PlannerStore, .cal, SearchHit, habit, .id, item (+4 more)

### Community 7 - "Ink"
Cohesion: 0.07
Nodes (26): BehindWindowBlur, Color, .hex, Font, HoverHighlight, Ink, .accent, .amber (+18 more)

### Community 8 - "Lane"
Cohesion: 0.20
Nodes (12): ColourBox, .body, ColourSwatches, CoursePage, .body, GradeBar, LaneEditor, MaterialsCard (+4 more)

### Community 9 - "MCPHandler"
Cohesion: 0.21
Nodes (4): ToolMode, apply, propose, MCPHandler

### Community 10 - ".parse"
Cohesion: 0.11
Nodes (9): Scope, day, month, someday, week, QuickAddParser, QuickAddResult, FinalReviewTests (+1 more)

### Community 11 - "RemindersSync"
Cohesion: 0.13
Nodes (4): RemindersSync, .enabled, .lastSync, .linked

### Community 12 - "Review Focus"
Cohesion: 0.19
Nodes (7): Task 4: Store and term-map seed, ItemDTO, LaneDTO, SectionDTO, Seed, SeedImporter, TermDTO

### Community 13 - "AppRelease"
Cohesion: 0.17
Nodes (3): AppRelease, UpdateCheck, UpdateCheckTests

### Community 14 - "Item"
Cohesion: 0.05
Nodes (22): Task 10: Today, Month, Term views, course page, inspector, inbox, Task 12: Assistant tools, Approaches considered, CalMe design spec (2026-11-29), Constraints, Data model (from the plan, updated), Decided after plan approval, Goals, non-goals and anti-goals (+14 more)

### Community 16 - ".load"
Cohesion: 0.23
Nodes (4): .efforts, CodexModels, Model, CodexModelsTests

### Community 17 - "CalMeCore"
Cohesion: 0.20
Nodes (3): CalMeCore, Foundation, Testing

### Community 18 - "EventDraft"
Cohesion: 0.10
Nodes (13): AddKind, assessment, section, todo, weekly, EventDraft, .isNew, EventPopover (+5 more)

### Community 19 - "AssistantTools"
Cohesion: 0.20
Nodes (6): AssistantTools, ToolOutcome, proposed, result, ClassProvider, FakeClasses

### Community 20 - "BlockView"
Cohesion: 0.16
Nodes (11): BlockView, .body, .card, .dayDelta, .editable, .fill, .moveGesture, .placed (+3 more)

### Community 21 - ".detect"
Cohesion: 0.21
Nodes (3): CourseDetector, DetectedCourse, CourseImportTests

### Community 22 - "AppModel"
Cohesion: 0.09
Nodes (13): .proposals, AppModel, .appVersion, .inspecting, .openCourse, .page, .picked, .selectedTab (+5 more)

### Community 24 - ".importExport"
Cohesion: 0.07
Nodes (18): CryptoKit, CalMe Implementation Plan, Global Constraints, Review Focus, Task 11: Quick add, shortcuts, settings, import, export, delete, Task 15: Finish: states, light variant, accessibility, review, DESIGN.md, Task 1: Package skeleton, app bundle, fonts, Task 3: Course codes, class events, dedupe (+10 more)

### Community 25 - "TermCalendar"
Cohesion: 0.21
Nodes (3): Task 2: Models and term math, TermCalendar, TermCalendarTests

### Community 26 - "Sendable"
Cohesion: 0.31
Nodes (7): ProposedChange, Assessment, ImportedCourse, Material, Weight, MonthStats, .habitRate

### Community 27 - "emptyStore"
Cohesion: 0.13
Nodes (5): NotionImportTests, emptyStore(), FreeStartTests, SubtaskOrderTests, WodayTests

### Community 28 - ".respond"
Cohesion: 0.07
Nodes (11): Task 14: AI panel and providers, AppleIntelligenceProvider, .isAvailable, CalMeTool, ClaudeStream, CLIArgs, Event, error (+3 more)

### Community 30 - "Product"
Cohesion: 0.15
Nodes (12): Accessibility & Inclusion, Brand Commitments, Capabilities and Constraints, Evidence on Hand, Operating Context, Platform, Positioning, Product (+4 more)

### Community 31 - "CalendarSource"
Cohesion: 0.19
Nodes (4): CalendarSource, .defaultCalendarTitle, .enabledTitles, .store

### Community 32 - "Page"
Cohesion: 0.12
Nodes (16): Page, assistant, calendar, courses, .destinations, folder, .icon, .id (+8 more)

### Community 34 - "MainWindow"
Cohesion: 0.22
Nodes (6): ThemedRoot, .body, MainWindow, .darkGlass, .lightGlass, .railShown

### Community 35 - ".add"
Cohesion: 0.15
Nodes (10): .term, TermCell, .body, TermLine, TermView, .body, TermWeekRow, .body (+2 more)

### Community 36 - "AddWithDetails"
Cohesion: 0.21
Nodes (3): AddWithDetails, ItemInspector, QuickDetails

### Community 37 - ".moved"
Cohesion: 0.14
Nodes (6): .preview, DragMath, Edge, bottom, top, DragMathTests

### Community 38 - ".content"
Cohesion: 0.09
Nodes (19): AllDayCell, CalendarDays, .body, .colWidth, .content, DayGrid, DayHeading, DaySnap (+11 more)

### Community 39 - "InlineAdd"
Cohesion: 0.13
Nodes (12): Motion, InlineAdd, .body, .body, CoursesPage, .body, HabitStrip, .body (+4 more)

### Community 41 - "BoardBlock"
Cohesion: 0.25
Nodes (4): .eventID, BoardBlock, BoardLayout, PlannerStore

### Community 42 - ".body"
Cohesion: 0.28
Nodes (3): CalMeApp, .body, .body

### Community 43 - ".format"
Cohesion: 0.05
Nodes (37): Task 9: Main window shell, week board, desk rail, Haptics, CheckBox, .body, CheckRow, .body, FoldStyle, InkCheckboxStyle (+29 more)

### Community 44 - "Kind"
Cohesion: 0.14
Nodes (13): Kind, claude, codex, .effort, gemini, .hasTools, .id, .install (+5 more)

### Community 45 - "CLIProvider"
Cohesion: 0.18
Nodes (10): CLIProvider, .environment, .name, .relayPath, Status, AIProviders, AIAppsSettings, .body (+2 more)

### Community 46 - "RowPressStyle"
Cohesion: 0.26
Nodes (5): ButtonStyle, .row, RowPressStyle, Sidebar, .body

### Community 47 - "ToolError"
Cohesion: 0.29
Nodes (6): Task 13: MCP handler, socket host, `calme-mcp` relay, ToolError, .errorDescription, invalidArgument, notFound, unknownTool

### Community 48 - "View"
Cohesion: 0.14
Nodes (16): WhiteboardBackground, InkButtonStyle, .body, ReviewPage, .body, TrashPage, .body, UpcomingPage (+8 more)

### Community 49 - "RowPressStyle"
Cohesion: 0.19
Nodes (9): TodayPage, .body, DaySummary, .body, .greeting, EveningReview, .body, TodayDayStrip (+1 more)

### Community 50 - "CalEvent"
Cohesion: 0.11
Nodes (15): Tab, day, .id, month, week, Command, CommandPalette, .body (+7 more)

### Community 51 - "GradePart"
Cohesion: 0.14
Nodes (12): .body, .body, GradePart, .allBlocks, LaneKind, club, course, personal (+4 more)

### Community 54 - "SettingsView.swift"
Cohesion: 0.17
Nodes (8): AppearanceSettings, .body, CalendarSettings, GeneralSettings, .body, SettingsView, .body, UniformTypeIdentifiers

### Community 57 - "ImportError"
Cohesion: 0.29
Nodes (4): ImportError, .errorDescription, noJSON, SyllabusImport

### Community 59 - ".changed"
Cohesion: 0.18
Nodes (5): .palette, .body, .body, .body, .body

### Community 60 - "ClassKind"
Cohesion: 0.29
Nodes (7): ClassKind, lab, lecture, other, otherClass, seminar, tutorial

### Community 61 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, calendarBlock, classSession, graded, placed

### Community 62 - "Marks"
Cohesion: 0.27
Nodes (5): .eventDraft, .selectedEventID, Flag, Marks, MarksTests

### Community 63 - ".reloadClasses"
Cohesion: 0.24
Nodes (4): Access, denied, granted, unknown

### Community 64 - ".body"
Cohesion: 0.36
Nodes (5): HourGrid, .background, .body, .dayEnd, .dayStart

### Community 66 - "d"
Cohesion: 0.12
Nodes (7): AllDayRowTests, addItem(), GradedSeparationTests, PlannerQueriesTests, PlanningTests, d(), UndoTests

### Community 68 - ".menu"
Cohesion: 0.21
Nodes (3): Clip, .menu, .navigation

### Community 69 - ".body"
Cohesion: 0.13
Nodes (5): DataSettings, .body, JSONDoc, .readableContentTypes, Exporter

### Community 70 - "HourGrid.swift"
Cohesion: 0.18
Nodes (6): DraftGate, .body, HourGutter, .body, HourLines, NewEventBlock

### Community 72 - "ItemKind"
Cohesion: 0.22
Nodes (9): ItemKind, assignment, `final`, .isGraded, midterm, quiz, section, task (+1 more)

### Community 75 - "seededStore"
Cohesion: 0.14
Nodes (6): makeContainer(), require(), defaultLanesCreatedOnce(), ExporterTests, seededStore(), SeedTests

### Community 82 - "AIPanel"
Cohesion: 0.19
Nodes (4): AIPanel, .body, AIProvider, AIImportPanel

### Community 84 - "Scope"
Cohesion: 0.18
Nodes (10): Repeat, daily, monthly, never, weekly, yearly, Status, doing (+2 more)

### Community 91 - "SwiftUI"
Cohesion: 0.15
Nodes (4): Observation, MenuBarPanel, Rail, SwiftUI

## Knowledge Gaps
- **155 isolated node(s):** `PackageDescription`, `FoundationModels`, `.isAvailable`, `claude`, `codex` (+150 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 391 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **18 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppModel` connect `AppModel` to `Pages.swift`, `CalEvent`, `DateTimeFields.swift`, `Lane`, `Lane`, `RemindersSync`, `AppRelease`, `Item`, `LanePalette`, `CalMeCore`, `EventDraft`, `AssistantTools`, `BlockView`, `.deleteSelection`, `.importExport`, `Sendable`, `.respond`, `CalendarSource`, `Page`, `SocketHost`, `.add`, `AddWithDetails`, `.content`, `InlineAdd`, `.body`, `.format`, `CLIProvider`, `RowPressStyle`, `View`, `RowPressStyle`, `CalEvent`, `GradePart`, `SettingsView.swift`, `.changed`, `Marks`, `.reloadClasses`, `.body`, `AppleIntelligenceProvider.swift`, `.menu`, `.body`, `SwiftUI`?**
  _High betweenness centrality (0.266) - this node is a cross-community bridge._
- **Are the 70 inferred relationships involving `AppModel` (e.g. with `Task 9: Main window shell, week board, desk rail` and `.proposals`) actually correct?**
  _`AppModel` has 70 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `FoundationModels`, `.isAvailable` to the rest of the system?**
  _155 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Pages.swift` be split into smaller, more focused modules?**
  _Cohesion score 0.13852813852813853 - nodes in this community are weakly interconnected._
- **Why does `Item` connect `Item` to `.run`, `Pages.swift`, `DateTimeFields.swift`, `Lane`, `Lane`, `.parse`, `RemindersSync`, `Review Focus`, `EventDraft`, `BlockView`, `AppModel`, `.importExport`, `.apply`, `CalendarSource`, `MainWindow`, `.add`, `AddWithDetails`, `BoardBlock`, `.format`, `RowPressStyle`, `View`, `RowPressStyle`, `CalEvent`, `GradePart`, `Models.swift`, `.changed`, `.body`, `d`, `.blocks`, `.menu`, `ItemKind`, `Scope`, `SwiftUI`?**
  _High betweenness centrality (0.179) - this node is a cross-community bridge._
- **Are the 20 inferred relationships involving `Item` (e.g. with `Data model (from the plan, updated)` and `.syncBlocks()`) actually correct?**
  _`Item` has 20 INFERRED edges - model-reasoned connections that need verification._
- **Should `CalEvent` be split into smaller, more focused modules?**
  _Cohesion score 0.13043478260869565 - nodes in this community are weakly interconnected._