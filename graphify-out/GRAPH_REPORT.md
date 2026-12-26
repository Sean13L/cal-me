# Graph Report - cal-me  (2026-12-26)

## Corpus Check
- 101 files · ~90,945 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: (none) 2, .csv 2, .plist 1)

## Summary
- 1619 nodes · 4286 edges · 79 communities (58 shown, 21 thin omitted)
- Extraction: 81% EXTRACTED · 19% INFERRED · 0% AMBIGUOUS · INFERRED: 795 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `b3b79fd6`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AssistantTools
- .tools
- Pages.swift
- RowPressStyle
- Design System: CalMe
- DateTimeFields.swift
- Lane
- Ink
- Lane
- PlannerStore
- .parse
- RemindersSync
- Review Focus
- AppRelease
- DateInterval
- .body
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
- PlannerStore
- .respond
- .apply
- Product
- CalendarSource
- Page
- .detect
- MainWindow
- Term
- .load
- .moved
- .content
- LanePalette
- emptyStore
- BoardBlock
- String
- Components.swift
- Kind
- CLIProvider
- ItemKind
- GradePart
- .body
- RowPressStyle
- CalEvent
- Item
- Main window (Week board with a fold-away desk rail)
- Calculus 1 for Honours Mathematics
- .allItems
- Package.swift
- bundle.sh
- FinalReviewTests
- Models.swift
- .changed
- makeContainer
- Kind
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
3. `d()` - 85 edges
4. `emptyStore()` - 66 edges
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

## Communities (79 total, 21 thin omitted)

### Community 0 - "AssistantTools"
Cohesion: 0.08
Nodes (20): Task 13: MCP handler, socket host, `calme-mcp` relay, SocketHost, .path, Args, AssistantTools, JSON, ProposedChange, ToolError (+12 more)

### Community 1 - ".tools"
Cohesion: 0.20
Nodes (4): args(), AssistantToolsTests, FakeClasses, object()

### Community 2 - "Pages.swift"
Cohesion: 0.09
Nodes (19): PDFKit, ItemLine, .body, AIImportPanel, HabitStrip, NoteEditor, .body, NotesPage (+11 more)

### Community 3 - "RowPressStyle"
Cohesion: 0.21
Nodes (7): ButtonStyle, .row, RowPressStyle, Sidebar, .body, TodayDayStrip, .body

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
Cohesion: 0.05
Nodes (31): BehindWindowBlur, Color, .hex, Font, HoverHighlight, Ink, .accent, .amber (+23 more)

### Community 8 - "Lane"
Cohesion: 0.16
Nodes (17): ColourBox, .body, ColourSwatches, CoursePage, .body, GradeBar, LaneEditor, MaterialsCard (+9 more)

### Community 10 - ".parse"
Cohesion: 0.10
Nodes (9): PlannerStore, Scope, day, month, someday, week, QuickAddParser, QuickAddResult (+1 more)

### Community 11 - "RemindersSync"
Cohesion: 0.13
Nodes (4): RemindersSync, .enabled, .lastSync, .linked

### Community 12 - "Review Focus"
Cohesion: 0.19
Nodes (7): Task 4: Store and term-map seed, ItemDTO, LaneDTO, SectionDTO, Seed, SeedImporter, TermDTO

### Community 13 - "AppRelease"
Cohesion: 0.18
Nodes (3): AppRelease, UpdateCheck, UpdateCheckTests

### Community 14 - "DateInterval"
Cohesion: 0.18
Nodes (5): Task 12: Assistant tools, DateInterval, FreeTime, PlannerStore, .cal

### Community 15 - ".body"
Cohesion: 0.22
Nodes (4): CalMeApp, .body, MenuBarPanel, .body

### Community 16 - "AppleIntelligenceProvider"
Cohesion: 0.15
Nodes (3): AppleIntelligenceProvider, .isAvailable, CalMeTool

### Community 17 - "CalMeCore"
Cohesion: 0.16
Nodes (4): Foundation, Testing, AllDayRowTests, UndoTests

### Community 18 - "EventDraft"
Cohesion: 0.10
Nodes (14): AddKind, assessment, section, todo, weekly, EventDraft, .isNew, EventPopover (+6 more)

### Community 19 - ".format"
Cohesion: 0.15
Nodes (11): Task 9: Main window shell, week board, desk rail, CheckRow, .body, RedTicket, .body, .ticketTitle, WeightPill, .body (+3 more)

### Community 20 - "BlockView"
Cohesion: 0.20
Nodes (8): BlockView, .body, .dayDelta, .editable, .moveGesture, .placed, .selected, .textColor

