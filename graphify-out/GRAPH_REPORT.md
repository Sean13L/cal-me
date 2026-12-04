# Graph Report - cal-me  (2026-12-03)

## Corpus Check
- 95 files · ~84,913 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 2, .csv 2, .icns 1)

## Summary
- 1540 nodes · 4188 edges · 75 communities (59 shown, 16 thin omitted)
- Extraction: 80% EXTRACTED · 20% INFERRED · 0% AMBIGUOUS · INFERRED: 831 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `a087b9e1`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .run
- .tools
- View
- ScrollMirror
- Design System: CalMe
- DateTimeFields.swift
- PlannerStore
- Seed
- .body
- ImportError
- RowDrop
- RemindersSync
- Lane
- AppRelease
- CalendarSource
- LanePalette
- .load
- CalMeCore
- CalendarSource.swift
- Components.swift
- BlockView
- .detect
- AppModel
- ItemKind
- .importExport
- Kind
- Sendable
- TermCalendar
- .respond
- .apply
- Product
- CheckRow
- Page
- MonthCell
- seededStore
- Lane
- AddWithDetails
- .moved
- .content
- AIPanel.swift
- .handler
- .parse
- SwiftUI
- Access
- require
- Item
- d
- EventDraft
- RowPressStyle
- CommandPalette
- RowPressStyle
- Main window (Week board with a fold-away desk rail)
- Calculus 1 for Honours Mathematics
- Package.swift
- bundle.sh
- draw
- .body
- .changed
- Marks
- .format
- ev
- .dayList
- .blocks
- CalMe design spec (2026-11-29)
- Ink
- HourGrid.swift
- DateInterval
- SocketHost.swift
- Foundation
- CalEvent
- GridDrop
- AddKind
- AIPanel
- ClassKind
- .body

## God Nodes (most connected - your core abstractions)
1. `AppModel` - 162 edges
2. `Item` - 111 edges
3. `PlannerStore` - 96 edges
4. `d()` - 80 edges
5. `emptyStore()` - 55 edges
6. `CalMeCore` - 52 edges
7. `CalEvent` - 45 edges
8. `Ink` - 41 edges
9. `Lane` - 41 edges
10. `addItem()` - 38 edges

## Surprising Connections (you probably didn't know these)
- `Task 14: AI panel and providers` --references--> `CLIProvider`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AI/CLIProvider.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `AppModel`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/AppModel.swift
- `Task 1: Package skeleton, app bundle, fonts` --references--> `CalMeApp`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/CalMeApp.swift
- `Task 9: Main window shell, week board, desk rail` --references--> `Ink`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Theme.swift
- `Task 10: Today, Month, Term views, course page, inspector, inbox` --references--> `HourGrid`  [INFERRED]
  docs/superpowers/plans/2026-11-29-calme.md → Sources/CalMe/Views/HourGrid.swift

## Import Cycles
- None detected.

## Communities (75 total, 16 thin omitted)

### Community 0 - ".run"
Cohesion: 0.08
Nodes (20): Task 13: MCP handler, socket host, `calme-mcp` relay, SocketHost, .path, Args, AssistantTools, JSON, ProposedChange, ToolError (+12 more)

### Community 1 - ".tools"
Cohesion: 0.24
Nodes (4): args(), AssistantToolsTests, FakeClasses, object()

### Community 2 - "View"
Cohesion: 0.09
Nodes (24): PDFKit, ItemLine, .body, CoursesPage, .body, FolderFilter, .body, HabitStrip (+16 more)

### Community 4 - "Design System: CalMe"
Cohesion: 0.06
Nodes (31): Buttons (InkButtonStyle), Checklist rows (CheckRow + InkCheckboxStyle), Clickable rows, cards and pills (RowPressStyle + hoverHighlight), Colors, Components, Contrast (computed, WCAG 2), Course Lanes, Day columns (DayColumn) (+23 more)

