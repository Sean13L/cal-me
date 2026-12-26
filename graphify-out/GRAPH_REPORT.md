# Graph Report - cal-me  (2026-12-24)

## Corpus Check
- 101 files · ~90,806 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: (none) 2, .csv 2, .plist 1)

## Summary
- 1617 nodes · 4276 edges · 79 communities (61 shown, 18 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 791 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `56dced6b`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AssistantTools
- .tools
- Pages.swift
- InkButtonStyle
- Design System: CalMe
- DateTimeFields.swift
- Lane
- Ink
- Lane
- ReorderDrop
- .parse
- RemindersSync
- Review Focus
- AppRelease
- Item
- CheckRow
- AppleIntelligenceProvider
- CalMeCore
- EventDraft
- .format
- BlockView
- Sendable
- AppModel
- .deleteSelection
- .importExport
- TermCalendar
- BoardBlock
- PeriodHeader
- .respond
- CalMe design spec (2026-11-29)
- Product
- CalendarSource
- Page
- RowDrop
- MainWindow
- View
- AddWithDetails
- .moved
- .content
- Term
- emptyStore
- BoardBlock
- Event
- Components.swift
- Kind
- CLIProvider
- RedTicket
- .body
- RowPressStyle
- CalEvent
- GradePart
- Main window (Week board with a fold-away desk rail)
- Calculus 1 for Honours Mathematics
- AIAppsSettings
- Package.swift
- bundle.sh
- FinalReviewTests
- Models.swift
- .changed
- makeContainer
- MonthCell
- Marks
- .reloadClasses
- .body
- AppleIntelligenceProvider.swift
- d
- .blocks
- .deleteSelection
- .seed
- HourGrid.swift
- draw
- seededStore
- AIPanel.swift
- SocketHost.swift
- GridDrop
- AIPanel
- ItemKind
- CalMeCore

## God Nodes (most connected - your core abstractions)
1. `AppModel` - 169 edges
2. `Item` - 121 edges
3. `d()` - 84 edges
4. `emptyStore()` - 65 edges
5. `CalMeCore` - 55 edges
6. `CalEvent` - 46 edges
7. `addItem()` - 43 edges
8. `Ink` - 42 edges
9. `Lane` - 41 edges
10. `BlockView` - 33 edges

## Surprising Connections (you probably didn't know these)
- `Global Constraints` --references--> `Ink`  [INFERRED]
  docs/superpowers/plans/2026-12-24-goal-tracker.md → Sources/CalMe/Theme.swift
- `Task 5: Planner queries and rollover` --references--> `TermCalendar`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMeCore/TermCalendar.swift
- `Task 14: AI panel and providers` --references--> `AppleIntelligenceProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/AppleIntelligenceProvider.swift
- `Task 14: AI panel and providers` --references--> `CLIProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/CLIProvider.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `AppModel`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AppModel.swift

## Import Cycles
- None detected.

## Communities (79 total, 18 thin omitted)

### Community 0 - "AssistantTools"
Cohesion: 0.08
Nodes (20): Task 13: MCP handler, socket host, `calme-mcp` relay, SocketHost, .path, Args, AssistantTools, JSON, ProposedChange, ToolError (+12 more)

### Community 1 - ".tools"
Cohesion: 0.20
Nodes (4): args(), AssistantToolsTests, FakeClasses, object()

### Community 2 - "Pages.swift"
Cohesion: 0.12
Nodes (15): PDFKit, ItemLine, .body, HabitStrip, .body, HabitTile, OptionalListDrop, SetupSteps (+7 more)

### Community 3 - "InkButtonStyle"
Cohesion: 0.13
Nodes (16): .proposals, Tab, day, .id, month, week, InkButtonStyle, RailCard (+8 more)

### Community 4 - "Design System: CalMe"
Cohesion: 0.06
Nodes (31): Buttons (InkButtonStyle), Checklist rows (CheckRow + InkCheckboxStyle), Clickable rows, cards and pills (RowPressStyle + hoverHighlight), Colors, Components, Contrast (computed, WCAG 2), Course Lanes, Day columns (DayColumn) (+23 more)

### Community 5 - "DateTimeFields.swift"
Cohesion: 0.15
Nodes (19): PillPressStyle, BlockTimePicker, .body, DayField, .body, DayPopover, .body, DueFields (+11 more)

### Community 6 - "Lane"
Cohesion: 0.14
Nodes (12): Habit, Note, PlannerStore, .cal, SearchHit, habit, .id, item (+4 more)

### Community 7 - "Ink"
Cohesion: 0.05
Nodes (31): BehindWindowBlur, Color, .hex, Font, HoverHighlight, Ink, .accent, .amber (+23 more)

### Community 8 - "Lane"
Cohesion: 0.21
Nodes (11): ColourBox, .body, ColourSwatches, CoursePage, .body, LaneEditor, MaterialsCard, .body (+3 more)

### Community 9 - "ReorderDrop"
Cohesion: 0.20
Nodes (5): InsertLine, .body, ListDrop, ReorderDrop, .adopt

### Community 10 - ".parse"
Cohesion: 0.17
Nodes (3): QuickAddParser, QuickAddResult, QuickAddParserTests

### Community 11 - "RemindersSync"
Cohesion: 0.13
Nodes (4): RemindersSync, .enabled, .lastSync, .linked

### Community 12 - "Review Focus"
Cohesion: 0.19
Nodes (7): Task 4: Store and term-map seed, ItemDTO, LaneDTO, SectionDTO, Seed, SeedImporter, TermDTO

### Community 13 - "AppRelease"
Cohesion: 0.18
Nodes (3): AppRelease, UpdateCheck, UpdateCheckTests

### Community 14 - "Item"
Cohesion: 0.05
Nodes (20): Task 10: Today, Month, Term views, course page, inspector, inbox, Task 12: Assistant tools, Goal tracker, DateInterval, PlannerStore, Goal, .liveTasks, .path (+12 more)

### Community 15 - "CheckRow"
Cohesion: 0.25
Nodes (4): CheckRow, .body, MenuBarPanel, .body

### Community 16 - "AppleIntelligenceProvider"
Cohesion: 0.23
Nodes (3): AppleIntelligenceProvider, .isAvailable, CalMeTool

### Community 17 - "CalMeCore"
Cohesion: 0.12
Nodes (4): Foundation, Testing, AllDayRowTests, UndoTests

### Community 18 - "EventDraft"
Cohesion: 0.10
Nodes (15): AddKind, assessment, section, todo, weekly, EventDraft, .isNew, EventPopover (+7 more)

### Community 19 - ".format"
Cohesion: 0.37
Nodes (3): .body, .body, TimeCopy

### Community 20 - "BlockView"
Cohesion: 0.16
Nodes (11): Haptics, BlockView, .body, .card, .dayDelta, .editable, .fill, .moveGesture (+3 more)

### Community 21 - "Sendable"
Cohesion: 0.05
Nodes (26): .efforts, Kind, calendarBlock, classSession, graded, placed, CodexModels, Model (+18 more)

### Community 22 - "AppModel"
Cohesion: 0.08
Nodes (15): AppModel, .appVersion, .inspecting, .openCourse, .page, .picked, .selectedTab, .sidebarHidden (+7 more)

### Community 23 - ".deleteSelection"
Cohesion: 0.19
Nodes (3): CalMeCommands, .body, .body

### Community 24 - ".importExport"
Cohesion: 0.06
Nodes (22): CryptoKit, CalMe Implementation Plan, Global Constraints, Review Focus, Task 11: Quick add, shortcuts, settings, import, export, delete, Task 15: Finish: states, light variant, accessibility, review, DESIGN.md, Task 1: Package skeleton, app bundle, fonts, Task 3: Course codes, class events, dedupe (+14 more)

### Community 25 - "TermCalendar"
Cohesion: 0.21
Nodes (3): Task 2: Models and term math, TermCalendar, TermCalendarTests

### Community 26 - "BoardBlock"
Cohesion: 0.21
Nodes (4): .eventID, .body, BoardBlock, BoardLayout

### Community 27 - "PeriodHeader"
Cohesion: 0.22
Nodes (8): Global Constraints, Goal Tracker Implementation Plan, Review Focus, Task 2: Goals page and task attachment, PeriodHeader, .body, .dayNavigation, .title

### Community 28 - ".respond"
Cohesion: 0.19
Nodes (3): Task 14: AI panel and providers, CLIArgs, CLIArgsTests

### Community 29 - "CalMe design spec (2026-11-29)"
Cohesion: 0.22
Nodes (8): Approaches considered, CalMe design spec (2026-11-29), Constraints, Data model (from the plan, updated), Decided after plan approval, Goals, non-goals and anti-goals, Intent, Left to the builder

### Community 30 - "Product"
Cohesion: 0.15
Nodes (12): Accessibility & Inclusion, Brand Commitments, Capabilities and Constraints, Evidence on Hand, Operating Context, Platform, Positioning, Product (+4 more)

### Community 31 - "CalendarSource"
Cohesion: 0.17
Nodes (4): CalendarSource, .defaultCalendarTitle, .enabledTitles, .store

### Community 32 - "Page"
Cohesion: 0.12
Nodes (17): Page, assistant, calendar, courses, .destinations, folder, goals, .icon (+9 more)

### Community 34 - "MainWindow"
Cohesion: 0.15
Nodes (8): EventKit, ThemedRoot, .body, MainWindow, .darkGlass, .lightGlass, .railShown, Synchronization

### Community 35 - "View"
Cohesion: 0.12
Nodes (15): ButtonStyle, .row, RowPressStyle, NoteEditor, .body, NotesPage, .body, Sidebar (+7 more)

### Community 36 - "AddWithDetails"
Cohesion: 0.25
Nodes (3): ItemInspector, .body, QuickDetails

### Community 37 - ".moved"
Cohesion: 0.13
Nodes (6): .preview, DragMath, Edge, bottom, top, DragMathTests

### Community 38 - ".content"
Cohesion: 0.09
Nodes (17): AllDayCell, CalendarDays, .body, .colWidth, .content, DayGrid, DayHeading, DaySnap (+9 more)

### Community 39 - "Term"
Cohesion: 0.21
Nodes (6): AIImportPanel, TermCard, .body, .body, Term, .calendar

### Community 42 - "Event"
Cohesion: 0.29
Nodes (5): ClaudeStream, Event, error, result, text

### Community 43 - "Components.swift"
Cohesion: 0.17
Nodes (11): CheckBox, .body, FoldStyle, InkCheckboxStyle, InlineAdd, .body, LinkHeading, .body (+3 more)

### Community 44 - "Kind"
Cohesion: 0.14
Nodes (13): Kind, claude, codex, .effort, gemini, .hasTools, .id, .install (+5 more)

### Community 45 - "CLIProvider"
Cohesion: 0.23
Nodes (7): CLIProvider, .environment, .name, .relayPath, Status, ModelChoice, .body

### Community 46 - "RedTicket"
Cohesion: 0.40
Nodes (6): Task 9: Main window shell, week board, desk rail, RedTicket, .body, .ticketTitle, WeightPill, .body

### Community 48 - ".body"
Cohesion: 0.14
Nodes (10): .body, TrashPage, .body, CoursesPage, .body, Rail, TopBar, .lightGlass (+2 more)

### Community 49 - "RowPressStyle"
Cohesion: 0.33
Nodes (5): DaySummary, .body, .greeting, EveningReview, .body

### Community 50 - "CalEvent"
Cohesion: 0.06
Nodes (28): Task 8: Theme and calendar source (app), UpcomingPage, .body, Command, CommandPalette, .body, .recentSearches, Row (+20 more)

### Community 51 - "GradePart"
Cohesion: 0.17
Nodes (8): GradeBar, .body, .body, GradePart, .allBlocks, TimeBlock, .end, GradePartTests

### Community 54 - "AIAppsSettings"
Cohesion: 0.26
Nodes (7): AIAppsSettings, .body, CalendarSettings, GeneralSettings, .body, SettingsView, .body

### Community 58 - "Models.swift"
Cohesion: 0.18
Nodes (3): Observation, SwiftData, SubtaskOrderTests

### Community 59 - ".changed"
Cohesion: 0.12
Nodes (12): .palette, Motion, .body, GoalRow, .body, GoalsPage, .body, .menu (+4 more)

### Community 62 - "Marks"
Cohesion: 0.27
Nodes (5): .eventDraft, .selectedEventID, Flag, Marks, MarksTests

### Community 63 - ".reloadClasses"
Cohesion: 0.28
Nodes (4): Access, denied, granted, unknown

### Community 64 - ".body"
Cohesion: 0.29
Nodes (7): HourGrid, .background, .body, .dayEnd, .dayStart, NewEventBlock, .body

### Community 66 - "d"
Cohesion: 0.10
Nodes (8): addItem(), emptyStore(), FreeStartTests, GradedSeparationTests, PlannerQueriesTests, PlanningTests, d(), WodayTests

### Community 69 - ".seed"
Cohesion: 0.16
Nodes (3): Exporter, ExporterTests, GoalTests

### Community 70 - "HourGrid.swift"
Cohesion: 0.25
Nodes (3): HourGutter, .body, HourLines

### Community 75 - "seededStore"
Cohesion: 0.17
Nodes (5): require(), defaultLanesCreatedOnce(), NotionImportTests, seededStore(), SeedTests

### Community 82 - "AIPanel"
Cohesion: 0.22
Nodes (4): AIPanel, .body, AIProvider, AIProviders

### Community 84 - "ItemKind"
Cohesion: 0.07
Nodes (29): Repeat, daily, monthly, never, weekly, yearly, ItemKind, assignment (+21 more)

### Community 91 - "CalMeCore"
Cohesion: 0.21
Nodes (3): CalMeCore, SwiftUI, UniformTypeIdentifiers

## Knowledge Gaps
- **158 isolated node(s):** `PackageDescription`, `FoundationModels`, `.isAvailable`, `claude`, `codex` (+153 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 396 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **18 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppModel` connect `AppModel` to `AssistantTools`, `Pages.swift`, `InkButtonStyle`, `DateTimeFields.swift`, `Lane`, `Ink`, `Lane`, `ReorderDrop`, `RemindersSync`, `AppRelease`, `Item`, `CheckRow`, `AppleIntelligenceProvider`, `EventDraft`, `.format`, `BlockView`, `Sendable`, `.deleteSelection`, `.importExport`, `BoardBlock`, `PeriodHeader`, `.respond`, `CalendarSource`, `Page`, `View`, `AddWithDetails`, `.content`, `Term`, `Components.swift`, `CLIProvider`, `RedTicket`, `.respond`, `.body`, `RowPressStyle`, `CalEvent`, `GradePart`, `Models.swift`, `.changed`, `MonthCell`, `Marks`, `.reloadClasses`, `.body`, `AppleIntelligenceProvider.swift`, `.deleteSelection`, `AIPanel`?**
  _High betweenness centrality (0.275) - this node is a cross-community bridge._
- **Are the 72 inferred relationships involving `AppModel` (e.g. with `Task 9: Main window shell, week board, desk rail` and `.proposals`) actually correct?**
  _`AppModel` has 72 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `FoundationModels`, `.isAvailable` to the rest of the system?**
  _158 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AssistantTools` be split into smaller, more focused modules?**
  _Cohesion score 0.0784313725490196 - nodes in this community are weakly interconnected._
- **Why does `Item` connect `Item` to `AssistantTools`, `Pages.swift`, `InkButtonStyle`, `DateTimeFields.swift`, `Lane`, `Lane`, `ReorderDrop`, `RemindersSync`, `Review Focus`, `CheckRow`, `EventDraft`, `BlockView`, `Sendable`, `AppModel`, `.importExport`, `BoardBlock`, `CalMe design spec (2026-11-29)`, `CalendarSource`, `MainWindow`, `View`, `AddWithDetails`, `Term`, `BoardBlock`, `RedTicket`, `.body`, `RowPressStyle`, `CalEvent`, `GradePart`, `.changed`, `.body`, `d`, `.blocks`, `.deleteSelection`, `ItemKind`?**
  _High betweenness centrality (0.189) - this node is a cross-community bridge._
- **Are the 22 inferred relationships involving `Item` (e.g. with `Data model (from the plan, updated)` and `Goal tracker`) actually correct?**
  _`Item` has 22 INFERRED edges - model-reasoned connections that need verification._
- **Should `Pages.swift` be split into smaller, more focused modules?**
  _Cohesion score 0.12307692307692308 - nodes in this community are weakly interconnected._