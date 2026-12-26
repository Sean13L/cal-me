# Goal tracker

**Intent:** keep bigger aims tied to day-to-day tasks and see how far along each is.

**Design (approved):**
- A Goals sidebar page. A goal has a title, an optional target date, and sub-goals at any depth.
- Tasks are created under a goal or attached from the task's details panel. They stay ordinary tasks everywhere else.
- Progress: done tasks out of all tasks under the goal, sub-goals included.
- Deleting a goal asks first, removes its sub-goals and keeps the tasks.
- Goals are included in the data export.

**Approaches:** (A, picked) a separate `Goal` model with an optional `Item.goal` link: tasks behave as before, additive data change.
(B) a goal as a special `Item` reusing subtasks: less storage, but goals leak into task lists and attaching takes the task's one `parent`.

**Not included:** streaks, charts, templates, Ask AI / MCP access to goals.
