# Tasklist — Lawh

Every task for the body of work currently underway. This file **stays put** while work moves
through it: the `status/` rotation is a three-deep sliding window over this list, not a copy of
it.

The unit is one body of work, not one task and not the whole project. "Migrate the storage layer"
is a tasklist. When that work is done the file is emptied and refilled for the next body of work,
and what shipped is summarised in `CHANGELOG.md`.

## How it feeds the rotation

```
tasklist.md        T1 [x]  T2 [x]  T3 [x]  T4 [ ]  T5 [ ]  T6 [ ]  T7 [ ]
                            |       |       |
                            v       v       v
status/          previous.md  current.md  next.md      <- one task each
```

On each task completion, in this order:
1. `current.md` -> `previous.md`
2. `next.md` -> `current.md`
3. the next unchecked task here -> `next.md`, and tick it off here when it lands

`/status roll` does exactly this. `tasklist.md` is not touched by the rotation except for the
tick.

## Relationship to the neighbours

- `todo.md` is the *unscheduled* backlog: things worth doing that nobody has committed to. A task
  arrives here from there, or from a spec, or from the user directly.
- For Durable-tier work this list is `docs/specs/<NNN>-*/<NNN>-tasks.md`. Point at it rather than
  duplicating it — two copies of a task list is one stale copy.
- `milestones.md` is where the project is going. A tasklist is how one milestone gets done.

## Current work: phase 0 specs (headless core)

- [ ] T1 Spec 001 node table: stable ids, roles, names, state flags as pseudo-classes, dirty bits with descendant propagation — done when: spec approved
- [ ] T2 Spec 002 text layer `kit.ui.text`: UAX #9 BiDi, UAX #29 graphemes, width; imports only core/std (decision 001) — done when: spec approved, acceptance = Unicode conformance files pass in full
- [ ] T3 Spec 003 renderer: display list per node, damage in the back-end contract, software rasterizer, golden-image harness — done when: spec approved (draft written: `docs/specs/003-renderer/003-spec.md`)
- [ ] T4 Spec 004 layout: flex subset, measure/arrange, logical→physical per node — done when: spec approved
- [ ] T5 Spec 005 style compiler: CSS subset, selectors, build-time cascade into typed groups, rejects unknown — done when: spec approved