### Community 21 - "Sendable"
Cohesion: 0.29
Nodes (7): Model, Assessment, ImportedCourse, Material, Weight, MonthStats, .habitRate

### Community 22 - "AppModel"
Cohesion: 0.09
Nodes (13): AppModel, .appVersion, .inspecting, .openCourse, .page, .palette, .picked, .selectedTab (+5 more)

### Community 23 - ".deleteSelection"
Cohesion: 0.17
Nodes (3): CalMeCommands, .body, .body

### Community 24 - ".importExport"
Cohesion: 0.05
Nodes (24): CryptoKit, CalMe Implementation Plan, Global Constraints, Review Focus, Task 11: Quick add, shortcuts, settings, import, export, delete, Task 15: Finish: states, light variant, accessibility, review, DESIGN.md, Task 1: Package skeleton, app bundle, fonts, Task 3: Course codes, class events, dedupe (+16 more)

### Community 25 - "TermCalendar"
Cohesion: 0.21
Nodes (3): Task 2: Models and term math, TermCalendar, TermCalendarTests

### Community 26 - "BoardBlock"
Cohesion: 0.28
Nodes (4): .eventID, .body, BoardBlock, BoardLayout

### Community 28 - ".respond"
Cohesion: 0.14
Nodes (8): Task 14: AI panel and providers, ClaudeStream, CLIArgs, Event, error, result, text, CLIArgsTests

### Community 29 - ".apply"
Cohesion: 0.17
Nodes (5): .body, ImportError, .errorDescription, noJSON, SyllabusImport

### Community 30 - "Product"
Cohesion: 0.15
Nodes (12): Accessibility & Inclusion, Brand Commitments, Capabilities and Constraints, Evidence on Hand, Operating Context, Platform, Positioning, Product (+4 more)

### Community 31 - "CalendarSource"
Cohesion: 0.15
Nodes (4): CalendarSource, .defaultCalendarTitle, .enabledTitles, .store

### Community 32 - "Page"
Cohesion: 0.12
Nodes (17): Page, assistant, calendar, courses, .destinations, folder, goals, .icon (+9 more)

### Community 33 - ".detect"
Cohesion: 0.27
Nodes (3): CourseDetector, DetectedCourse, CourseImportTests

### Community 34 - "MainWindow"
Cohesion: 0.15
Nodes (8): EventKit, ThemedRoot, .body, MainWindow, .darkGlass, .lightGlass, .railShown, Synchronization

### Community 35 - "Term"
Cohesion: 0.08
Nodes (22): Approaches considered, CalMe design spec (2026-11-29), Constraints, Data model (from the plan, updated), Decided after plan approval, Goals, non-goals and anti-goals, Intent, Left to the builder (+14 more)

### Community 36 - ".load"
Cohesion: 0.24
Nodes (3): .efforts, CodexModels, CodexModelsTests

### Community 37 - ".moved"
Cohesion: 0.14
Nodes (6): .preview, DragMath, Edge, bottom, top, DragMathTests

### Community 38 - ".content"
Cohesion: 0.09
Nodes (17): AllDayCell, CalendarDays, .body, .colWidth, .content, DayGrid, DayHeading, DaySnap (+9 more)

### Community 43 - "Components.swift"
Cohesion: 0.08
Nodes (20): Motion, CheckBox, .body, FoldStyle, InkCheckboxStyle, InlineAdd, .body, InsertLine (+12 more)

### Community 44 - "Kind"
Cohesion: 0.14
Nodes (13): Kind, claude, codex, .effort, gemini, .hasTools, .id, .install (+5 more)

### Community 45 - "CLIProvider"
Cohesion: 0.20
Nodes (9): CLIProvider, .environment, .name, .relayPath, Status, AIAppsSettings, .body, ModelChoice (+1 more)

### Community 46 - "ItemKind"
Cohesion: 0.22
Nodes (9): ItemKind, assignment, `final`, .isGraded, midterm, quiz, section, task (+1 more)

### Community 47 - "GradePart"
Cohesion: 0.43
Nodes (4): .body, .body, GradePart, GradePartTests

### Community 48 - ".body"
Cohesion: 0.09
Nodes (22): .proposals, InkButtonStyle, RailCard, .body, MonthCell, .body, MonthView, .body (+14 more)

### Community 49 - "RowPressStyle"
Cohesion: 0.33
Nodes (5): DaySummary, .body, .greeting, EveningReview, .body

### Community 50 - "CalEvent"
Cohesion: 0.06
Nodes (25): Task 8: Theme and calendar source (app), Command, CommandPalette, .body, .recentSearches, Row, Section, .id (+17 more)

### Community 51 - "Item"
Cohesion: 0.13
Nodes (14): Goal tracker, Goal, .isDone, .liveTasks, .path, .progress, .subgoals, Item (+6 more)

