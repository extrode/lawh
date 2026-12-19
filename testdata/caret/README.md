# Caret fixtures

Browser caret walks over mixed Arabic/Latin texts, written by `tools/caret-compare/browser-probe.py` (decision 010).
Each `<case>.json` holds the text, the glyph boxes and three key runs (`right`, `words`, `fromEnd`): per step the
byte reached, its x and its visual slot.

| Path | Engine |
|---|---|
| `*.json` | Chromium (headless shell). `tests/caret-fixtures.test.byn` matches Lawh to it |
| `firefox-style0/` | Firefox, `bidi.edit.caret_movement_style` 0 (logical) |
| `firefox-style1/` | Firefox, 1 (visual) |
| `firefox-style2/` | Firefox, 2 (hybrid, its default; plain arrows move visually) |
| `webkit/` | WebKit (Playwright's build) |

What they show: `docs/research/caret-engines-2026-12-19.md`.
