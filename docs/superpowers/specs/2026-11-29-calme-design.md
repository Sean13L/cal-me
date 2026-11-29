# CalMe design spec (2026-11-29)

Approved plan: `~/.claude/plans/analyze-my-notion-and-spicy-castle-of-b037a360-6387-4ea1-af3a-8739de76216f.md`. This spec records that plan plus the decisions made after approval. Product truth is in `PRODUCT.md`; the main window's direction contract is in `.impeccable/surfaces/sources-calme-views-mainwindow-swift.md`.

## Intent

A single local, native macOS app that replaces switching between Apple Calendar (classes, time blocks), the Notion Student Planner (course pages, deadlines, to-dos) and the Fall 2026 Term Map (week-by-course checklists). Woday's planner mechanics, organized around the academic term. Lightweight and functional first.

## Goals, non-goals and anti-goals

- **Goals**:
  - See the week and tick things off in one window.
  - Time-block around the fixed classes.
  - Have day, week, month and someday task lists.
  - See any task's course context in one click.
  - Use the AI Sean already has.
- **Non-goals for v1**: habits, collections, files, a block editor, analytics, third-party sync, iCloud, iOS, widgets, writing back to Apple Calendar.
- **Anti-goals (a failure even if it works)**:
  - It gets heavier than the tools it replaces.
  - Classes appear twice.
  - Red is used for anything other than graded work.
  - Tasks lose their course context.
  - The AI changes data without approval.

## Constraints

macOS 27, Swift 6.4, SwiftPM with zero third-party dependencies, local single user, no stored API keys. The CLI build produces `build/CalMe.app` through `scripts/bundle.sh`.

## Approaches considered

| Decision | Options | Picked | Why |
|---|---|---|---|
| Data home | App is home / two-way Notion / two-way everything | **App is home** (Sean) | Lightest, and sync conflicts disappear |
| App type | Native SwiftUI / local web / Tauri | **Native SwiftUI** (Sean) | EventKit, FoundationModels, instant start |
| AI | Apple on-device / Ollama / both | **The AI already installed** (Sean): Claude Code CLI, Codex CLI, Claude.app, ChatGPT.app via MCP, plus Apple Intelligence | Nothing to install, no keys |
| Look | Warm paper / term-map whiteboard / plain Woday | **Term-map whiteboard** (Sean) | |
| Main window | Round 1: week whiteboard / notebook spread / day desk. Round 2 (Sean's steer "week whiteboard + day desk"): board with tray / desk shell / board with rail | **Board with a fold-away rail** (Sean) | Seven days at a glance, the desk's working cards beside them |

## Decided after plan approval

- **Multiple terms.** A term switcher; each term owns its courses, week grid and archive. Fall 2026 is the first, 1B in Winter 2027 next. (Sean)
- **Lanes beyond courses**: clubs/extracurriculars, personal, work. Each is a lane with a colour, like a course without the syllabus fields. (Sean)
- **Main window shell** (from the chosen sketch `.impeccable/mocks/decision/board-rail.html`):
  - Top bar: wordmark, Today/Week/Month/Term tabs, period title in blue hand, quick add, Ask AI, rail fold.
  - Center: the selected view.
  - Right rail (352 pt, folds to the edge): From yesterday, Today, Coming up.
  - Courses and lanes are reached through Term and the course pages, so there is no permanent sidebar.
- **Colour roles** (binding):
  - Blue = week and day heads.
  - Red = graded only.
  - Green = ticks only.
  - Amber = today and rollover only.
  - Course fills: MATH 137 orange, MATH 135 violet, **CS 135 teal** (its Notion red is not used, so red stays reserved for graded), DATSC 101 tan, ECON 101 pink, clubs slate.
  - A solid fill is a class; a dashed outline is your own block.
- **Class labels are normalized**: `MATH137 - LEC 005` → "MATH137 lecture", `TUT` → "tutorial".
- **No progress rings** (the craft floor bans them). Progress is plain text, such as "3 of 7 done".
- **Fonts**: Patrick Hand (heads and ticks) and Atkinson Hyperlegible (body and times), both OFL, bundled with their licenses.
- DESIGN.md is written from the built SwiftUI app at finish, not before.

## Data model (from the plan, updated)

- `Term`: name, start date, reading-week and exam-week indexes, archived flag.
- `Lane`: kind (course / club / personal / work), code, name, colour, term (courses only), meeting text, grade components, rules Markdown, links.
- `Item`:
  - kind (task / assignment / quiz / test / midterm / final / section)
  - lane, title, weight text, coverage
  - due, dueHasTime, scope (day / week / month / someday)
  - blockStart, blockMinutes
  - status, parent, notes, sortIndex
  - source + externalId (for idempotent import)
- `Settings`: day start and end, auto-rollover, visible calendars, rail folded.

## Left to the builder

Exact SwiftUI view decomposition, the persistence layer details, the MCP JSON-RPC framing, the Notion CSV column mapping (read from a real export), the light-variant palette (derive from the term map's light tokens), empty, loading and error states for each region, and the keyboard map beyond ⌘1–4, ⌘N and ⇧⌘A.
