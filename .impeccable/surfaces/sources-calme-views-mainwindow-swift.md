---
version: 1
slug: "sources-calme-views-mainwindow-swift"
primary_target: "Sources/CalMe/Views/MainWindow.swift"
related_targets: []
---

# Main window (Week board with a fold-away desk rail)

Scope: the CalMe main window, the native macOS SwiftUI home screen (Week tab is the default). Visitor mode: Operate.

Audience and job: Sean, a 1A student, plans the week around fixed classes. He ticks off day, week and graded items, pulls yesterday's leftovers forward, and drags tasks onto hours.

Content: Apple Calendar classes (deduplicated), Notion deadlines and to-dos, term-map sections, and lanes for clubs, personal and work.

Constraints: native controls (TabView or segmented picker, TextField, Button, Toggle-style checkboxes), keyboard navigable, VoiceOver labels, AA contrast on the navy ground.

Chosen sketch: `.impeccable/mocks/decision/board-rail.html` (round 2, picked over Board with a desk tray and Desk shell around the week). Round 1 steer: "I like seeing how the week whiteboard is laid out, and I like how the day desk operates."

Memorable moment: the red graded ink pinned under each day head, with the matching red tickets in the rail.

Unresolved: the light variant's palette, the rail's folded width, and how Today, Month and Term inherit this shell (same top bar, same rail).

## Direction contract

THESIS: The week is home. Seven day columns on the dotted whiteboard, each a class timeline over its own ticks, with the day desk's working cards in a fold-away right rail. It refuses the category default of a single-day agenda with the calendar in another window.

OWN-WORLD: Navy #0D1421 ground with a 32px dotted grid, surfaces #151E2F and #1C273D, hairlines #2A3650. Blue ink #8FDBFB marks week and day heads, red #FF7266 is graded only, green #8EF5A8 is ticks only, amber #F5B84B is today and rollover only. Course fills are orange (MATH 137), violet (MATH 135), teal (CS 135), tan (DATSC 101) and pink (ECON 101); clubs are slate. Patrick Hand for heads and ticks, Atkinson Hyperlegible for body and times. A solid fill is a class, a dashed outline is a block you placed.

STORY: Sean opens CalMe and sees the whole week at once. He moves yesterday's two leftovers to today in one click, ticks items as he finishes them, checks what's graded next in the red tickets, and drags a task onto a free hour to block it.

FIRST VIEWPORT: The top bar holds the wordmark, the Today/Week/Month/Term tabs, the week range in blue hand, quick add, Ask AI and the rail fold button. The left ~72% has seven equal day columns (today dashed amber), each with its day head, red graded pin, 8 am to 9 pm hour grid, then its checklist. The right 352px rail stacks the amber "From yesterday" card (Move all to today is the primary action), the Today checklist, and the Coming up red tickets with weight pills.

FORM: Board with a fold-away rail, position 4 on the ordered fusion list (re-roll 1), seed:bf8ba77df04aea79. Signature move: graded work in red ink, pinned under each day head and stacked as tickets. Signature interaction: drag a checklist row onto an hour and it becomes a dashed block (1 h default, edge-drag to resize). Motion grammar: state changes only, 120 ms ease-out, nothing on load, and none under Reduce Motion.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
