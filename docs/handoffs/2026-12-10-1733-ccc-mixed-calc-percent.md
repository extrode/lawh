# Brief (ccc): a calc() with a percentage term stays percentage-based

**Branch:** `fix/mixed-calc-percent`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
`work/todo.md` line "LOW (Fable review 2026-12-10, zero percent)": `calc(50% - 50% + 10px)` and `calc(0% + 0px)` convert to points in `src/kit/css/values.byn` `convert`, but CSS keeps any calc with a percentage term percentage-based. Owner decision 2026-12-10: percent-only zeros stay `.percent(0)` (already done); this extends it to mixed calc, emitting `.calc(0, px)` (percent part 0, px part kept), not `.points`. Px-only properties keep refusing any percentage term.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `docs/laws/012-*.md`, `src/kit/css/values.byn` (`Quant`, `convert`, the `pctOnly` flag), `tests/css-values.test.byn` test "R2 a percent-only zero stays a percentage; a px-only property refuses it".
2. Add a "has a percent term" flag to `Quant` (set by any `%` operand, kept through `+ - * /`, `min`/`max`/`clamp`), and use it where `pct == 0.0` currently decides points vs percent/calc.
3. Tests in `tests/css-values.test.byn`: the two examples above on `block-size`, `calc(10px - 10px)` still points, `margin-inline-start: calc(0% + 0px)` invalid. Toolchain: `bash scripts/install-bayan.sh` then the `bayan test` it installs (see README); also `bash scripts/check-style.sh`, `check-style-goldens.sh`, `check-style-a8.sh`, and `deno run -A` is not available, so skip laws-check and say so. Break-check: revert the flag use (change the file's length), see the new test fail, restore with `git checkout --`.
4. Remove the todo line, add a `CHANGELOG.md` Fixed line under `## [Unreleased]`. Commit (conventional prefix, no AI attribution), push the branch.

## Report (last message)
The change, test counts, break-check result, anything left open.
