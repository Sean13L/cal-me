# Graph Report - cal-me  (2026-12-06)

## Corpus Check
- 96 files · ~86,804 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 2, .csv 2, .icns 1)

## Summary
- 1575 nodes · 4141 edges · 80 communities (62 shown, 18 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 742 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `cb09bb03`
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
- Item
- LanePalette
- .load
- CalMeCore
- .body
- Components.swift
- BlockView
- .detect
- AppModel
- ItemKind
- .importExport
- CLIProvider
- Sendable
- TermCalendar
- .respond
- .apply
- Product
- CheckRow
- Page
- SettingsView.swift
- require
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
- AppleIntelligenceProvider
- EventDraft
- View
- RowPressStyle
- CalEvent
- View
- Main window (Week board with a fold-away desk rail)
- Calculus 1 for Honours Mathematics
- PeriodHeader
- Package.swift
- bundle.sh
- CalMe design spec (2026-11-29)
- Foundation
- AIImportPanel
- RowPressStyle
- Event
- Marks
- ReviewPage
- .body
- EventDraft
- d
- .blocks
- AppleIntelligenceProvider.swift
- AddKind
- draw
- .changed
- PillPressStyle
- AIPanel.swift
- GridDrop
- AIPanel
- Scope
- RailCard

## God Nodes (most connected - your core abstractions)
1. `AppModel` - 165 edges
2. `Item` - 116 edges
3. `d()` - 84 edges
4. `emptyStore()` - 60 edges
5. `CalMeCore` - 53 edges
6. `CalEvent` - 45 edges
7. `addItem()` - 42 edges
8. `Ink` - 41 edges
9. `Lane` - 41 edges
10. `BlockView` - 34 edges

## Surprising Connections (you probably didn't know these)
- `Task 14: AI panel and providers` --references--> `AppleIntelligenceProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/AppleIntelligenceProvider.swift
- `Task 14: AI panel and providers` --references--> `CLIProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/CLIProvider.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `AppModel`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AppModel.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `Ink`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Theme.swift
- `Task 10: Today, Month, Term views, course page, inspector, inbox` --references--> `HourGrid`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Views/HourGrid.swift

## Import Cycles
- None detected.

## Communities (80 total, 18 thin omitted)

### Community 0 - ".run"
Cohesion: 0.07
Nodes (20): Task 13: MCP handler, socket host, `calme-mcp` relay, SocketHost, .path, Args, AssistantTools, JSON, ProposedChange, ToolError (+12 more)

### Community 1 - ".tools"
Cohesion: 0.22
Nodes (4): args(), AssistantToolsTests, FakeClasses, object()

### Community 2 - "Pages.swift"
Cohesion: 0.21
Nodes (8): PDFKit, CoursesPage, HabitStrip, HabitTile, TaskGroup, .adopt, .laterDay, TasksPage

### Community 3 - ".format"
Cohesion: 0.22
Nodes (7): .body, .card, .body, .body, .title, .body, TimeCopy

### Community 4 - "Design System: CalMe"
Cohesion: 0.06
Nodes (31): Buttons (InkButtonStyle), Checklist rows (CheckRow + InkCheckboxStyle), Clickable rows, cards and pills (RowPressStyle + hoverHighlight), Colors, Components, Contrast (computed, WCAG 2), Course Lanes, Day columns (DayColumn) (+23 more)

### Community 5 - "DateTimeFields.swift"
Cohesion: 0.20
Nodes (14): BlockTimePicker, .body, DayField, DayPopover, .body, DueFields, .body, .cal (+6 more)

### Community 6 - "Lane"
Cohesion: 0.14
Nodes (12): Habit, Note, PlannerStore, .cal, SearchHit, habit, .id, item (+4 more)

### Community 7 - "Ink"
Cohesion: 0.11
Nodes (18): Ink, .accent, .amber, .amberSoft, .blue, .green, .ground, .line (+10 more)

### Community 8 - "Lane"
Cohesion: 0.29
Nodes (8): ColourBox, .body, ColourSwatches, CoursePage, LaneEditor, FolderFilter, .body, Lane

### Community 9 - "d"
Cohesion: 0.12
Nodes (5): defaultLanesCreatedOnce(), ExporterTests, seededStore(), SeedTests, WodayTests

### Community 10 - ".parse"
Cohesion: 0.16
Nodes (3): QuickAddParser, QuickAddResult, QuickAddParserTests

### Community 11 - "RemindersSync"
Cohesion: 0.13
Nodes (4): RemindersSync, .enabled, .lastSync, .linked

### Community 12 - "Review Focus"
Cohesion: 0.19
Nodes (7): Task 4: Store and term-map seed, ItemDTO, LaneDTO, SectionDTO, Seed, SeedImporter, TermDTO

### Community 13 - "AppRelease"
Cohesion: 0.12
Nodes (4): Exporter, AppRelease, UpdateCheck, UpdateCheckTests

### Community 14 - "Item"
Cohesion: 0.06
Nodes (14): Task 10: Today, Month, Term views, course page, inspector, inbox, Task 12: Assistant tools, DateInterval, PlannerStore, Item, .isDone, .liveChildren, .shortTitle (+6 more)

### Community 16 - ".load"
Cohesion: 0.22
Nodes (3): .efforts, CodexModels, CodexModelsTests

### Community 17 - "CalMeCore"
Cohesion: 0.16
Nodes (4): CalMeCore, Testing, AllDayRowTests, UndoTests

### Community 18 - ".body"
Cohesion: 0.12
Nodes (13): Color, .hex, SurfaceBackground, ItemLine, .body, .body, .color, AddWithDetails (+5 more)

### Community 19 - "Components.swift"
Cohesion: 0.08
Nodes (19): CheckBox, .body, FoldStyle, InkCheckboxStyle, InlineAdd, .body, InsertLine, .body (+11 more)

### Community 20 - "BlockView"
Cohesion: 0.18
Nodes (8): BlockView, .dayDelta, .editable, .menu, .moveGesture, .placed, .selected, .textColor

### Community 21 - ".detect"
Cohesion: 0.22
Nodes (3): CourseDetector, DetectedCourse, CourseImportTests

### Community 22 - "AppModel"
Cohesion: 0.06
Nodes (21): AppModel, .appVersion, .inspecting, .openCourse, .page, .picked, .selectedTab, .sidebarHidden (+13 more)

### Community 23 - "ItemKind"
Cohesion: 0.11
Nodes (15): ItemKind, assignment, `final`, .isGraded, midterm, quiz, section, task (+7 more)

### Community 24 - ".importExport"
Cohesion: 0.14
Nodes (6): CryptoKit, Task 11: Quick add, shortcuts, settings, import, export, delete, CSV, AllDayConverter, NotionImporter, NotionImportReport

### Community 25 - "CLIProvider"
Cohesion: 0.18
Nodes (10): CLIProvider, .environment, .name, .relayPath, Status, AIProviders, AIAppsSettings, .body (+2 more)

### Community 26 - "Sendable"
Cohesion: 0.19
Nodes (12): Kind, calendarBlock, classSession, graded, placed, Model, Assessment, ImportedCourse (+4 more)

### Community 27 - "TermCalendar"
Cohesion: 0.11
Nodes (12): CalMe Implementation Plan, Global Constraints, Review Focus, Task 15: Finish: states, light variant, accessibility, review, DESIGN.md, Task 2: Models and term math, Task 3: Course codes, class events, dedupe, Task 5: Planner queries and rollover, Task 6: Quick-add parser (+4 more)

### Community 28 - ".respond"
Cohesion: 0.20
Nodes (3): Task 14: AI panel and providers, CLIArgs, CLIArgsTests

### Community 29 - ".apply"
Cohesion: 0.16
Nodes (8): MaterialsCard, .body, CourseLink, .stored, ImportError, .errorDescription, noJSON, SyllabusImport

### Community 30 - "Product"
Cohesion: 0.15
Nodes (12): Accessibility & Inclusion, Brand Commitments, Capabilities and Constraints, Evidence on Hand, Operating Context, Platform, Positioning, Product (+4 more)

### Community 31 - "CheckRow"
Cohesion: 0.17
Nodes (9): Task 9: Main window shell, week board, desk rail, CheckRow, .body, RedTicket, .body, .ticketTitle, WeightPill, .body (+1 more)

### Community 32 - "Page"
Cohesion: 0.12
Nodes (16): Page, assistant, calendar, courses, .destinations, folder, .icon, .id (+8 more)

### Community 33 - "SettingsView.swift"
Cohesion: 0.13
Nodes (10): CalendarSettings, DataSettings, .body, GeneralSettings, .body, JSONDoc, .readableContentTypes, SettingsView (+2 more)

### Community 34 - "require"
Cohesion: 0.16
Nodes (3): require(), FinalReviewTests, NotionImportTests

### Community 35 - ".add"
Cohesion: 0.31
Nodes (4): TermCell, TermView, TermWeekRow, .body

### Community 37 - ".moved"
Cohesion: 0.14
Nodes (6): .preview, DragMath, Edge, bottom, top, DragMathTests

### Community 38 - ".content"
Cohesion: 0.08
Nodes (20): AllDayCell, CalendarDays, .body, .colWidth, .content, DayGrid, .body, DayHeading (+12 more)

### Community 39 - "CGFloat"
Cohesion: 0.16
Nodes (4): Font, HoverHighlight, PanelTransition, View

### Community 41 - "BoardBlock"
Cohesion: 0.22
Nodes (5): .eventID, .task, BoardBlock, BoardLayout, PlannerStore

### Community 42 - "CalMeApp"
Cohesion: 0.15
Nodes (6): Task 1: Package skeleton, app bundle, fonts, EventKit, CalMeApp, CalMeCore, Synchronization, versionIsSet()

### Community 43 - "Theme.swift"
Cohesion: 0.23
Nodes (6): BehindWindowBlur, Haptics, Motion, SidebarMaterial, WhiteboardBackground, .body

### Community 44 - "Kind"
Cohesion: 0.14
Nodes (13): Kind, claude, codex, .effort, gemini, .hasTools, .id, .install (+5 more)

### Community 45 - "String"
Cohesion: 0.16
Nodes (11): .term, GradeBar, .body, .body, GradePart, .allBlocks, Term, .calendar (+3 more)

### Community 46 - "AppleIntelligenceProvider"
Cohesion: 0.23
Nodes (3): AppleIntelligenceProvider, .isAvailable, CalMeTool

### Community 47 - "EventDraft"
Cohesion: 0.06
Nodes (24): Task 8: Theme and calendar source (app), Access, denied, granted, unknown, CalendarSource, .defaultCalendarTitle, .enabledTitles (+16 more)

### Community 48 - "View"
Cohesion: 0.18
Nodes (6): TrashPage, UpcomingPage, .body, SetupSteps, .body, TermCard

### Community 49 - "RowPressStyle"
Cohesion: 0.33
Nodes (4): DaySummary, .body, .greeting, EveningReview

### Community 50 - "CalEvent"
Cohesion: 0.11
Nodes (15): Tab, day, .id, month, week, Command, CommandPalette, .body (+7 more)

### Community 54 - "PeriodHeader"
Cohesion: 0.25
Nodes (7): .body, NotesPage, PeriodHeader, .body, .dayNavigation, TopBar, .lightGlass

### Community 57 - "CalMe design spec (2026-11-29)"
Cohesion: 0.22
Nodes (8): Approaches considered, CalMe design spec (2026-11-29), Constraints, Data model (from the plan, updated), Decided after plan approval, Goals, non-goals and anti-goals, Intent, Left to the builder

### Community 58 - "Foundation"
Cohesion: 0.14
Nodes (5): Darwin, Foundation, Observation, send(), SwiftData

### Community 60 - "RowPressStyle"
Cohesion: 0.17
Nodes (11): ButtonStyle, .row, RowPressStyle, .body, .body, .body, TermLine, .body (+3 more)

### Community 61 - "Event"
Cohesion: 0.29
Nodes (5): ClaudeStream, Event, error, result, text

### Community 62 - "Marks"
Cohesion: 0.27
Nodes (5): .eventDraft, .selectedEventID, Flag, Marks, MarksTests

### Community 64 - ".body"
Cohesion: 0.17
Nodes (13): .fill, DraftGate, .body, HourGrid, .background, .body, .dayEnd, .dayStart (+5 more)

### Community 65 - "EventDraft"
Cohesion: 0.14
Nodes (8): EventDraft, .isNew, EventPopover, .body, .keepingLength, .openTasks, .readOnly, .body

### Community 66 - "d"
Cohesion: 0.13
Nodes (8): addItem(), emptyStore(), FreeStartTests, GradedSeparationTests, PlannerQueriesTests, SubtaskOrderTests, PlanningTests, d()

### Community 69 - "AddKind"
Cohesion: 0.29
Nodes (5): AddKind, assessment, section, todo, weekly

### Community 72 - ".changed"
Cohesion: 0.12
Nodes (14): .proposals, .palette, InkButtonStyle, .body, .body, .body, NoteEditor, .body (+6 more)

### Community 73 - "PillPressStyle"
Cohesion: 0.40
Nodes (5): PillPressStyle, .body, FieldPill, .body, .body

### Community 84 - "Scope"
Cohesion: 0.12
Nodes (15): Repeat, daily, monthly, never, weekly, yearly, Scope, day (+7 more)

### Community 91 - "RailCard"
Cohesion: 0.12
Nodes (8): ThemedRoot, .body, MainWindow, .darkGlass, .lightGlass, MonthCell, MonthView, SwiftUI

## Knowledge Gaps
- **154 isolated node(s):** `PackageDescription`, `FoundationModels`, `.isAvailable`, `claude`, `codex` (+149 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 387 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **18 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppModel` connect `AppModel` to `.run`, `Pages.swift`, `.format`, `DateTimeFields.swift`, `Lane`, `Lane`, `RemindersSync`, `AppRelease`, `Item`, `LanePalette`, `.body`, `Components.swift`, `BlockView`, `CLIProvider`, `Sendable`, `CheckRow`, `Page`, `SettingsView.swift`, `.content`, `BoardBlock`, `CalMeApp`, `String`, `AppleIntelligenceProvider`, `EventDraft`, `View`, `CalEvent`, `PeriodHeader`, `Foundation`, `RowPressStyle`, `Marks`, `ReviewPage`, `.body`, `EventDraft`, `AppleIntelligenceProvider.swift`, `.changed`, `.respond`?**
  _High betweenness centrality (0.276) - this node is a cross-community bridge._
- **Are the 71 inferred relationships involving `AppModel` (e.g. with `Task 9: Main window shell, week board, desk rail` and `.proposals`) actually correct?**
  _`AppModel` has 71 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `FoundationModels`, `.isAvailable` to the rest of the system?**
  _154 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `.run` be split into smaller, more focused modules?**
  _Cohesion score 0.07267884322678843 - nodes in this community are weakly interconnected._
- **Why does `Item` connect `Item` to `.run`, `Pages.swift`, `.format`, `DateTimeFields.swift`, `Lane`, `Lane`, `RemindersSync`, `Review Focus`, `.body`, `Components.swift`, `BlockView`, `AppModel`, `ItemKind`, `.importExport`, `.apply`, `CheckRow`, `AddWithDetails`, `BoardBlock`, `String`, `EventDraft`, `RowPressStyle`, `CalEvent`, `View`, `CalMe design spec (2026-11-29)`, `RowPressStyle`, `.body`, `EventDraft`, `d`, `.blocks`, `.changed`, `Scope`?**
  _High betweenness centrality (0.129) - this node is a cross-community bridge._
- **Are the 20 inferred relationships involving `Item` (e.g. with `Data model (from the plan, updated)` and `.syncBlocks()`) actually correct?**
  _`Item` has 20 INFERRED edges - model-reasoned connections that need verification._
- **Should `Design System: CalMe` be split into smaller, more focused modules?**
  _Cohesion score 0.0625 - nodes in this community are weakly interconnected._