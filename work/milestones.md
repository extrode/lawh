# Milestones — Lawh

Where this project is going, coarse. A milestone is a destination worth naming, not a task: it
survives many sprints, it is the thing you would tell someone who asked "what is this for", and
it changes rarely. If an entry here moves week to week, it belongs in `todo.md` or `status/`.

This is the one file in `work/` that is allowed to go a month without an edit. Editing it
means the plan changed, which is worth noticing.

**Distinction from the neighbours.** `milestones.md` is where we are going. `todo.md` is
everything not yet scheduled. `status/current.md` is what is being worked on right now. A single
item legitimately appears in all three at different times in its life, and should be in exactly
one of them at any given moment.

| # | Milestone | Target | Status | Notes |
|---|-----------|--------|--------|-------|
| 0 | Headless core: node table, renderer + golden images, layout, style compiler | after Bayān 0.5.0 | planned | runs beside Midad phase 0 |
| 1 | macOS platform layer (AppKit, CoreText), shaping, glyph atlas; Midad's window on screen | after Bayān spec 023 phase 4 (FFI) | planned | |
| 2 | Text input + IME, scroll, focus, first controls (spec 011 M2 set); second app (file browser) | after 1 | planned | |
| 3 | Markup lowering, remaining controls (spec 011 M3 set), theming | after Bayān markup feature | planned | |
| 4 | GPU back end, accessibility (VoiceOver first), memory budget vs File Pilot | after 3 | planned | |
| 5 | Windows (UIA accessibility), then Linux | after Bayān 027 phase 2 | planned | order changed 2026-12-11 (owner): macOS first, as the P3 AppKit backend already is; Windows was M1 |

Status is one of `planned`, `in progress`, `shipped`, `dropped`. A dropped milestone stays in the
table with a note saying why: the reason it was dropped is the most useful thing on the row, and
deleting it means re-litigating the decision in six months.
