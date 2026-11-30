---
name: CalMe
description: A term-map whiteboard week planner for one student, native macOS.
colors:
  ground: "#0D1421"
  surface: "#151E2F"
  surface2: "#1C273D"
  fg: "#E4EAF4"
  muted: "#95A3B9"
  line: "#2A3650"
  blue: "#8FDBFB"
  red: "#FF7266"
  green: "#8EF5A8"
  amber: "#F5B84B"
  amber-soft: "#443514"
  on-accent: "#10151F"
  grid: "rgba(143, 219, 251, 0.06)"
  ground-light: "#EDF1F6"
  surface-light: "#FFFFFF"
  surface2-light: "#E3E8F0"
  fg-light: "#132036"
  muted-light: "#56667E"
  line-light: "#CBD4E1"
  blue-light: "#0A6C9A"
  red-light: "#C4372B"
  green-light: "#15793C"
  amber-light: "#966000"
  amber-soft-light: "#FBEFD0"
  on-accent-light: "#FFFFFF"
  grid-light: "rgba(19, 32, 54, 0.06)"
  on-fill: "#10151F"
  lane-orange: "#F2A65A"
  lane-violet: "#B79CFF"
  lane-teal: "#5FD4C8"
  lane-tan: "#D9B48A"
  lane-pink: "#F48FB8"
  lane-slate: "#A9B4C9"
  lane-mist: "#B8C4D6"
  lane-clay: "#C9A98F"
  lane-butter: "#E6D47A"
  lane-sky: "#9CC5F0"
typography:
  display:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "30px"
    fontWeight: 400
  wordmark:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "28px"
    fontWeight: 400
  course-head:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "24px"
    fontWeight: 400
  headline:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "22px"
    fontWeight: 400
  title:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "20px"
    fontWeight: 400
  ticket:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "18px"
    fontWeight: 400
  check:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "17px"
    fontWeight: 400
  pin:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "16px"
    fontWeight: 400
  hour-label:
    fontFamily: "Patrick Hand, cursive"
    fontSize: "15px"
    fontWeight: 400
  body-lg:
    fontFamily: "Atkinson Hyperlegible, sans-serif"
    fontSize: "15px"
    fontWeight: 400
  body:
    fontFamily: "Atkinson Hyperlegible, sans-serif"
    fontSize: "14px"
    fontWeight: 400
  meta:
    fontFamily: "Atkinson Hyperlegible, sans-serif"
    fontSize: "13px"
    fontWeight: 400
  button:
    fontFamily: "Atkinson Hyperlegible, sans-serif"
    fontSize: "13px"
    fontWeight: 700
  block-title:
    fontFamily: "Atkinson Hyperlegible, sans-serif"
    fontSize: "12px"
    fontWeight: 700
  block-subtitle:
    fontFamily: "Atkinson Hyperlegible, sans-serif"
    fontSize: "11px"
    fontWeight: 400
  tag:
    fontFamily: "Atkinson Hyperlegible, sans-serif"
    fontSize: "11px"
    fontWeight: 700
rounded:
  checkbox: "4px"
  block: "7px"
  control: "8px"
  cell: "10px"
  card: "12px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  grid: "32px"
components:
  button-primary:
    backgroundColor: "{colors.amber}"
    textColor: "{colors.on-accent}"
    typography: "{typography.button}"
    rounded: "{rounded.control}"
    padding: "8px 12px"
  button-secondary:
    backgroundColor: "{colors.surface2}"
    textColor: "{colors.fg}"
    typography: "{typography.button}"
    rounded: "{rounded.control}"
    padding: "8px 12px"
  rail-card:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.fg}"
    rounded: "{rounded.card}"
    padding: "12px 16px"
  rail-card-amber:
    backgroundColor: "{colors.amber-soft}"
    textColor: "{colors.fg}"
    rounded: "{rounded.card}"
    padding: "12px 16px"
  day-column:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.fg}"
    rounded: "{rounded.card}"
    padding: "8px"
  block-class:
    backgroundColor: "{colors.lane-orange}"
    textColor: "{colors.on-fill}"
    typography: "{typography.block-title}"
    rounded: "{rounded.block}"
    padding: "2px 6px"
  block-graded:
    backgroundColor: "{colors.red}"
    textColor: "{colors.on-accent}"
    typography: "{typography.block-title}"
    rounded: "{rounded.block}"
    padding: "2px 6px"
  block-placed:
    textColor: "{colors.fg}"
    typography: "{typography.block-title}"
    rounded: "{rounded.block}"
    padding: "2px 6px"
  red-ticket:
    textColor: "{colors.red}"
    typography: "{typography.ticket}"
    rounded: "{rounded.control}"
    padding: "6px 12px"
  weight-pill:
    backgroundColor: "{colors.red}"
    textColor: "{colors.on-accent}"
    typography: "{typography.tag}"
    rounded: "{rounded.pill}"
    padding: "1px 8px"
  today-tag:
    backgroundColor: "{colors.amber}"
    textColor: "{colors.on-accent}"
    typography: "{typography.tag}"
    rounded: "{rounded.pill}"
    padding: "0 8px"
  ink-checkbox:
    rounded: "{rounded.checkbox}"
    size: "18px"
