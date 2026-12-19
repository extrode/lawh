# Owner digest: the $40 run (2026-12-19)

Everything here is merged into `dev` and pushed (`origin`, at the latest merge). 2,421 tests pass, goldens and
l10n are clean, and the macOS/Linux/Windows build check is green.

## Spend

About **$26 of $40**, from 12 paid workers ($0.12–$3.51 each). Neon (free) handled reviews, the design
questions and 6 of the fixes. About $14 is left.

## What shipped

**Data grid (spec 017, for Dalil)**
- **The grid is now a real control.** `ui.grid` is a node with 16 parts at any row count (T12a).
  - Its setters repaint only the cells that changed (T12b).
  - It paints rows and cells (T11) and keeps a window of rows (T10).
  - Hover follows the mouse (part of T14a).
- **Native text shaping.** Grid cells now shape through the platform, so they match labels glyph for glyph, Arabic included. They used to use a one-glyph-per-character stand-in.
- **Sort fixed for shared-prefix text.** Visible-first sort on text whose values share a long prefix now takes **7 ms** (top) and **17 ms** (deep) at 1M rows. It was 47 and 93 ms; the target is 33 ms.
- **Real CSV.** The 255 MB crime sample reads as 1,004,895 rows × 28 columns in **1.3 s**, with a 4.4 MB peak. A file-fixture writer for Dalil's tests writes 1M rows in 0.15 s.

**Text view (spec 018, for Midad)**
- **The text view is now a real control.** `ui.textView` is a node (T12a) with keys, mouse, IME and focus wired in (T12b).
  - The whole spec 006 edit catalogue runs through it: 174 rows × mac, gtk and windows.
  - It paints (T11) and has IME (T10).
- **Long lines meet the speed target.** A key on a 1 MB line takes **2.5 ms**; it was 5.3 ms and the target is 3.5 ms.
  - The fix was 8 KB chunks instead of the spec's 16 KB, plus windowed reads. **T9 is ticked.**
  - Layout memory at 10 MB is 3.4 MB.
- **Wrapped lines.** Clicks and reveal now land on the right row when lines wrap.
- **Native shaping**, as for the grid.

**Gates and fixes**
- **Driver flakes fixed.** The `receives` timeouts and the window-not-settled flakes are gone; ui-check, driver-check and look-check each passed twice.
- **Build stamps.** Every build script now stamps the build, and a new version check runs in `l10n-check.sh`.
- **Proposed laws.** L054–L056 are written as proposed and wait for you.
- **Midad's clipboard ask is fixed.** A leading BOM now survives a paste.

## Midad and Dalil

I told both, on the board and in `~/Developer/ikhbat.org/handoff/lawh-ui-tests-2026-12-19/`:
- what Lawh's tests already prove, so they stop repeating it;
- which new tests would add value;
- to move to `ui.textView` (Midad) and `ui.grid` (Dalil).

## Waiting on you

1. **TextField split caret (spec 015 R3/R4).** It's on a held branch because it changes tests that record native behavior. Choose: spec 015 or native parity.
2. **10M rows** still misses the 33 ms first screen. Should 33 ms hold at 10M, or only at 1M?
3. **Laws L054–L056**, and the earlier law merges: enact them or not.
4. **`LAWH_LINUX_HOST`** for the linux gate. It's the only failing gate.
5. API option (a), the text-view choices (tab width, copy joins, ⌥⌫) and VoiceOver limits, as in the night digest.

## Not done

- Timed runs on screen (launch, typing p95, Flat on the real sample) need a quiet machine.
- Grid: theming, bidi, header, keys, clipboard and edit (T13–T22).
- Text view: drag and drop and large clipboard copies (T12c), scroll (T13).
- Small follow-ups are in `work/todo.md`.