### Community 59 - ".changed"
Cohesion: 0.09
Nodes (18): Global Constraints, Goal Tracker Implementation Plan, Review Focus, Task 2: Goals page and task attachment, Haptics, GoalRow, .body, GoalsPage (+10 more)

### Community 61 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, calendarBlock, classSession, graded, placed

### Community 62 - "Marks"
Cohesion: 0.27
Nodes (5): .eventDraft, .selectedEventID, Flag, Marks, MarksTests

### Community 63 - ".reloadClasses"
Cohesion: 0.18
Nodes (5): Access, denied, granted, unknown, .menu

### Community 64 - ".body"
Cohesion: 0.26
Nodes (9): .card, .fill, HourGrid, .background, .body, .dayEnd, .dayStart, NewEventBlock (+1 more)

### Community 66 - "d"
Cohesion: 0.11
Nodes (8): addItem(), emptyStore(), FreeStartTests, PlannerQueriesTests, SubtaskOrderTests, PlanningTests, d(), WodayTests

### Community 69 - ".seed"
Cohesion: 0.16
Nodes (3): Exporter, ExporterTests, GoalTests

### Community 70 - "HourGrid.swift"
Cohesion: 0.25
Nodes (3): HourGutter, .body, HourLines

### Community 75 - "seededStore"
Cohesion: 0.14
Nodes (6): require(), defaultLanesCreatedOnce(), NotionImportTests, GradedSeparationTests, seededStore(), SeedTests

### Community 82 - "AIPanel"
Cohesion: 0.22
Nodes (4): AIPanel, .body, AIProvider, AIProviders

### Community 84 - "ItemKind"
Cohesion: 0.09
Nodes (20): Tab, day, .id, month, week, Repeat, daily, monthly (+12 more)

### Community 91 - "CalMeCore"
Cohesion: 0.15
Nodes (3): CalMeCore, SwiftUI, UniformTypeIdentifiers

## Knowledge Gaps
- **159 isolated node(s):** `PackageDescription`, `FoundationModels`, `.isAvailable`, `claude`, `codex` (+154 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 397 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **21 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppModel` connect `AppModel` to `AssistantTools`, `Pages.swift`, `RowPressStyle`, `DateTimeFields.swift`, `Lane`, `Ink`, `Lane`, `RemindersSync`, `AppRelease`, `DateInterval`, `.body`, `AppleIntelligenceProvider`, `EventDraft`, `.format`, `BlockView`, `Sendable`, `.deleteSelection`, `.importExport`, `BoardBlock`, `.apply`, `CalendarSource`, `Page`, `Term`, `.content`, `LanePalette`, `Components.swift`, `CLIProvider`, `.body`, `RowPressStyle`, `CalEvent`, `Item`, `Models.swift`, `.changed`, `Marks`, `.reloadClasses`, `.body`, `AppleIntelligenceProvider.swift`, `.deleteSelection`, `AIPanel`, `ItemKind`?**
  _High betweenness centrality (0.267) - this node is a cross-community bridge._
- **Are the 72 inferred relationships involving `AppModel` (e.g. with `Task 9: Main window shell, week board, desk rail` and `.proposals`) actually correct?**
  _`AppModel` has 72 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `FoundationModels`, `.isAvailable` to the rest of the system?**
  _159 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AssistantTools` be split into smaller, more focused modules?**
  _Cohesion score 0.07660455486542443 - nodes in this community are weakly interconnected._
- **Why does `Item` connect `Item` to `AssistantTools`, `Pages.swift`, `RowPressStyle`, `DateTimeFields.swift`, `Lane`, `Lane`, `PlannerStore`, `.parse`, `RemindersSync`, `Review Focus`, `DateInterval`, `EventDraft`, `.format`, `BlockView`, `AppModel`, `.deleteSelection`, `.importExport`, `BoardBlock`, `PlannerStore`, `.apply`, `CalendarSource`, `MainWindow`, `Term`, `BoardBlock`, `Components.swift`, `ItemKind`, `.body`, `RowPressStyle`, `CalEvent`, `.allItems`, `Models.swift`, `.changed`, `.reloadClasses`, `.body`, `d`, `.blocks`, `ItemKind`?**
  _High betweenness centrality (0.186) - this node is a cross-community bridge._
- **Are the 22 inferred relationships involving `Item` (e.g. with `Data model (from the plan, updated)` and `Goal tracker`) actually correct?**
  _`Item` has 22 INFERRED edges - model-reasoned connections that need verification._
- **Should `Pages.swift` be split into smaller, more focused modules?**
  _Cohesion score 0.0946969696969697 - nodes in this community are weakly interconnected._