---

# Design System: CalMe

## Overview

**Creative North Star: "The Term-Map Whiteboard"**

CalMe is the week drawn on a whiteboard. A navy board (light mode: a cool paper board) carries a faint 32 pt ruled grid, and everything on it is either a printed fact or a mark in coloured ink. Classes and calendar events are solid printed fills in their course colour; the things Sean placed himself are dashed outlines; and four inks, each with exactly one job, carry the meaning: blue for heads, red for graded work, green for ticks, amber for today and rollover.

The board is dense but calm. Seven equal day columns sit side by side with a fixed 352 pt desk rail to the right, so the whole week reads in one glance. Hand-lettered Patrick Hand does the inking (heads, ticks, red graded notes, hour numbers); Atkinson Hyperlegible does the reading (times, block labels, buttons, body copy). Surfaces are flat: depth comes from three tonal steps and hairline borders, never from shadows.

Motion is state change only: the rail folds with a 120 ms ease-out slide and fade, buttons sink 1 pt when pressed, and nothing moves on load or under Reduce Motion. The system follows the macOS appearance; dark is the home world and light is a full token-for-token variant, not an inversion.

**Key Characteristics:**
- Navy whiteboard ground with a 32 pt ruled grid at 6% opacity.
- Four role inks, one job each; course colours only as fills and outlines.
- Solid fill means printed (class, event, graded); dashed outline means placed by Sean.
- Two faces: Patrick Hand inks, Atkinson Hyperlegible reads.
- Flat, hairline-bordered surfaces with 8 / 10 / 12 pt corners.
- Today is always dashed amber.

## Colors

A cool navy-and-ink palette where colour is semantic first and decorative never.

