# Midad 024 menu keys — working handoff

Date: 2026-12-22

## Branches and commits

- Parent: `fix/native-menu-key-equivalents` in `tmp/menu-key-equivalents`; implementation merge `c9003ed7`.
- Sol integration: `sol/menu-keys-integration` in `tmp/sol-menu-keys`, HEAD `6b2e9d6d`.
- Sol `builder-gpt-qbi6` is idle. Implementation `5cb240f7`; allocation follow-up `dcfa2ff9`; worker merges
  `65b3adb1` and `6b2e9d6d`.
- Main Lawh checkout remains on `feat/grid-group-headers-icon-view` at `91bfda1d`; plan 014 V3 is untouched and still
  blocked on both owner decisions on the coordination board (re-checked 2026-12-22).

## Review and verification

- Neon's early review found slicing/`uses alloc` in the shift helpers. Sol replaced all 47 pairs with literal returns
  and removed `uses alloc` from the public helpers/shared implementation. Focused 72 and full 2,789 tests passed again.
- Neon's final review of `1bb8873f...6b2e9d6d` returned **no high or medium findings**. Main merged it as `c9003ed7`.
- Sol's initial standard laws run eventually printed `All laws hold. (36 enacted, 19 proposed)`, exit 0. Main has
  started a fresh final laws run after integration; its result is not yet recorded here.
- Main's final focused/full/demo/l10n/diff/structure gates are running. Parent baseline was 2,782 tests.
- `with-screen.sh --watching` still exits 4 (`screen asleep or locked`). No driven ui-check, native golden, or native
  perf/leak pass may be claimed. Sol inspected a snapshot-only demo PNG; that is not driven verification.

## Remaining

1. Record main's final gate results, including the standard full laws verdict and structure errors/warnings separately.
2. When the screen is unlocked, run `scripts/ui-check-macos.sh --write` and `scripts/perf-check.sh --native` through
   `scripts/with-screen.sh --watching`. Generate `testdata/golden/native/menu-key-equivalents.png` only from an
   agreeing driven/snapshot run and inspect it.
3. Only after every M1 criterion passes, tick M1 and rotate `work/status`; update the plan, this handoff and the
   coordination board with exact commits/results. If the screen remains locked, leave M1 current and explicitly blocked.
