# 004 — How a focused text field shows in the accessibility tree (option A+)

Date: 2026-12-11. Decided by the owner after a native probe.

## Context

On macOS the keyboard goes to a hidden 1×1 NSTextView (the input view). The field the user sees is a Lawh node
published as a setter-only NSAccessibilityElement. Three layouts were probed (`tmp/ax-focus-probe/`, run with
`run.sh`; reviews by Neon and Fable in `tmp/textfield-review/`):

| Layout | Field in the tree once | Value and selection readable | App's focused element | Typing |
|---|---|---|---|---|
| a (before) | no | no | an unnamed empty text field | yes |
| a-plus | yes | yes | the input view, id `lawh.input`, empty | yes |
| c2 (input view hidden from AX) | yes | yes | the window | yes |

## Decision

A+: the focused field keeps its own element with value and selected range; the input view gets the accessibility
identifier `lawh.input` and nothing is mirrored onto it; the UI driver leaves `lawh.input` out of its tree and
takes focus from the app channel, not from `AXFocusedUIElement`.

## Consequences

- Until callbacks, VoiceOver lands on `lawh.input` and reads it as empty.
- With Bayān callbacks (probe `tmp/callbacks-probe/`, case 4 passed on bayan dev 18105cdc84), the input view
  answers `accessibilityValue` and `accessibilitySelectedTextRange` with the focused field's, so VoiceOver and
  the driver see the same text. That work is the callback backend plan (P6).
- Rejected: c2 (focus lands on the window, so nothing tells a screen reader where typing goes); B (both reviews
  rejected it); Neon's C1, a 15-line Objective-C override (decision 003 puts new input-view accessibility behind
  Bayān callbacks instead of C sources).
