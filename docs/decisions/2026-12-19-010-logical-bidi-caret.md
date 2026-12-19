# 010 — Logical bidi caret, browser placement (2026-12-19)

**Decision (owner):** in `TextField` and the text view, on every platform and convention, caret moves in mixed
Arabic/Latin text follow modern browsers (Chromium, measured: `testdata/caret/*.json`, `tools/caret-compare/chromium-probe.py`).

- ←/→ pass one grapheme in memory order. The arrow's direction comes from the caret line's paragraph: → is forward in
  an LTR paragraph, backward in an RTL one (a "\n" is one grapheme, so the caret crosses lines). ⌥←/⌥→ and ⇧-moves
  follow the same rule.
- Placement: a byte at a direction change has two spots (trailing edge of the grapheme before, leading edge of the one
  after); the caret is drawn at the leftmost. This reproduces every Chromium step probed (LTR and RTL paragraphs,
  nested digits, line starts and ends). `CaretStops.browserSlot`.
- Every paragraph gets its own direction from its first strong character (UAX #9 P2/P3). Chromium gives a paragraph
  with no strong character LTR, left-aligned (probed; it does not follow the paragraph before).

Supersedes spec 015 R3 (split caret) and R4 (visual moves). Native parity no longer applies to arrows in bidi text.

## Amendment (2026-12-19, owner)

The first bullet looped: in the playground, holding → from the start of `ab سلام cd\nسلام…` reached line 2's start,
where → (backward in an RTL paragraph) took the caret back to line 1's end, forever; ← did the same. Chromium does
this too: it is the probe quirk the bullet copied.

- **Rule:** one held arrow visits every caret position once and stops at an end of the text.
- ←/→ (and ⌥←/⌥→, ⇧-moves) take their direction from the **text**, not the caret's line: its first strong
  character outside isolates (`Bidi.firstStrong`; the text view reads at most the first 64 KB), left to right when
  there is none. → is forward in LTR text and backward in RTL text, on every line. A selection collapses by the same
  direction.
- Placement, per-paragraph direction and alignment are unchanged.
- Tests: `tests/caret-walk.test.byn` (every arrow and word walk, field and view, fixture and mixed multi-paragraph
  texts). `tests/caret-fixtures.test.byn` still matches Chromium step for step, up to the first step that starts in a
  paragraph against the text's direction, where Lawh leaves Chromium on purpose.