### Community 5 - "DateTimeFields.swift"
Cohesion: 0.15
Nodes (19): PillPressStyle, BlockTimePicker, .body, DayField, .body, DayPopover, .body, DueFields (+11 more)

### Community 6 - "PlannerStore"
Cohesion: 0.06
Nodes (19): Task 12: Assistant tools, BoardLayout, FreeTime, .cal, PlannerStore, MonthStats, .habitRate, .cal (+11 more)

### Community 7 - "Seed"
Cohesion: 0.18
Nodes (5): ItemDTO, LaneDTO, SectionDTO, Seed, TermDTO

### Community 8 - ".body"
Cohesion: 0.25
Nodes (7): ColourBox, .body, ColourSwatches, .body, CoursePage, .body, LaneEditor

### Community 9 - "ImportError"
Cohesion: 0.29
Nodes (4): ImportError, .errorDescription, noJSON, SyllabusImport

### Community 10 - "RowDrop"
Cohesion: 0.13
Nodes (6): InsertLine, .body, ListDrop, ReorderDrop, RowDrop, .adopt

### Community 11 - "RemindersSync"
Cohesion: 0.15
Nodes (3): RemindersSync, .enabled, .lastSync

### Community 12 - "Lane"
Cohesion: 0.12
Nodes (11): GradeBar, .body, .body, GradePart, Lane, LaneKind, club, course (+3 more)

### Community 13 - "AppRelease"
Cohesion: 0.18
Nodes (3): AppRelease, UpdateCheck, UpdateCheckTests

### Community 14 - "CalendarSource"
Cohesion: 0.15
Nodes (4): CalendarSource, .defaultCalendarTitle, .enabledTitles, .store

### Community 16 - ".load"
Cohesion: 0.24
Nodes (3): .efforts, CodexModels, CodexModelsTests

### Community 17 - "CalMeCore"
Cohesion: 0.17
Nodes (3): CalMeCore, Testing, AllDayRowTests

### Community 19 - "Components.swift"
Cohesion: 0.16
Nodes (13): CheckBox, .body, FoldStyle, InkButtonStyle, InkCheckboxStyle, InlineAdd, .body, LinkHeading (+5 more)

### Community 20 - "BlockView"
Cohesion: 0.14
Nodes (13): BlockView, .body, .card, .dayDelta, .editable, .eventID, .fill, .menu (+5 more)

### Community 21 - ".detect"
Cohesion: 0.21
Nodes (3): CourseDetector, DetectedCourse, CourseImportTests

### Community 22 - "AppModel"
Cohesion: 0.06
Nodes (22): .proposals, AppModel, .appVersion, .inspecting, .openCourse, .page, .picked, .selectedTab (+14 more)

### Community 23 - "ItemKind"
Cohesion: 0.08
Nodes (25): Repeat, daily, monthly, never, weekly, yearly, ItemKind, assignment (+17 more)

### Community 24 - ".importExport"
Cohesion: 0.07
Nodes (19): CryptoKit, CalMe Implementation Plan, Global Constraints, Review Focus, Task 11: Quick add, shortcuts, settings, import, export, delete, Task 15: Finish: states, light variant, accessibility, review, DESIGN.md, Task 1: Package skeleton, app bundle, fonts, Task 3: Course codes, class events, dedupe (+11 more)

### Community 25 - "Kind"
Cohesion: 0.05
Nodes (35): CLIProvider, .environment, .name, .relayPath, Kind, claude, codex, .effort (+27 more)

### Community 26 - "Sendable"
Cohesion: 0.24
Nodes (10): Kind, calendarBlock, classSession, graded, placed, Model, Assessment, ImportedCourse (+2 more)

### Community 27 - "TermCalendar"
Cohesion: 0.21
Nodes (3): Task 2: Models and term math, TermCalendar, TermCalendarTests

### Community 28 - ".respond"
Cohesion: 0.08
Nodes (10): Task 14: AI panel and providers, AppleIntelligenceProvider, .isAvailable, CalMeTool, ClaudeStream, CLIArgs, Event, error (+2 more)

