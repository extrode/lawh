# Lawh (لوح)

A cross-platform UI library written in Bayān: rhun-class speed (nothing runs when idle, only damaged regions
redraw), File Pilot-class size (2–3 MB apps), low memory, CSS-like styling compiled at build time, and correct
Arabic and Hebrew text. Bayān code imports it as `kit.ui`. Its first app is Midad, the editor
(`~/Developer/ikhbat.org/midad`).

No code yet. Plan: `docs/handoffs/2026-12-09-lawh-start.md`. Background: `docs/design/2026-12-09-kit-ui-decisions-so-far.md`
(decisions), `docs/design/2026-12-09-kit-ui-what-it-takes.md` (sizing, memory, order),
`docs/design/2026-12-09-loom-what-to-borrow.md` (the earlier Rust attempt).

## Run it

Not runnable yet.

## Build and test

Not set up yet; spec 001 defines them (`bayan test` golden suite, golden images for the renderer).

## Layout

| Path | What |
|---|---|
| `src/` | The library (not created yet) |
| `tests/` | Golden cases and golden images (not created yet) |
| `work/` | Current work: tasklist, status window, backlog, milestones |
| `docs/` | Specs, plans, architecture, decisions, conventions, lessons |
| `scripts/` | Operational scripts. `scripts/cleanup/` is written but never run |

Agent instructions are in `AGENTS.md`. `CLAUDE.md` is a one-line shim that imports it.

## Status

See `work/status/current.md` for what is being worked on right now, and `CHANGELOG.md` for what has shipped.
