# Brief (ccc): scope structural-selector child marks

**Branch:** `perf/style-structural-scope`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them).

## Goal
Two `work/todo.md` lines, same cause, in `src/kit/ui/style/resolver.byn`:
- "LOW (005 review): with a structural selector in an ancestor step, `childrenChanged` marks every child subtree,
  broader than the siblings whose match can change."
- "LOW perf (005 review 2): `ancestorStructural` is sheet-wide, so one structural ancestor step makes every
  `childrenChanged` mark all child subtrees of any parent; scope it to parents whose children can match the step."
After a child insert/remove under parent P, re-resolve only the subtrees whose match can change: children of P whose
own compound (the structural step) can match them, plus their descendants for an ancestor-step use. Law L011
(`docs/laws/011-*.md`, test `tests/laws-style.test.byn`) must keep holding: no stale style after any edit.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/005-style-compiler/005-spec.md`
   and `005-plan.md` (resolver, incremental), `src/kit/ui/style/resolver.byn` (`childrenChanged`,
   `ancestorStructural`, `usesStructural`, `Positions`), `tests/style-resolver.test.byn` (`rs*` helpers).
2. Scope the marks; keep it simple (for example, record per structural ancestor step the class/tag/role it requires
   and mark only children of P that carry it). If the precise rule needs a selector feature you cannot test, take the
   narrower safe step and say what is left.
3. Tests in `tests/style-resolver.test.byn`: a sheet with `.list > .item:first-child .label` and a sibling subtree
   under P without `.item`; an insert at P's front re-resolves the `.item` subtrees and not the other (assert with
   `s.resolved` or a counter); the first `.label` gets the style and the old first loses it.
   `"$bayan" test` passes in full, `bash scripts/check-style.sh`, `check-style-goldens.sh`, `check-style-a8.sh`
   exit 0, and `deno`-free law gate: `bash scripts/check-law.sh L011` exits 0. Break-check: over-narrow the scope
   (mark nothing), see a test fail; `git checkout --`.
4. Remove both todo lines; one line under `## [Unreleased]` → Changed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The rule chosen and why it is not stale, files, test count and result, each break-check, anything left open.
