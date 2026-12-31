---
id: L064
title: The focus is never lost
status: enacted
enacted: 2026-12-31
kind: invariant
scope: src/kit/ui/control/focus.byn, src/kit/ui/control/overlay.byn, src/kit/ui/control/ui.byn
proof: tests/control-focus.test.byn, tests/ui-fuzz.test.byn
check: bash scripts/check-law.sh L064
---

## Statement
While the window has an enabled control, the focus is on one that is shown and enabled, or it was never given. A
focused control that is disabled (after one frame), hidden, or removed passes focus to the next; dialogs, popovers and
menus take focus on open and restore it on close even if the opener is gone (spec 023, law LB; R20–R22; X2, X3).

## Counterexample looks like
A button holds focus and is removed, hidden (`setShown(false)` or `display: none`), or disabled for more than a frame,
and focus becomes null instead of moving to the next shown, enabled control; or closing a menu whose opener was removed
leaves focus nowhere.

## Proof notes
Enacted 2026-12-31:
- `tests/control-focus.test.byn`: seeded focus fuzz (`023 LB: seeded fuzz never leaves focus nowhere while an enabled
  control exists`, 5 seeds x 60 steps mixing Tab/Shift-Tab, enable/disable, `setShown`, `display: none`, node removal,
  and modal/popover/menu overlays) plus targeted R20–R22 tests.
- `UiFuzz` (`src/kit/ui/testkit/fuzz.byn`, `uiFuzzRules`) and `tests/ui-fuzz.test.byn`: enforces `AxNeed.focusKept`
  (X3) and `AxNeed.focusValid` (X2) after every step once focus has been given (`023 LB: UiFuzz enforces X3
  (focusKept) across live gallery dialog and menu steps once focus is given`).
- `tests/platform-ax-rules.test.byn`: tests X2 (`focusValid`) and X3 (`focusKept`) directly on passing and breaking
  trees.
