# Graph Report - cal-me  (2026-12-11)

## Corpus Check
- 96 files · ~87,707 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 2, .csv 2, .icns 1)

## Summary
- 1581 nodes · 4168 edges · 83 communities (67 shown, 16 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 751 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `a49dc94b`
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
- require
- .parse
- RemindersSync
- Review Focus
- AppRelease
- PlannerStore
- LanePalette
- .load
- CalMeCore
- ev
- Components.swift
- BlockView
- .detect
- AppModel
- .deleteSelection
- .importExport
- TermCalendar
- Sendable
- PlannerStore
- .respond
- .apply
- Product
- CalendarSource
- Page
- AppleIntelligenceProvider
- MainWindow
- .add
- AddWithDetails
- .moved
- .content
- RowPressStyle
- emptyStore
- BoardBlock
- CalMeApp
- CalEvent
- Kind
- TimeBlock
- PlannerStore
- .normalize
- View
- RowPressStyle
- CalEvent
- GradePart
- Main window (Week board with a fold-away desk rail)
- Calculus 1 for Honours Mathematics
- SettingsView.swift
- Package.swift
- bundle.sh
- CalMe design spec (2026-11-29)
- SwiftData
- ClassKind
- InkButtonStyle
- .tasks
- Marks
- ReviewPage
- .body
- SearchHit
- d
- .blocks
- .reloadClasses
- .body
- draw
- .step
- BoardBlock
- .eventCard
- seededStore
- .parse
- SocketHost.swift
- GridDrop
- AIPanel
- Scope
- Scope
- SwiftUI

## God Nodes (most connected - your core abstractions)
1. `AppModel` - 167 edges
2. `Item` - 119 edges
3. `d()` - 85 edges
4. `emptyStore()` - 60 edges
5. `CalMeCore` - 53 edges
6. `CalEvent` - 45 edges
7. `addItem()` - 42 edges
8. `Ink` - 41 edges
9. `Lane` - 41 edges
10. `BlockView` - 33 edges

## Surprising Connections (you probably didn't know these)
- `Task 5: Planner queries and rollover` --references--> `TermCalendar`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMeCore/TermCalendar.swift
- `Task 14: AI panel and providers` --references--> `AppleIntelligenceProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/AppleIntelligenceProvider.swift
- `Task 14: AI panel and providers` --references--> `CLIProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/CLIProvider.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `AppModel`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AppModel.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `Ink`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Theme.swift

## Import Cycles
- None detected.

## Communities (83 total, 16 thin omitted)

### Community 0 - ".run"
Cohesion: 0.07
Nodes (21): Task 13: MCP handler, socket host, `calme-mcp` relay, Task 14: AI panel and providers, SocketHost, .path, Args, AssistantTools, JSON, ProposedChange (+13 more)

### Community 1 - ".tools"
Cohesion: 0.20
Nodes (4): args(), AssistantToolsTests, FakeClasses, object()

### Community 2 - "Pages.swift"
Cohesion: 0.13
Nodes (12): PDFKit, AIImportPanel, HabitStrip, HabitTile, NoteEditor, OptionalListDrop, TaskGroup, .adopt (+4 more)

### Community 3 - ".format"
Cohesion: 0.14
Nodes (12): CheckRow, .body, .body, BlockTimePicker, .body, .body, .body, .body (+4 more)

### Community 4 - "Design System: CalMe"
Cohesion: 0.06
Nodes (31): Buttons (InkButtonStyle), Checklist rows (CheckRow + InkCheckboxStyle), Clickable rows, cards and pills (RowPressStyle + hoverHighlight), Colors, Components, Contrast (computed, WCAG 2), Course Lanes, Day columns (DayColumn) (+23 more)

### Community 5 - "DateTimeFields.swift"
Cohesion: 0.07
Nodes (29): AddKind, assessment, section, todo, weekly, EventDraft, .isNew, PillPressStyle (+21 more)

### Community 6 - "Lane"
Cohesion: 0.18
Nodes (6): Habit, Note, PlannerStore, .cal, UpcomingDay, .id

### Community 7 - "Ink"
Cohesion: 0.06
Nodes (30): BehindWindowBlur, Color, .hex, Font, Haptics, HoverHighlight, Ink, .accent (+22 more)

### Community 8 - "Lane"
Cohesion: 0.21
Nodes (10): ColourBox, .body, ColourSwatches, CoursePage, LaneEditor, MaterialsCard, .body, FolderFilter (+2 more)

### Community 9 - "require"
Cohesion: 0.15
Nodes (3): require(), FinalReviewTests, NotionImportTests

### Community 10 - ".parse"
Cohesion: 0.13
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
Cohesion: 0.18
Nodes (5): Task 12: Assistant tools, DateInterval, FreeTime, PlannerStore, .cal

### Community 16 - ".load"
Cohesion: 0.24
Nodes (3): .efforts, CodexModels, CodexModelsTests

### Community 17 - "CalMeCore"
Cohesion: 0.14
Nodes (5): CalMeCore, Testing, AllDayRowTests, defaultLanesCreatedOnce(), UndoTests

### Community 18 - "ev"
Cohesion: 0.23
Nodes (4): Task 8: Theme and calendar source (app), EventDeduper, CalEventTests, ev()

### Community 19 - "Components.swift"
Cohesion: 0.09
Nodes (25): Task 9: Main window shell, week board, desk rail, InkCheckboxStyle, InsertLine, .body, ItemLine, LinkHeading, ListDrop, PopoverCard (+17 more)

### Community 20 - "BlockView"
Cohesion: 0.18
Nodes (11): BlockView, .body, .card, .dayDelta, .editable, .fill, .moveGesture, .placed (+3 more)

### Community 21 - ".detect"
Cohesion: 0.27
Nodes (3): CourseDetector, DetectedCourse, CourseImportTests

### Community 22 - "AppModel"
Cohesion: 0.09
Nodes (20): AppModel, .appVersion, .inspecting, .openCourse, .page, .palette, .picked, .selectedTab (+12 more)

### Community 23 - ".deleteSelection"
Cohesion: 0.17
Nodes (3): .body, CalMeCommands, .body

### Community 25 - "TermCalendar"
Cohesion: 0.21
Nodes (3): Task 2: Models and term math, TermCalendar, TermCalendarTests

### Community 26 - "Sendable"
Cohesion: 0.24
Nodes (10): Kind, calendarBlock, classSession, graded, placed, Model, Assessment, ImportedCourse (+2 more)

### Community 28 - ".respond"
Cohesion: 0.14
Nodes (7): ClaudeStream, CLIArgs, Event, error, result, text, CLIArgsTests

### Community 29 - ".apply"
Cohesion: 0.17
Nodes (6): CourseLink, .stored, ImportError, .errorDescription, noJSON, SyllabusImport

### Community 30 - "Product"
Cohesion: 0.15
Nodes (12): Accessibility & Inclusion, Brand Commitments, Capabilities and Constraints, Evidence on Hand, Operating Context, Platform, Positioning, Product (+4 more)

### Community 31 - "CalendarSource"
Cohesion: 0.13
Nodes (8): Access, denied, granted, unknown, CalendarSource, .defaultCalendarTitle, .enabledTitles, .store

### Community 32 - "Page"
Cohesion: 0.12
Nodes (16): Page, assistant, calendar, courses, .destinations, folder, .icon, .id (+8 more)

### Community 33 - "AppleIntelligenceProvider"
Cohesion: 0.17
Nodes (3): AppleIntelligenceProvider, .isAvailable, CalMeTool

### Community 34 - "MainWindow"
Cohesion: 0.18
Nodes (7): EventKit, ThemedRoot, .body, MainWindow, .darkGlass, .lightGlass, .railShown

### Community 35 - ".add"
Cohesion: 0.36
Nodes (3): TermCell, TermWeekRow, .body

### Community 36 - "AddWithDetails"
Cohesion: 0.21
Nodes (3): AddWithDetails, ItemInspector, QuickDetails

### Community 37 - ".moved"
Cohesion: 0.14
Nodes (6): .preview, DragMath, Edge, bottom, top, DragMathTests

### Community 38 - ".content"
Cohesion: 0.09
Nodes (19): AllDayCell, CalendarDays, .body, .colWidth, .content, DayGrid, DayHeading, DaySnap (+11 more)

### Community 39 - "RowPressStyle"
Cohesion: 0.09
Nodes (17): ButtonStyle, .row, RowPressStyle, CheckBox, .body, FoldStyle, InlineAdd, .body (+9 more)

### Community 42 - "CalMeApp"
Cohesion: 0.20
Nodes (6): CalMe Implementation Plan, Global Constraints, Task 1: Package skeleton, app bundle, fonts, CalMeApp, CalMeCore, versionIsSet()

### Community 43 - "CalEvent"
Cohesion: 0.29
Nodes (4): CalEvent, .classKind, .component, .displayTitle

### Community 44 - "Kind"
Cohesion: 0.10
Nodes (20): CLIProvider, .environment, .name, .relayPath, Kind, claude, codex, .effort (+12 more)

### Community 45 - "TimeBlock"
Cohesion: 0.26
Nodes (6): .term, .allBlocks, Term, .calendar, TimeBlock, .end

### Community 46 - "PlannerStore"
Cohesion: 0.15
Nodes (4): MonthStats, .habitRate, PlannerStore, .cal

### Community 47 - ".normalize"
Cohesion: 0.17
Nodes (9): Review Focus, Task 15: Finish: states, light variant, accessibility, review, DESIGN.md, Task 3: Course codes, class events, dedupe, Task 5: Planner queries and rollover, Task 6: Quick-add parser, Task 7: Notion export import and all-day conversion, .color, .courseCode (+1 more)

### Community 48 - "View"
Cohesion: 0.18
Nodes (10): WhiteboardBackground, .body, MonthView, TrashPage, CoursesPage, NotesPage, TodayPage, Rail (+2 more)

### Community 49 - "RowPressStyle"
Cohesion: 0.33
Nodes (4): DaySummary, .body, .greeting, EveningReview

### Community 50 - "CalEvent"
Cohesion: 0.11
Nodes (15): Tab, day, .id, month, week, Command, CommandPalette, .body (+7 more)

### Community 51 - "GradePart"
Cohesion: 0.17
Nodes (10): GradeBar, .body, .body, GradePart, LaneKind, club, course, personal (+2 more)

### Community 54 - "SettingsView.swift"
Cohesion: 0.24
Nodes (8): AIAppsSettings, .body, CalendarSettings, GeneralSettings, .body, SettingsView, .body, UniformTypeIdentifiers

### Community 57 - "CalMe design spec (2026-11-29)"
Cohesion: 0.22
Nodes (8): Approaches considered, CalMe design spec (2026-11-29), Constraints, Data model (from the plan, updated), Decided after plan approval, Goals, non-goals and anti-goals, Intent, Left to the builder

### Community 58 - "SwiftData"
Cohesion: 0.16
Nodes (5): Foundation, FoundationModels, Observation, SwiftData, SubtaskOrderTests

### Community 59 - "ClassKind"
Cohesion: 0.29
Nodes (7): ClassKind, lab, lecture, other, otherClass, seminar, tutorial

### Community 60 - "InkButtonStyle"
Cohesion: 0.12
Nodes (10): .proposals, InkButtonStyle, .body, .body, PeriodHeader, .body, .dayNavigation, .navigation (+2 more)

### Community 61 - ".tasks"
Cohesion: 0.33
Nodes (3): CryptoKit, Task 11: Quick add, shortcuts, settings, import, export, delete, AllDayConverter

### Community 62 - "Marks"
Cohesion: 0.27
Nodes (5): .eventDraft, .selectedEventID, Flag, Marks, MarksTests

### Community 64 - ".body"
Cohesion: 0.18
Nodes (11): DraftGate, .body, HourGrid, .background, .body, .dayEnd, .dayStart, HourGutter (+3 more)

### Community 65 - "SearchHit"
Cohesion: 0.33
Nodes (6): SearchHit, habit, .id, item, lane, note

### Community 66 - "d"
Cohesion: 0.12
Nodes (7): addItem(), emptyStore(), FreeStartTests, PlannerQueriesTests, PlanningTests, d(), WodayTests

### Community 68 - ".reloadClasses"
Cohesion: 0.12
Nodes (5): Clip, .menu, TodayDayStrip, .body, .body

### Community 69 - ".body"
Cohesion: 0.14
Nodes (5): DataSettings, .body, JSONDoc, .readableContentTypes, Exporter

### Community 71 - "draw"
Cohesion: 0.17
Nodes (3): AppKit, draw(), Synchronization

### Community 72 - ".step"
Cohesion: 0.25
Nodes (3): SetupSteps, .body, TermCard

### Community 73 - "BoardBlock"
Cohesion: 0.28
Nodes (4): .eventID, .body, BoardBlock, BoardLayout

### Community 75 - "seededStore"
Cohesion: 0.12
Nodes (5): makeContainer(), ExporterTests, GradedSeparationTests, seededStore(), SeedTests

### Community 82 - "AIPanel"
Cohesion: 0.22
Nodes (4): AIPanel, .body, AIProvider, AIProviders

### Community 83 - "Scope"
Cohesion: 0.40
Nodes (5): Scope, day, month, someday, week

### Community 84 - "Scope"
Cohesion: 0.10
Nodes (19): Repeat, daily, monthly, never, weekly, yearly, ItemKind, assignment (+11 more)

### Community 91 - "SwiftUI"
Cohesion: 0.11
Nodes (5): Array, MonthCell, TopBar, .lightGlass, SwiftUI

## Knowledge Gaps
- **155 isolated node(s):** `PackageDescription`, `FoundationModels`, `.isAvailable`, `claude`, `codex` (+150 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 390 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppModel` connect `AppModel` to `.run`, `Pages.swift`, `.format`, `DateTimeFields.swift`, `Lane`, `Lane`, `RemindersSync`, `AppRelease`, `PlannerStore`, `LanePalette`, `Components.swift`, `BlockView`, `.deleteSelection`, `Sendable`, `CalendarSource`, `Page`, `AppleIntelligenceProvider`, `AddWithDetails`, `.content`, `RowPressStyle`, `CalMeApp`, `CalEvent`, `Kind`, `TimeBlock`, `.normalize`, `CalEvent`, `SwiftData`, `InkButtonStyle`, `Marks`, `ReviewPage`, `.body`, `.reloadClasses`, `.body`, `.step`, `BoardBlock`, `.eventCard`, `AIPanel`?**
  _High betweenness centrality (0.265) - this node is a cross-community bridge._
- **Are the 70 inferred relationships involving `AppModel` (e.g. with `Task 9: Main window shell, week board, desk rail` and `.proposals`) actually correct?**
  _`AppModel` has 70 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `FoundationModels`, `.isAvailable` to the rest of the system?**
  _155 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `.run` be split into smaller, more focused modules?**
  _Cohesion score 0.0699099099099099 - nodes in this community are weakly interconnected._
- **Why does `Item` connect `Components.swift` to `.run`, `Pages.swift`, `.format`, `DateTimeFields.swift`, `Lane`, `Lane`, `.parse`, `RemindersSync`, `Review Focus`, `PlannerStore`, `BlockView`, `AppModel`, `.importExport`, `PlannerStore`, `.apply`, `CalendarSource`, `MainWindow`, `AddWithDetails`, `RowPressStyle`, `BoardBlock`, `TimeBlock`, `PlannerStore`, `View`, `RowPressStyle`, `CalEvent`, `CalMe design spec (2026-11-29)`, `SwiftData`, `.body`, `SearchHit`, `d`, `.blocks`, `.reloadClasses`, `BoardBlock`, `Scope`, `Scope`?**
  _High betweenness centrality (0.173) - this node is a cross-community bridge._
- **Are the 21 inferred relationships involving `Item` (e.g. with `Data model (from the plan, updated)` and `.syncBlocks()`) actually correct?**
  _`Item` has 21 INFERRED edges - model-reasoned connections that need verification._
- **Should `Pages.swift` be split into smaller, more focused modules?**
  _Cohesion score 0.12987012987012986 - nodes in this community are weakly interconnected._