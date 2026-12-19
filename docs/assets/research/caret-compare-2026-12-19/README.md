# Caret in mixed English/Arabic: macOS vs Lawh today vs spec 015 (2026-12-19)

`caret-compare.png`: Case A is `ab سلام cd` with 7×→ then 7×← from byte 0. Case B (R4) is an Arabic line then an empty line, with 5×← then 5×→. Each column is one keypress. The label gives the caret's byte, plus the affinity where there is one. A red cell differs from row 1 in byte or line, and "≠ macOS spot" means the caret is also drawn somewhere else. Per-row strips are `<case>-<row>.png`; the raw numbers are in `data/`. To rebuild: `bash tools/caret-compare/run.sh` (off-screen only).

1. **macOS**: an off-screen NSTextView (TextKit 2) with `moveRight:`/`moveLeft:` sent directly. The caret is AppKit's own `NSTextInsertionIndicator` frame. AppKit shows only one caret at every step, never a split one.
2. **Lawh today (dev)**: a mac-convention `TextField` (CoreText-shaped layout) gets `right`/`left` through `TextField.handle`. The caret is drawn at `layout.caretX`, as FieldView does.
3. **Spec 015 R3 model** (branch `neon/202612182108-t60z`, unchanged): the primary caret is drawn at `stopX(caret, affinity)`. The orange half bar marks the same byte at the other affinity. The branch itself paints no secondary caret.
4. **Spec 015 as painted**: what the branch actually puts on screen. FieldView and UiField still call `caretX(caret)`, which ignores affinity.

Where Lawh today differs from macOS:
- Case A: **the caret is in the same spot as macOS after every keypress**, but the byte differs at the two direction boundaries. After →3 and ←4 Lawh is at byte 11 where macOS is at byte 3, and after →7 at byte 3 where macOS is at 11. Typing there would insert into the other run.
- Case B: on the empty line macOS (and the branch) ignore →. Lawh today goes back up to the Arabic line (bytes 8, 6, 4, 2, 0).
- Branch: its bytes match macOS at →3, but it differs at →7 and ←4. As painted, the caret jumps to the far boundary at →3 and ←4 (row 4). Case B matches macOS.