### Primary
- **Whiteboard Blue Ink** (`blue` #8FDBFB, light #0A6C9A): week and day heads, the period title in the top bar, rail card titles, term week heads. It names time; it never marks status.

### Secondary
- **Graded Red Ink** (`red` #FF7266, light #C4372B): graded work only. The day's red pin under each head, Coming up tickets and their outlines (45% opacity), weight pills, solid graded blocks on the hour grid, graded rows in the term map.
- **Tick Green Ink** (`green` #8EF5A8, light #15793C): checklist rows and their checkboxes, and lecture-section group labels in the term map. Nothing else is green.

### Tertiary
- **Today Amber** (`amber` #F5B84B, light #966000): today and rollover only. The today column's dashed border and 7% wash, the "today" and "this week" tags, the now line, the drop-target outline, the "From yesterday" and "Still on your plate" cards, and the primary button that moves leftovers.
- **Amber Wash** (`amber-soft` #443514, light #FBEFD0): background of amber rail cards.

### Neutral
- **Navy Board** (`ground` #0D1421, light #EDF1F6): the window background under the grid.
- **Card Navy** (`surface` #151E2F, light #FFFFFF): top bar, rail cards, day columns (at 80% over the ground), term cells.
- **Raised Navy** (`surface2` #1C273D, light #E3E8F0): secondary button fill.
- **Chalk** (`fg` #E4EAF4, light #132036): body text, rollover rows, placed-block labels.
- **Slate Note** (`muted` #95A3B9, light #56667E): times, hints, empty states, hour numbers.
- **Hairline** (`line` #2A3650, light #CBD4E1): every border and every hour rule.
- **Board Grid** (`grid`): the 32 pt background rules, chalk-blue in dark and ink-navy in light, both at 6%.
- **On Accent** (`on-accent` #10151F, light #FFFFFF): text on red and amber fills. It flips with the theme because red and amber flip.
- **On Fill** (`on-fill` #10151F): text on course lane fills, the same in both themes because the lane fills are light in both.

### Course Lanes
Lane fills are user data, chosen from a ten-colour palette: **Orange** #F2A65A (MATH 137 by default), **Violet** #B79CFF (MATH 135), **Teal** #5FD4C8 (CS 135), **Tan** #D9B48A (DATSC 101), **Pink** #F48FB8 (ECON 101), **Slate** #A9B4C9 (clubs, and the fallback for unlaned events), **Mist** #B8C4D6 (personal), **Clay** #C9A98F (work), **Butter** #E6D47A and **Sky** #9CC5F0 (spare). All are mid-light pastels so `on-fill` text clears 8:1 on every one.

### Contrast (computed, WCAG 2)

| Pair | Dark | Light |
|---|---|---|
| fg on ground / surface / surface2 | 15.3 / 13.8 / 12.4 | 14.4 / 16.3 / 13.3 |
| fg on amber-soft | 9.8 | 14.3 |
| muted on ground / surface / day column | 7.2 / 6.5 / 6.7 | 5.2 / 5.8 / 5.7 |
| blue on surface / day column / today column | 10.9 / 11.1 / 9.8 | 5.8 / 5.7 / 5.2 |
| red on surface / day column | 6.2 / 6.4 | 5.4 / 5.2 |
| green on surface / day column | 12.5 / 12.8 | 5.5 / 5.4 |
| amber on surface / amber-soft | 9.4 / 6.7 | 5.3 / 4.6 |
| on-accent on red / amber | 6.8 / 10.3 | 5.4 / 5.3 |
| on-fill on lane fills (all ten) | 8.0 to 12.2 | 8.0 to 12.2 |
| fg on dashed placed block (lane at 10% over column) | 11.3 to 11.9 | 14.8 to 15.3 |

Every key text pair clears 4.5:1 in both themes. The tightest is amber on amber-soft in light (4.6:1); it is the floor, not slack.

### Named Rules
**The Ink Key Rule.** Blue is week and day heads, red is graded only, green is ticks only, amber is today and rollover only. These are binding product commitments: a new surface never borrows an ink for another meaning, and a status that is none of these four stays in fg or muted.

**The Lanes Are Fills Rule.** A course colour is a fill or an outline (block fill, 2 pt course-code outline, settings swatch), never text. On white the lane pastels fall to 1.5 to 2.3:1.

**The Dim The Card Rule.** To mark something as past, lower the card's fill and border opacity, never the text's.

## Typography

**Display Font:** Patrick Hand (bundled OFL, regular only), cursive fallback
**Body Font:** Atkinson Hyperlegible (bundled OFL, regular and bold), sans-serif fallback

**Character:** Patrick Hand is the marker on the board: friendly, upright, legible at 15 pt and up. Atkinson Hyperlegible is the printed label: built for unambiguous reading of times, codes and digits.

Sizes are SwiftUI points (frontmatter writes 1 pt as 1px). Line height is the platform default; there is no tracking or case transform.

### Hierarchy
- **Display** (Patrick Hand, 30): the period title in the top bar, in blue.
- **Wordmark** (Patrick Hand, 28): "CalMe" in the top bar.
- **Course head** (Patrick Hand, 24): course codes down the term map, inside a 2 pt lane-colour outline. The course page title runs larger (40).
- **Headline** (Patrick Hand, 22): day heads on the week board, in blue.
- **Title** (Patrick Hand, 20): rail card titles and term week heads, blue (amber on amber cards).
- **Ticket** (Patrick Hand, 18): red Coming up ticket titles.
- **Check** (Patrick Hand, 17): checklist rows; 15 for sub-items, 16 in term cells.
- **Pin** (Patrick Hand, 16): red graded pins under day heads, empty-state notes, section group labels.
- **Hour label** (Patrick Hand, 15): hour numbers on the Today grid, muted.
- **Body large** (Atkinson, 15): the quick-add field.
- **Body** (Atkinson, 14): card prose, progress counts.
- **Meta** (Atkinson, 13): ticket times, confirmations, term hint line, loading notes.
- **Button** (Atkinson Bold, 13): all InkButtonStyle labels.
- **Block title / subtitle** (Atkinson Bold 12 / Regular 11): text inside hour-grid blocks.
- **Tag** (Atkinson Bold, 11): weight pills, "today", "this week", "exams".

### Named Rules
**The Ink And Print Rule.** Patrick Hand is for things written on the board: heads, ticks, graded notes, hour numbers, empty-state notes. Atkinson Hyperlegible is for things read precisely: times, block labels, buttons, pills, inputs and prose. A time or a number that must be read exactly is in Atkinson, except hour numbers on the grid.

**The No Small Hand Rule.** Patrick Hand never goes below 14 pt; anything smaller is Atkinson.

## Layout

The window is a single top bar over a board-and-rail row, laid on the whiteboard background.

- **Board grid.** The background is a 32 pt ruled grid (1 pt rules in `grid`) over `ground`, drawn behind every view. Hour rows on the day grids run their own 38 pt rhythm and are not snapped to it.
- **Top bar.** Sits in the title-bar row: 84 pt leading inset clears the window buttons, 24 pt trailing, 4 pt top, 10 pt bottom, 16 pt between groups, on `surface` with a 1 pt hairline below. Order: wordmark, segmented Today/Week/Month/Term picker, previous/period title/next, flexible space, quick add (300 pt), Inbox, Ask AI, rail toggle.
- **Content row.** 24 pt side gutters, 16 pt top. The board takes the remaining width; the rail is fixed at 352 pt with a 16 pt gap and folds away entirely.
- **Week board.** Seven equal columns, 8 pt apart, 8 pt inner padding, 4 pt between head, pin band, hour grid and checklist. The graded pin band is a fixed 44 pt in every column so all hour grids align. The hour grid runs 8 am to 9 pm at 38 pt per hour with 1 pt hairline rules; blocks inset 2 pt from their neighbours.
- **Rail.** Cards stack 12 pt apart with 16 pt top and bottom padding; card content is 4 pt apart, with 8 pt above action rows.
- **Term map.** A 120 pt course column and five weeks at a time, 10 pt column and 14 pt row gaps, 8 pt cell padding; the by-week layout uses an adaptive grid with a 230 pt minimum.
- **Spacing scale.** 4, 8, 12, 16, 24 pt, with 32 pt reserved for the board grid.

### Named Rules
**The Whole Week Rule.** The week board always shows seven equal columns at once; columns compress, they never scroll sideways.

## Elevation & Depth

Flat by construction: there is no shadow anywhere in the build. Depth comes from three tonal steps (`ground`, `surface`, `surface2`) and 1 pt hairline borders in `line`. Day columns sit at 80% `surface` over the ground so the grid faintly shows through; past term weeks drop to 35%. Emphasis is carried by border style and ink, not lift: today's column is a 2 pt dashed amber border with a 7% amber wash.

### Named Rules
**The Flat Board Rule.** Nothing floats. If a surface needs to stand out, change its border or its ink; never add a shadow.

## Shapes

Gently rounded rectangles throughout, with capsules for tags.

- **Cards and day columns:** 12 pt.
- **Term cells:** 10 pt.
- **Buttons, tickets:** 8 pt.
- **Hour-grid blocks:** 7 pt.
- **Checkboxes:** 4 pt, 18 pt square, 2 pt ink stroke.
- **Tags and pills:** full capsules.
- **Borders:** 1 pt hairline by default; 2 pt for today, the current week, course-code outlines and checkboxes; 1.5 pt for placed blocks.
- **Dash language:** `[6, 4]` for today, the current week, the reading week and the drop target; `[5, 3]` for placed blocks.

### Named Rules
**The Solid Is Printed Rule.** A solid fill is a class or calendar event (course colour, `on-fill` text) or graded work (solid red, `on-accent` text). A dashed outline over a 10% wash of its lane colour, with `fg` text, is a block Sean placed, either in CalMe or as a course study block in his calendar. Only placed blocks can be dragged and resized.

**The Today Is Dashed Amber Rule.** The current day or week is marked by a 2 pt dashed amber border and a 7% amber wash, never by a solid fill.

## Components

### Buttons (InkButtonStyle)
Compact, quiet and tactile.
- **Shape:** 8 pt corners, 12 × 8 pt padding, Atkinson Bold 13.
- **Primary:** `amber` fill and border with `on-accent` text. Reserved for rollover actions ("Move all to today", "Move to tomorrow") and the calendar-access fix; one per card.
- **Secondary:** `surface2` fill, hairline border, `fg` text (Inbox, Ask AI, Choose a day).
- **Pressed:** sinks 1 pt. There is no custom focus treatment; keyboard focus is left to the system.
- Navigation arrows and the rail toggle are borderless SF Symbols; tabs and layout switches are the native segmented picker.

### Clickable rows, cards and pills (RowPressStyle + hoverHighlight)
Anything clickable that is not an InkButton (rows, cards, tickets, pills, day cells, bare icon buttons) gets `.buttonStyle(RowPressStyle(cornerRadius: r)).hoverHighlight(r)` with `r` matching its own corner: a 6% `fg` shade on hover (80 ms ease-out), 10% while pressed. Both draw as an overlay, so they show on solid cards too. Pickers styled like secondary buttons (folder filter, term start) and colour swatches don't hover, like InkButtons.

### Checklist rows (CheckRow + InkCheckboxStyle)
The reward. An 18 pt rounded-square box with a 2 pt stroke in the row's ink, filled solid when done, then the title in Patrick Hand 17. Ink is green by default, red for graded rows, `fg` inside amber rollover cards. Done rows strike through. Minimum height 28 pt (20 pt for day pins). Rows are draggable onto an hour or a day; double-click opens the inspector.

### Rail cards (RailCard)
- **Corner Style:** 12 pt.
- **Background:** `surface` with a hairline border; amber variant uses `amber-soft` with an `amber` border and amber title.
- **Title:** Patrick Hand 20, blue (amber on amber cards).
- **Internal Padding:** 16 × 12 pt.

### Red tickets and weight pills (RedTicket, WeightPill)
The signature: graded work in red ink. A ticket is a full-width row with an 8 pt corner and a 1 pt red outline at 45%: time in Atkinson 13 muted (88 pt column), title in Patrick Hand 18 red, then a weight pill. The pill is a red capsule with Atkinson Bold 11 in `on-accent`, 8 × 1 pt padding.

### Day columns (DayColumn)
Blue Patrick Hand 22 head with an optional amber "today" capsule, the fixed 44 pt red pin band (up to two graded checkboxes, then "and N more graded"), the hour grid, then that day's checklist. Empty days say "Nothing yet. Drag a task here." in muted hand.

### Hour-grid blocks (BlockView)
Rounded 7 pt; Atkinson Bold 12 title (two lines) and Regular 11 subtitle, 6 × 2 pt padding. Solid or dashed per the Solid Is Printed Rule. The amber now line is 2 pt across today. Dropping a row draws a 2 pt dashed amber outline around the grid.

### Rail (fold-away desk)
352 pt wide, folds with a trailing-edge slide plus fade over 120 ms ease-out; no animation under Reduce Motion.

## Do's and Don'ts

### Do:
- **Do** keep each ink to its one job: blue heads, red graded, green ticks, amber today and rollover.
- **Do** put `on-fill` (#10151F) on every lane fill and `on-accent` on red and amber fills.
- **Do** draw anything Sean placed as a dashed lane outline over a 10% wash, and every class or event as a solid fill.
- **Do** mark today and the current week with a 2 pt dashed amber border and a 7% wash.
- **Do** use Patrick Hand for heads, ticks and graded ink, and Atkinson Hyperlegible for times, labels, buttons and prose.
- **Do** keep surfaces flat and hairline-bordered on the 32 pt board grid, with 8 / 10 / 12 pt corners.
- **Do** check every new text pair at 4.5:1 or better in both themes before shipping it.

### Don't:
- **Don't** use red for anything that is not graded, green for anything that is not a tick, or amber for anything that is not today or rollover.
- **Don't** set text in a lane colour; lanes are fills and outlines.
- **Don't** dim text to show a past or inactive state; dim the card.
- **Don't** add shadows or elevation; use tone and border.
- **Don't** set Patrick Hand below 14 pt or use it for exact times outside the hour labels.
- **Don't** animate on load, and don't animate at all under Reduce Motion; state changes run 120 ms ease-out.
