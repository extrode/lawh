# 001 — Hybrid core; the text layer lives in Lawh, promotable to Bayān std.text

Date: 2026-12-09. Decided by the owner.

## Decisions

1. **Hybrid core.** A static node table built from markup; only regions marked dirty are re-evaluated each frame.
   Chosen over a classic retained widget tree and over immediate mode. Keeps stable node ids (accessibility),
   cheap idle and damage-only redraw.
2. **The text layer lives in Lawh as `kit.ui.text`** (UAX #9 BiDi, UAX #29 graphemes, character width, later
   line breaking). Midad uses it instead of writing its own. Chosen over keeping it in Midad (harder to share)
   and over writing it in Bayān `std.text` now (slower landing gate, tied to Bayān releases).

## Rule that keeps decision 2 reversible

`kit.ui.text` imports only Bayān `core` and `std`, never another Lawh module. Its API follows the shape Bayān plans
for `std.text` (`docs/bayan-library-tiers.md:109` in the bayan repo: ordinal and invariant only, `graphemes`), and its
Unicode tables are generated from the Unicode data files the way Bayān generates its case tables. Moving it into Bayān
later is then a file move plus Bayān's landing gate, with no rewrite.

## Consequences

- Lawh's tasklist gains the text spec as T2, ahead of the renderer, because Midad's buffer and cursor work need it.
- Midad's spec 001 becomes the rope and buffer; its old T1 (text layer) moves here.
