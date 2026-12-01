# Graph Report - cal-me  (2026-11-30)

## Corpus Check
- 86 files · ~75,431 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: .csv 2, (none) 1, .icns 1)

## Summary
- 1349 nodes · 3600 edges · 62 communities (52 shown, 10 thin omitted)
- Extraction: 80% EXTRACTED · 20% INFERRED · 0% AMBIGUOUS · INFERRED: 714 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `17e23334`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .run
- View
- Ink
- View
- Design System: CalMe
- AppModel
- Lane
- RowPressStyle
- Theme.swift
- .body
- BlockView
- RemindersSync
- .items
- AppRelease
- .tools
- AppleIntelligenceProvider
- Foundation
- CalMe design spec (2026-11-29)
- TermCalendar
- TermWeekRow
- CLIProvider
- Page
- .changed
- .format
- .importExport
- .apply
- d
- Kind
- .importFromCalendar
- CalendarSource
- Product
- AIPanel
- .body
- .body
- seededStore
- .body
- Term
- MonthCell
- CalendarDays
- Event
- emptyStore
- .parse
- Repeat
- .respond
- .blocks
- PlannerStore
- DaySummary
- CommandPalette
- Repeat
- Main window (Week board with a fold-away desk rail)
- Calculus 1 for Honours Mathematics
- GradePart
- Package.swift
- bundle.sh
- Sendable
- SidebarMaterial
- Item
- .body
- .body
- Status

## God Nodes (most connected - your core abstractions)
1. `AppModel` - 130 edges
2. `PlannerStore` - 93 edges
3. `Item` - 87 edges
4. `d()` - 75 edges
5. `emptyStore()` - 50 edges
6. `CalMeCore` - 47 edges
7. `CalEvent` - 45 edges
8. `Lane` - 41 edges
9. `Ink` - 37 edges
10. `addItem()` - 33 edges

## Surprising Connections (you probably didn't know these)
- `Task 14: AI panel and providers` --references--> `AppleIntelligenceProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/AppleIntelligenceProvider.swift
- `Task 14: AI panel and providers` --references--> `CLIProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/CLIProvider.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `AppModel`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AppModel.swift
- `Task 1: Package skeleton, app bundle, fonts` --references--> `CalMeApp`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/CalMeApp.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `Ink`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Theme.swift

## Import Cycles
- None detected.

## Communities (62 total, 10 thin omitted)

### Community 0 - ".run"
Cohesion: 0.08
Nodes (20): Task 13: MCP handler, socket host, `calme-mcp` relay, SocketHost, .path, Args, AssistantTools, JSON, ProposedChange, ToolError (+12 more)

### Community 1 - "View"
Cohesion: 0.14
Nodes (20): View, ItemLine, ColourBox, .body, ColourSwatches, .body, CoursePage, .body (+12 more)

### Community 2 - "Ink"
Cohesion: 0.10
Nodes (21): Color, .hex, Ink, .accent, .amber, .amberSoft, .blue, .green (+13 more)

### Community 3 - "View"
Cohesion: 0.10
Nodes (18): PDFKit, CoursesPage, .body, HabitStrip, .body, HabitTile, NoteEditor, .body (+10 more)

### Community 4 - "Design System: CalMe"
Cohesion: 0.06
Nodes (31): Buttons (InkButtonStyle), Checklist rows (CheckRow + InkCheckboxStyle), Clickable rows, cards and pills (RowPressStyle + hoverHighlight), Colors, Components, Contrast (computed, WCAG 2), Course Lanes, Day columns (DayColumn) (+23 more)

### Community 5 - "AppModel"
Cohesion: 0.12
Nodes (9): .proposals, AppModel, .appVersion, .openCourse, .page, .selectedTab, .sidebarHidden, .visibleInterval (+1 more)

### Community 6 - "Lane"
Cohesion: 0.14
Nodes (10): Habit, Note, SearchHit, habit, .id, item, lane, note (+2 more)

### Community 7 - "RowPressStyle"
Cohesion: 0.13
Nodes (17): Task 9: Main window shell, week board, desk rail, ThemedRoot, .body, CheckBox, .body, InkCheckboxStyle, InlineAdd, .body (+9 more)

### Community 8 - "Theme.swift"
Cohesion: 0.09
Nodes (11): ButtonStyle, .row, Font, Haptics, HoverHighlight, Motion, PanelTransition, RowPressStyle (+3 more)

### Community 9 - ".body"
Cohesion: 0.14
Nodes (6): CalMeApp, .body, CalMeCommands, .body, MenuBarPanel, .body

### Community 10 - "BlockView"
Cohesion: 0.06
Nodes (25): BlockView, .body, .card, .dayDelta, .editable, .fill, .moveGesture, .placed (+17 more)