### Community 29 - ".apply"
Cohesion: 0.28
Nodes (4): MaterialsCard, .body, CourseLink, .stored

### Community 30 - "Product"
Cohesion: 0.15
Nodes (12): Accessibility & Inclusion, Brand Commitments, Capabilities and Constraints, Evidence on Hand, Operating Context, Platform, Positioning, Product (+4 more)

### Community 31 - "CheckRow"
Cohesion: 0.20
Nodes (8): Task 9: Main window shell, week board, desk rail, CheckRow, .body, RedTicket, .body, .ticketTitle, WeightPill, .body

### Community 32 - "Page"
Cohesion: 0.12
Nodes (16): Page, assistant, calendar, courses, .destinations, folder, .icon, .id (+8 more)

### Community 33 - "MonthCell"
Cohesion: 0.33
Nodes (4): MonthCell, .body, MonthView, .body

### Community 34 - "seededStore"
Cohesion: 0.19
Nodes (4): defaultLanesCreatedOnce(), ExporterTests, seededStore(), SeedTests

### Community 35 - "Lane"
Cohesion: 0.36
Nodes (3): TermCell, TermWeekRow, .body

### Community 36 - "AddWithDetails"
Cohesion: 0.21
Nodes (3): AddWithDetails, ItemInspector, QuickDetails

### Community 37 - ".moved"
Cohesion: 0.14
Nodes (6): .preview, DragMath, Edge, bottom, top, DragMathTests

### Community 38 - ".content"
Cohesion: 0.13
Nodes (17): AllDayCell, CalendarDays, .body, .colWidth, .content, DayGrid, DayHeading, DaySnap (+9 more)

### Community 41 - ".parse"
Cohesion: 0.16
Nodes (4): text, QuickAddParser, QuickAddResult, QuickAddParserTests

### Community 42 - "SwiftUI"
Cohesion: 0.14
Nodes (8): ThemedRoot, .body, MainWindow, .darkGlass, .lightGlass, TopBar, .lightGlass, SwiftUI

### Community 43 - "Access"
Cohesion: 0.50
Nodes (4): Access, denied, granted, unknown

### Community 45 - "Item"
Cohesion: 0.10
Nodes (15): Data model (from the plan, updated), .term, .body, TermLine, .body, .body, Item, .allBlocks (+7 more)

### Community 46 - "d"
Cohesion: 0.12
Nodes (7): FinalReviewTests, addItem(), emptyStore(), PlannerQueriesTests, PlanningTests, d(), WodayTests

### Community 47 - "EventDraft"
Cohesion: 0.13
Nodes (9): EventDraft, .isNew, EventPopover, .body, .color, .keepingLength, .openTasks, .readOnly (+1 more)

### Community 49 - "RowPressStyle"
Cohesion: 0.24
Nodes (7): DaySummary, .body, .greeting, EveningReview, .body, TodayDayStrip, .body

### Community 50 - "CommandPalette"
Cohesion: 0.11
Nodes (15): Tab, day, .id, month, week, Command, CommandPalette, .body (+7 more)

### Community 51 - "RowPressStyle"
Cohesion: 0.26
Nodes (5): ButtonStyle, .row, RowPressStyle, Sidebar, .body

### Community 61 - ".changed"
Cohesion: 0.30
Nodes (4): .palette, .body, .body, .body

### Community 62 - "Marks"
Cohesion: 0.27
Nodes (5): .eventDraft, .selectedEventID, Flag, Marks, MarksTests

### Community 63 - ".format"
Cohesion: 0.30
Nodes (5): .body, .body, .body, .body, TimeCopy

### Community 64 - "ev"
Cohesion: 0.23
Nodes (4): Task 8: Theme and calendar source (app), EventDeduper, CalEventTests, ev()

### Community 66 - ".dayList"
Cohesion: 0.12
Nodes (4): Task 10: Today, Month, Term views, course page, inspector, inbox, Task 5: Planner queries and rollover, FreeStartTests, GradedSeparationTests

