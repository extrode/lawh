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