### Community 11 - "RemindersSync"
Cohesion: 0.15
Nodes (3): RemindersSync, .enabled, .lastSync

### Community 12 - ".items"
Cohesion: 0.16
Nodes (4): Task 10: Today, Month, Term views, course page, inspector, inbox, Task 5: Planner queries and rollover, DateInterval, FreeStartTests

### Community 13 - "AppRelease"
Cohesion: 0.17
Nodes (3): AppRelease, UpdateCheck, UpdateCheckTests

### Community 14 - ".tools"
Cohesion: 0.24
Nodes (4): args(), AssistantToolsTests, FakeClasses, object()

### Community 15 - "AppleIntelligenceProvider"
Cohesion: 0.23
Nodes (3): AppleIntelligenceProvider, .isAvailable, CalMeTool

### Community 16 - "Foundation"
Cohesion: 0.05
Nodes (16): AppKit, CalMeCore, Darwin, EventKit, Foundation, FoundationModels, Observation, draw() (+8 more)

### Community 17 - "CalMe design spec (2026-11-29)"
Cohesion: 0.22
Nodes (8): Approaches considered, CalMe design spec (2026-11-29), Constraints, Data model (from the plan, updated), Decided after plan approval, Goals, non-goals and anti-goals, Intent, Left to the builder

### Community 18 - "TermCalendar"
Cohesion: 0.21
Nodes (3): Task 2: Models and term math, TermCalendar, TermCalendarTests

### Community 19 - "TermWeekRow"
Cohesion: 0.38
Nodes (3): TermCell, TermWeekRow, .body

### Community 20 - "CLIProvider"
Cohesion: 0.20
Nodes (9): CLIProvider, .environment, .name, .relayPath, Status, AIAppsSettings, .body, ModelChoice (+1 more)

### Community 21 - "Page"
Cohesion: 0.12
Nodes (16): Page, assistant, calendar, courses, .destinations, folder, .icon, .id (+8 more)

### Community 22 - ".changed"
Cohesion: 0.23
Nodes (6): .body, ItemInspector, .body, TrashPage, .body, .body

### Community 23 - ".format"
Cohesion: 0.37
Nodes (3): .body, .body, TimeCopy

### Community 24 - ".importExport"
Cohesion: 0.05
Nodes (22): CryptoKit, CalMe Implementation Plan, Global Constraints, Review Focus, Task 11: Quick add, shortcuts, settings, import, export, delete, Task 15: Finish: states, light variant, accessibility, review, DESIGN.md, Task 1: Package skeleton, app bundle, fonts, Task 3: Course codes, class events, dedupe (+14 more)

### Community 25 - ".apply"
Cohesion: 0.27
Nodes (6): ItemDTO, LaneDTO, SectionDTO, Seed, SeedImporter, TermDTO

### Community 26 - "d"
Cohesion: 0.12
Nodes (7): FinalReviewTests, addItem(), emptyStore(), PlannerQueriesTests, PlanningTests, d(), WodayTests

### Community 27 - "Kind"
Cohesion: 0.13
Nodes (14): Kind, claude, codex, .effort, .efforts, gemini, .hasTools, .id (+6 more)

### Community 28 - ".importFromCalendar"
Cohesion: 0.12
Nodes (4): Access, denied, granted, unknown

### Community 29 - "CalendarSource"
Cohesion: 0.09
Nodes (15): CalendarSource, .defaultCalendarTitle, .enabledTitles, .store, AddKind, assessment, section, todo (+7 more)

### Community 30 - "Product"
Cohesion: 0.15
Nodes (12): Accessibility & Inclusion, Brand Commitments, Capabilities and Constraints, Evidence on Hand, Operating Context, Platform, Positioning, Product (+4 more)

### Community 31 - "AIPanel"
Cohesion: 0.22
Nodes (4): AIPanel, .body, AIProvider, AIProviders

### Community 32 - ".body"
Cohesion: 0.28
Nodes (6): CalendarSettings, .body, GeneralSettings, .body, SettingsView, .body

### Community 34 - "seededStore"
Cohesion: 0.10
Nodes (8): makeContainer(), require(), defaultLanesCreatedOnce(), ExporterTests, NotionImportTests, GradedSeparationTests, seededStore(), SeedTests

### Community 35 - ".body"
Cohesion: 0.33
Nodes (4): UpcomingPage, .body, Rail, .body

### Community 36 - "Term"
Cohesion: 0.28
Nodes (5): .term, .body, TermLine, Term, .calendar

### Community 37 - "MonthCell"
Cohesion: 0.33
Nodes (4): MonthCell, .body, MonthView, .body

