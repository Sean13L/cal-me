# Goal Tracker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Goals page with nested sub-goals and attached tasks, showing progress.

**Architecture:** A new SwiftData `Goal` model and an optional `Item.goal` link. Tasks are otherwise unchanged.

**Tech Stack:** Swift, SwiftUI, SwiftData, Swift Testing (`swift test`). No new dependencies.

**Spec:** `docs/superpowers/specs/2026-12-24-goal-tracker-design.md`

## Global Constraints

- Sub-goals nest at any depth.
- Progress is done tasks out of all tasks under the goal, sub-goals included.
- Deleting a goal asks first, removes its sub-goals and keeps the tasks.
- Accessibility: every control is a labelled button or field, reachable by keyboard; use `Ink` colours.
- The data change is additive only: existing stores must open unchanged.

## Review Focus

- A task in the Trash under a goal: not counted and not listed.
- A goal with no tasks: shows no bar and "No tasks", not 0/0 or a divide by zero.
- A goal added and left untitled: discarded.
- Settings › Delete all data: goals are removed too.
- Deleting a goal then ⌘Z: the goal, its sub-goals and its task links come back.

---

### Task 1: Goal model, progress, delete, export

**Files:**
- Modify: `Sources/CalMeCore/Models.swift` (model, `Item.goal`, `makeContainer` schema)
- Modify: `Sources/CalMeCore/PlannerStore.swift` (goal queries)
- Modify: `Sources/CalMeCore/Exporter.swift` (`json`, `deleteAll`)
- Test: `Tests/CalMeCoreTests/GoalTests.swift`

**Interfaces — Produces:**
- `@Model final class Goal { var id: UUID (unique); var title: String; var target: Date?; var sortIndex: Double; var parent: Goal?; var children: [Goal] (cascade, inverse \Goal.parent); var items: [Item] (nullify, inverse \Item.goal) }`, `init(title: String, target: Date? = nil, parent: Goal? = nil)` (set `parent` after insert if SwiftData requires it)
- `Goal.liveTasks: [Item]` (not trashed, by `sortIndex`), `Goal.subgoals: [Goal]` (by `sortIndex`), `Goal.progress: (done: Int, total: Int)` (recursive)
- `Item.goal: Goal? = nil`
- `PlannerStore.rootGoals() -> [Goal]`, `allGoals() -> [Goal]`, `insert(_ goal: Goal)`, `delete(_ goal: Goal)`

- [ ] **Step 1: Write failing tests** in `GoalTests.swift` (use `emptyStore()`, `addItem`):
  - `progressCountsSubGoalsAndSkipsTrash`: root has one done task and one trashed task; its sub-goal has one open task. `root.progress == (1, 2)`. A new empty goal is `(0, 0)`.
  - `deletingGoalKeepsTasks`: delete root, save; `allGoals()` is empty, `everyItem().count` unchanged, every `item.goal == nil`.
  - `exportAndDeleteAllIncludeGoals`: JSON has `goals` with `id`, `title`, `parent`, and the item has `goal`; after `deleteAll`, `allGoals()` is empty.
  - `undoRestoresDeletedGoal` (set up the undo manager as `UndoTests.swift` does): after undo, both goals exist and the task's `goal` is restored.
- [ ] **Step 2:** `swift test --filter GoalTests` — fails to compile (`Goal` undefined).
- [ ] **Step 3:** Implement the interfaces. Export adds a top-level `"goals"` array (`id`, `title`, optional `target`, `parent`) and `"goal"` on each attached item. Add `Goal.self` to the schema.
- [ ] **Step 4:** `swift test` — all pass.

### Task 2: Goals page and task attachment

**Files:**
- Create: `Sources/CalMe/Views/GoalsPage.swift`
- Modify: `Sources/CalMe/AppModel.swift` (`Page.goals = "Goals"`, icon `target`)
- Modify: `Sources/CalMe/Views/Sidebar.swift` (add `.goals` after `.tasks`)
- Modify: `Sources/CalMe/Views/MainWindow.swift` (`case .goals: GoalsPage()`)
- Modify: `Sources/CalMe/Views/ItemInspector.swift` ("Goal" picker in the Form)

**Interfaces — Consumes:** everything Task 1 produces; `CheckRow`, `AddWithDetails`, `InlineAdd`, `model.add(_:_:)`, `model.changed()`.

- [ ] **Step 1:** `GoalsPage`: a scroll list of `rootGoals()` and `InlineAdd("New goal")`. Each goal is a recursive row: disclosure button, editable title, progress bar with "3/5" (or "No tasks"), optional target date (add, change, clear), delete button with a confirmation dialog saying the tasks are kept. Expanded: its `liveTasks` as `CheckRow`, `AddWithDetails("New task")` setting `item.goal`, its `subgoals`, `InlineAdd("New sub-goal")`. Ignore blank titles; a goal renamed to blank keeps its old title.
- [ ] **Step 2:** Inspector picker "Goal": "None" plus every goal, labelled with its path ("Co-op › Applications").
- [ ] **Step 3:** `PeriodHeader` shows the "Goals" title; fix its `switch` only if it does not.
- [ ] **Step 4:** `swift test` passes, then `scripts/bundle.sh`, quit CalMe, reopen `build/CalMe.app`. Check: add goal, sub-goal and task; tick it; attach an existing task; delete the goal and ⌘Z; keyboard-only pass.
- [ ] **Step 5:** `graphify update .`
