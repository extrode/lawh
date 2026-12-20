# 012 — Bidi arrows: the OS's way by default, the other way as a user setting (2026-12-19)

**Decision (owner, after watching TextEdit):** arrows in mixed English and Arabic text move the way the OS's own text
views do, by default. The user can switch to the other way in a setting. Neither is clearly better without weeks of
typing both languages; the default is the safe one (decision 011: users shouldn't tell the app from a native one).

- **Two styles.** *Visual*: → moves the caret right on screen, as macOS's NSTextView and the native field tests record
  (`tests/edit-mac`, `ui-caret.test.byn`). *Logical*: → moves forward or backward in the text by the text's first
  strong letter (decision 010 as amended today), as Lawh does now.
- **Default per OS:** whatever that OS's own text views do. macOS: visual. Windows and GTK: to be recorded from their
  native controls before their backends ship (spec 016 parity).
- **Setting:** one app-wide preference, kept by the kit (like the caret blink), and an API to read and set it, so an
  app can put it in its settings. Fields, text views and grids' inline editors all follow it.
- **The walk rule holds in both styles** (law-to-be, `tests/caret-walk.test.byn`): one held arrow never loops and
  reaches an edge. In logical style it visits every caret position once; in visual style it visits every *screen*
  position once (a boundary offset can show twice, as at `ab|سلام`), moving one way on screen.

Amends decision 010 (logical becomes the setting's other value, not the only behaviour). Work: `work/tasklist.md` C1.
