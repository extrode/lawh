# Auto session 2026-12-14-1 — result

## Item picked

From `work/todo.md`:

> 007 driver: `Response.line()` (src/kit/driver/protocol.byn ~311) writes hello `capabilities` only when `backend` is
> non-empty, so a hello with an empty backend drops them (gate note on T1b, 2026-12-11).

Not taken by another branch: the only other `auto/*` branch on origin, `auto/2026-12-12-1`, took the spec 001 R6
wording line (still unmerged, so that line stays in todo).

Why this one: it has an exact acceptance test and runs on Linux. Higher items were skipped:

- IME, Option key, MEDIUM Swift host review, `MacHost.roleOf`: macOS only.
- `Set<StateFlag>`, `checked` rename, `Table.make(tag:)`: blocked on Bayān.
- `check-unicode-tables.sh` in CI: needs `.github`, off limits.
- Spec 005 theme invalidation and "Later" items: need a design call.
- `laws-style.test.byn` fallback and O(n) `dump` count lines: already done (tests use `try t.append` and count
  `t.steps`), as `auto/2026-12-12-1` noted. Left for a human to drop.

## What changed

- `src/kit/driver/protocol.byn` `Response.line()`: `backend` is written when non-empty; `capabilities` is written when
  `backend` is non-empty **or** the list is non-empty. A hello with a backend and no capabilities still writes
  `"capabilities": []` as before, so existing output is unchanged.
- `tests/driver-protocol.test.byn`: new test "T1b a hello answer with no backend still carries its capabilities"
  (round-trip keeps `["snap"]`, writes no `backend`; a plain accept writes no `capabilities`).
- `work/todo.md`: fixed line removed; new line for the Linux link failure below.
- `docs/lessons/for-ai.md`: how to run the suite in a Linux container.

## Tests

`bayan test` does not link on linux-x64 at the 0.5.3 pin (undefined `objc_msgSend`, CF/CG/CT/AX symbols,
`clock_gettime_nsec_np`). Run here through a local wrapper, not committed:

```
$ cat $SCRATCH/cc-linux-stub.sh
exec cc "$@" -Wl,--unresolved-symbols=ignore-all
$ export BAYAN_CC=$SCRATCH/cc-linux-stub.sh
$ bayan=$(bash scripts/install-bayan.sh)   # 0.5.3

# new test before the fix
$ "$bayan" test --only "no backend still carries"
  ✗ lawh: T1b a hello answer with no backend still carries its capabilities
      assert back.capabilities.length == 1
                               0
◆ 0 passed · ✗ 1 failed · 0 pending · 0.04s

# after the fix
$ "$bayan" test --only "T1b"
◆ 11 passed · 0.07s

$ "$bayan" test
◆ 1624 passed · ✗ 83 failed · 0 pending · 5.45s
```

The 83 failures are panics in tests that reach the stubbed macOS calls. The same 83 fail on the unchanged tree
(`git stash`; `bayan test --json`: 1623 pass, 83 panic). The failing names are identical before and after; the only
difference is the new test passing.

```
$ PATH=tmp/bayan/bayan-0.5.3-linux-x64:$PATH bash scripts/l10n-check.sh
generated files: fresh run identical, sums match, catalogs compile
```

Not run: `structure-audit.js` and `laws-check.js` (AGENTS.md steps 5–6). This container has no `~/.claude/tools/`
and no `deno`. `scripts/build-check.sh` was not run: the change does not touch the `Response` API, only its output.

## Open questions

- The Linux link failure is now a todo line. It breaks the constitution's headless rule, and CI on Linux would hit it
  if it runs `bayan test`. Was this known?
- Should a hello with a backend and no capabilities keep writing `"capabilities": []`? Kept for compatibility. The
  parser accepts the field missing either way.
- Not a tasklist task, so the status window was not rolled.
- The session harness named `claude/auto-2026-12-14-1-6uodl7` as its branch. As the task prompt asked, only
  `auto/2026-12-14-1` was pushed.
