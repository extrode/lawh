# Auto session 2026-12-12-1 — result

## Item picked

From `work/todo.md` ("Small, clear"):

> LOW (review 2026-12-09): `tests/node.test.byn:384-385` asserts `1 + d + siblings`; spec R6 acceptance still says
> `d + siblings`. Settle with the open-question proposal in `001-spec.md`.

No other `auto/*` branch on origin had taken an item (only `auto/2026-12-12-1` exists, at dev `9b2d757`, no handoff).

Why this one: the owner already approved the proposal ("root counted at depth 0", spec 001 Decisions, 2026-12-10),
so it needs no design call, and the test that proves it already exists. Higher items were not workable here:

- Swift host items (IME, Option key, MEDIUM host review): macOS-only, no way to build or test on Linux, and the host
  is due to go when Bayān FFI lands.
- `Set<StateFlag>`, `checked` rename, `Table.make(tag:)` counter: blocked on Bayān.
- `check-unicode-tables.sh` in CI: needs a `.github` change, which this session must not make.
- Spec 005 theme-change invalidation: no acceptance test written yet; needs a design call (spec 003 R7's 64-rect
  collapse may already cover it).

## What changed

- `docs/specs/001-node-table/001-spec.md`: R5/R6 acceptance now reads "at most 1 + d + (siblings along the path)",
  root at depth 0; the open question records it as settled.
- `tests/node.test.byn`: R6 test name says `1 + depth + siblings`, matching its assertion (no logic change).
- `work/todo.md`: the settled line removed.
- `docs/lessons/for-ai.md`: one line on the missing audit tools in the cloud session.

## Tests

```
$ bayan=$(bash scripts/install-bayan.sh)   # 0.5.1
$ "$bayan" test
running 504 tests in 4 modules
◆ 504 passed · 4.19s

$ "$bayan" test --only "1 + depth + siblings" -v
  ◆ lawh: R6: a 10,000-node tree, one leaf changed, visits at most 1 + depth + siblings along the path
      R6 10,000-node tree: leaf depth 4, siblings along the path 35, visits 40
◆ 1 passed · 0.01s
```

Not run: `structure-audit.js` and `laws-check.js` (AGENTS.md finish steps 5–6). This container has no
`~/.claude/tools/` and no `deno`. The change touches no code under `docs/laws/` proofs, only a test name.

## Open questions

- Two `work/todo.md` lines look already done by `1607adb` (test/harness-gaps) and were left for a human to drop:
  the `laws-style.test.byn` fallback to `t.root` (the harness now uses `try t.append`), and the O(n) `dump` test
  counting only `moves` (it now also holds `Table.steps` unchanged, and `depth` counts into `steps`).
- This was not a tasklist task, so the status window was not rolled.
- The session's harness named `claude/auto-2026-12-12-1-r7erll` as its branch; per the task prompt, only
  `auto/2026-12-12-1` was pushed.