### Community 38 - "CalendarDays"
Cohesion: 0.11
Nodes (16): AllDayCell, CalendarDays, .body, .colWidth, .content, DayGrid, DayHeading, DaySnap (+8 more)

### Community 39 - "Event"
Cohesion: 0.29
Nodes (5): ClaudeStream, Event, error, result, text

### Community 41 - ".parse"
Cohesion: 0.14
Nodes (4): QuickDetails, QuickAddParser, QuickAddResult, QuickAddParserTests

### Community 43 - "Repeat"
Cohesion: 0.33
Nodes (6): Repeat, daily, monthly, never, weekly, yearly

### Community 44 - ".respond"
Cohesion: 0.19
Nodes (3): Task 14: AI panel and providers, CLIArgs, CLIArgsTests

### Community 47 - "PlannerStore"
Cohesion: 0.10
Nodes (9): Task 12: Assistant tools, Exporter, FreeTime, .cal, PlannerStore, MonthStats, .habitRate, .cal (+1 more)

### Community 49 - "DaySummary"
Cohesion: 0.33
Nodes (5): DaySummary, .body, .greeting, EveningReview, .body

### Community 50 - "CommandPalette"
Cohesion: 0.06
Nodes (26): Task 8: Theme and calendar source (app), Command, CommandPalette, .body, .recentSearches, Row, Section, .id (+18 more)

### Community 51 - "Repeat"
Cohesion: 0.13
Nodes (14): Tab, .id, month, week, LaneKind, club, course, personal (+6 more)

### Community 54 - "GradePart"
Cohesion: 0.30
Nodes (4): .body, .body, GradePart, GradePartTests

### Community 57 - "Sendable"
Cohesion: 0.06
Nodes (23): .eventID, AIImportPanel, .body, BoardBlock, BoardLayout, Kind, calendarBlock, classSession (+15 more)

### Community 63 - "Item"
Cohesion: 0.11
Nodes (13): Item, .isDone, .liveChildren, .shortTitle, ItemKind, assignment, `final`, .isGraded (+5 more)

### Community 65 - ".body"
Cohesion: 0.26
Nodes (4): day, CheckRow, .body, .body

### Community 67 - ".body"
Cohesion: 0.15
Nodes (15): WhiteboardBackground, .body, InkButtonStyle, .body, ReviewPage, .body, TermView, .body (+7 more)

### Community 70 - "Status"
Cohesion: 0.50
Nodes (4): Status, doing, done, todo

## Knowledge Gaps
- **144 isolated node(s):** `PackageDescription`, `FoundationModels`, `.isAvailable`, `claude`, `codex` (+139 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 348 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **10 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppModel` connect `AppModel` to `.run`, `View`, `View`, `Lane`, `RowPressStyle`, `Theme.swift`, `.body`, `BlockView`, `RemindersSync`, `.items`, `AppRelease`, `AppleIntelligenceProvider`, `Foundation`, `CLIProvider`, `Page`, `.changed`, `.format`, `.importExport`, `.importFromCalendar`, `CalendarSource`, `AIPanel`, `.body`, `.body`, `.body`, `Term`, `MonthCell`, `CalendarDays`, `.insert`, `.respond`, `PlannerStore`, `DaySummary`, `CommandPalette`, `Repeat`, `GradePart`, `Sendable`, `Item`, `.body`, `.body`?**
  _High betweenness centrality (0.277) - this node is a cross-community bridge._
- **Are the 57 inferred relationships involving `AppModel` (e.g. with `Task 9: Main window shell, week board, desk rail` and `.proposals`) actually correct?**
  _`AppModel` has 57 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `FoundationModels`, `.isAvailable` to the rest of the system?**
  _144 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `.run` be split into smaller, more focused modules?**
  _Cohesion score 0.0784313725490196 - nodes in this community are weakly interconnected._
- **Why does `Item` connect `Item` to `.run`, `View`, `AppModel`, `Lane`, `RowPressStyle`, `RemindersSync`, `.items`, `Foundation`, `CalMe design spec (2026-11-29)`, `.changed`, `.importExport`, `.apply`, `d`, `.importFromCalendar`, `.body`, `seededStore`, `.body`, `Term`, `.parse`, `.insert`, `.blocks`, `PlannerStore`, `DaySummary`, `CommandPalette`, `Repeat`, `GradePart`, `Sendable`, `.body`, `Status`?**
  _High betweenness centrality (0.111) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `PlannerStore` (e.g. with `Task 11: Quick add, shortcuts, settings, import, export, delete` and `Task 12: Assistant tools`) actually correct?**
  _`PlannerStore` has 6 INFERRED edges - model-reasoned connections that need verification._
- **Should `View` be split into smaller, more focused modules?**
  _Cohesion score 0.13781512605042018 - nodes in this community are weakly interconnected._