### Community 68 - "CalMe design spec (2026-11-29)"
Cohesion: 0.25
Nodes (7): Approaches considered, CalMe design spec (2026-11-29), Constraints, Decided after plan approval, Goals, non-goals and anti-goals, Intent, Left to the builder

### Community 69 - "Ink"
Cohesion: 0.05
Nodes (32): BehindWindowBlur, Color, .hex, Font, Haptics, HoverHighlight, Ink, .accent (+24 more)

### Community 70 - "HourGrid.swift"
Cohesion: 0.16
Nodes (10): DraftGate, .body, HourGrid, .background, .body, HourGutter, .body, HourLines (+2 more)

### Community 75 - "Foundation"
Cohesion: 0.16
Nodes (4): Foundation, FoundationModels, Observation, SwiftData

### Community 77 - "CalEvent"
Cohesion: 0.31
Nodes (5): CalEvent, .classKind, .component, .courseCode, .displayTitle

### Community 81 - "AddKind"
Cohesion: 0.29
Nodes (5): AddKind, assessment, section, todo, weekly

### Community 82 - "AIPanel"
Cohesion: 0.19
Nodes (4): AIPanel, .body, AIProvider, AIImportPanel

### Community 83 - "ClassKind"
Cohesion: 0.29
Nodes (7): ClassKind, lab, lecture, other, otherClass, seminar, tutorial

### Community 84 - ".body"
Cohesion: 0.22
Nodes (8): .body, ReviewPage, .body, TrashPage, UpcomingPage, .body, TermView, .body

## Knowledge Gaps
- **149 isolated node(s):** `PackageDescription`, `FoundationModels`, `.isAvailable`, `claude`, `codex` (+144 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 376 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppModel` connect `AppModel` to `.run`, `View`, `DateTimeFields.swift`, `PlannerStore`, `Seed`, `.body`, `RowDrop`, `RemindersSync`, `Lane`, `AppRelease`, `CalendarSource`, `Components.swift`, `BlockView`, `.importExport`, `Kind`, `Sendable`, `.respond`, `CheckRow`, `Page`, `MonthCell`, `AddWithDetails`, `.content`, `Item`, `EventDraft`, `RowPressStyle`, `CommandPalette`, `RowPressStyle`, `.body`, `.changed`, `Marks`, `.format`, `Ink`, `HourGrid.swift`, `DateInterval`, `Foundation`, `CalEvent`, `.body`?**
  _High betweenness centrality (0.275) - this node is a cross-community bridge._
- **Are the 69 inferred relationships involving `AppModel` (e.g. with `Task 9: Main window shell, week board, desk rail` and `.proposals`) actually correct?**
  _`AppModel` has 69 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `FoundationModels`, `.isAvailable` to the rest of the system?**
  _149 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `.run` be split into smaller, more focused modules?**
  _Cohesion score 0.0784313725490196 - nodes in this community are weakly interconnected._
- **Why does `Item` connect `Item` to `.run`, `View`, `DateTimeFields.swift`, `PlannerStore`, `Seed`, `RowDrop`, `RemindersSync`, `Lane`, `CalendarSource`, `BlockView`, `AppModel`, `ItemKind`, `.importExport`, `.apply`, `CheckRow`, `seededStore`, `AddWithDetails`, `d`, `EventDraft`, `RowPressStyle`, `CommandPalette`, `RowPressStyle`, `.body`, `.changed`, `.format`, `.dayList`, `.blocks`, `DateInterval`?**
  _High betweenness centrality (0.101) - this node is a cross-community bridge._
- **Are the 19 inferred relationships involving `Item` (e.g. with `Data model (from the plan, updated)` and `.syncBlocks()`) actually correct?**
  _`Item` has 19 INFERRED edges - model-reasoned connections that need verification._
- **Should `View` be split into smaller, more focused modules?**
  _Cohesion score 0.09191919191919191 - nodes in this community are weakly interconnected._