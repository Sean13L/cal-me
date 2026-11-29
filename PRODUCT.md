# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

> Note: the shipping app is a **native macOS app (SwiftUI, macOS 27)**. Impeccable has no macOS platform value; `web` is recorded because the design sketches are HTML prototypes. Native macOS conventions (sidebar, toolbar, keyboard shortcuts, system controls) still apply to the final build.

## Stack

Native macOS, SwiftUI + SwiftData + EventKit, SwiftPM package with no third-party dependencies (chosen by Sean in planning). HTML/CSS only for design sketches.

## Users

One user: Sean, a first-year (1A) University of Waterloo student. He plans his days around a fixed class schedule, wants tasks for each day, week and month, time-blocks his days, and likes ticking things off. He also has clubs and extracurriculars (wat.ai, DD), personal tasks, and work.

## Product Purpose

CalMe merges three tools Sean currently switches between: his Apple Calendar (classes and time blocks), his Notion Student Planner (course pages, deadlines, to-dos) and his "Fall 2026 Term Map" (each course laid out week by week with checkable lecture sections and graded items). Success means one window where he can see his schedule, what is due, what to tick off, and the course context for any task, without opening another app.

## Positioning

A Woday-style day planner (timeline, rollover, quick add, an AI assistant) built around the **academic term**. The week-by-course term map is a primary view, and every task carries its course context: weight, coverage, syllabus rules and notes.

## Operating Context

- Terms: one or more (Fall 2026 is the first; 1B in Winter 2027 follows). Each term has its own courses and week grid, and past terms stay browsable. Weeks run Sunday to Saturday. Fall 2026: week 0 = Sep 6, reading week = week 5, exams = week 14.
- Fall 2026 courses: MATH 137, MATH 135, CS 135, DATSC 101, ECON 101.
- Lanes besides courses: clubs/extracurriculars (wat.ai, DD), personal, work.
- Data comes from an Apple Calendar live read (classes are duplicated across the "Calendar" and "UW Flow schedule" calendars; all-day events are used as day to-dos), a one-time Notion export import, and the term-map seed.
- AI: the AI Sean already has installed (Claude Code CLI, Codex CLI, Claude.app, ChatGPT.app) through a local MCP server and an in-app panel, plus the Apple Intelligence on-device model.

## Capabilities and Constraints

- Local only, single user, no accounts, no network services, no stored API keys.
- Item kinds: task, assignment, quiz, test, midterm, final, lecture section. Scopes: day, week, month, someday.
- Lightweight and functional first; features beyond v1 are deferred (see the plan).

## Brand Commitments

- Look (Sean's choice, Nov 29 2026): **light theme = campus wayfinding** (white ground, solid course-colour plates, bold headings), **dark theme = Apple-native** (system greys, tinted course events with a leading bar). The app follows the Mac's appearance. The term-map whiteboard look is retired.
- The week view looks and works like Apple Calendar: month heading, ‹ Today › on the right, all-day row, hour labels, click to add.
- Red means graded work only.
- Everything is user-editable, with + buttons wherever things can be added; the AI is optional help.

## Evidence on Hand

- Term map artifact: claude.ai/artifact/UDWKaUGQL4BxEuVvRJGFpF (real course data, weights and dates).
- Notion Student Planner databases (real deadlines, to-dos and course pages).
- Apple Calendar class events for the week of Nov 29, 2026.
- No testimonials or marketing claims; none are needed.

## Product Principles

1. One place: nothing should require a second app to answer "what do I do now, and why does it matter?"
2. The schedule is fixed and the plan stays flexible: classes anchor the day, and everything else moves easily.
3. Ticking off is the reward: checkboxes are first-class everywhere.
4. Context travels with the task: course weight, coverage and rules are one click away.
5. Light before clever: nothing over the top.

## Accessibility & Inclusion

WCAG AA contrast, full keyboard navigation and VoiceOver labels. Hand-lettered type is used for labels and headings; body text stays highly legible.
