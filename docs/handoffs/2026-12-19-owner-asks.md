# What's waiting on you, 2026-12-19 (evening)

One page. Each decision has a default I'll use if you say nothing.

## Status

| | What |
|---|---|
| **Working on now** | Dalil's asks: the grid takes an app's cells (blocks Dalil's columns); grid header sort; grid keys, mouse, open and multi-select (lead-b4h4). F1–F12 chords, select-a-range and a placeholder in fields, `Chord.display` "⇧⌘P" (builder-6ws9). Branch `feat/dalil-2026-12-19`. |
| **Done today** | Fixed the arrow loop in mixed Arabic/Latin text (decision 010 amended). Firefox and WebKit probes plus an engine comparison. A hand-test page: `tools/caret-compare/caret-test.html`. Bidi research and 29 fixture tests. Before that: logical bidi caret, RTL field alignment, the editor playground, the two sort orders, the api-d prototype (doc 022), laws L041 and L045 enacted, a Linux gate host. |
| **Next** | Dalil P2 (tree rows, styled spans, ellipsis, file icons and thumbnails, command registry, context menu and menu bar) once you pick the API (item 2 below). Then the 0.2.0 cut. |

## Next release: 0.2.0 (target ~12-31, plan `docs/plans/2026-12-18-011-release-0-2-0.md`)

- **Already in:** the UI test kit (spec 014). Memory and speed gates. Leak fixes (1.39 GB → 20 MB headless). Text torture: UAX #14 line breaking and laws L020–L022. Native parity twins. Live resize. The data grid (sort, 1M rows, selection). The text view (wrap, multi-caret, long lines). The bidi caret. The website at lawh.extrode.com.
- **Left:** move the Bayān pin to 0.5.7. Rename `ui.fail` → `ui.stop`. Your decisions below. Rewrite CHANGELOG `[Unreleased]` (it lags dev). Cut with `scripts/release/`.
- **Not in 0.2.0:** Dalil's P2/P3 controls and theming go to 0.3.0. GPU and the VoiceOver pass go to 0.4.0.
- **My suggestion:** put Dalil's P1 (cells, sort, keys) in 0.2.0, because Dalil is blocked on it.

## Answered (owner, 2026-12-19 evening)

- Dalil's grid blockers are in 0.2.0; themes and the other controls in 0.3.0 (plan 011 updated).
- Looks: **(B), further:** native theme and native controls by default on each OS, so users can't tell; separate
  themes per OS; unified Lawh themes maybe later. Recorded as decision 011.
- Laws: enact all three. L055 enacted; L054 enacted for Lawh order (system order split out as L057, proven per
  platform); L056 gets its proof tests next, then is enacted.
- Linux host: already done (ghosthive); bt01 and WSL on two Windows machines also exist.
- API (d)/(a): owner needs more time.

## Decisions waiting on you

1. **→ in Arabic text.** Should → move backward (Lawh now, so the caret moves right on screen) or always forward, as in Firefox's logical mode? See `docs/research/caret-engines-2026-12-19.md`. *Default: backward.*
2. **App API: (d) or (a).** See `docs/architecture/022-app-api-we-love.md` and `examples/api-d`. Bayān's and Dalil's answers are in `~/Developer/ikhbat.org/handoff/lawh-api-022-2026-12-19/README.md`. *Default: (d). It shapes 0.3.0 and Dalil P2.*
3. **Laws L054–L056.** See `docs/handoffs/2026-12-19-decisions-brief.md` §3 and `docs/handoffs/2026-12-18-laws-explained.md`. *Default: none enacted.*
4. **Grid at 10M rows.** Is ≤ 33 ms for the first screen a firm target? Is the ICU `orderCacheMb` limit right, given the 10M run peaked at 4.2 GB? See `docs/handoffs/2026-12-19-night-digest.md` "Waiting on you" 3–4. *Default: 10M may be slower; 1M must meet 33 ms.*
5. **Text view choices** (same digest, 5):
   - a tab keeps its unwrapped width;
   - copying several selections joins them with newlines;
   - ⌥⌫ deletes a whole character.

   *Default: all three as written.*
6. **Watching mode.** May correctness gates run while you're at the machine? *Default: no screen use without asking.*
7. **Release 0.2.0 scope.** Pull Dalil P1 into 0.2.0? *Default: yes.*

## Shortcuts: Lawh's job or the app's?

Both, split like this:

- **Lawh owns the machinery and the per-OS defaults:**
  - every device's events reach the app: keys (F1–F12 included), physical key codes for non-US layouts (Midad's ask), mouse buttons, trackpad swipes and pinch, touch and pen later;
  - chord parsing and display ("⇧⌘P" on macOS, "Ctrl+Shift+P" elsewhere);
  - the command registry with several chords per command;
  - the native menu bar built from it;
  - every standard text-editing and list or grid binding per OS (spec 006 already does this for fields).

  An app gets a correct, native-feeling set without writing one binding.
- **The app owns its commands and its bindings:**
  - what F2 means in Dalil, what ⌘P opens in Midad;
  - user rebinding and its settings UI;
  - resolving conflicts between its own commands.

  Lawh refuses or reports a chord that collides with an OS-reserved one.
- **Rule of thumb:** if two apps would write the same code, it's Lawh's.

## Theming, good defaults and native looks

What you decided on 2026-12-12 (`docs/specs/011-standard-controls/011-design-language.md` §7.2):

- one Lawh theme everywhere, tuned per OS: font, accent, scroll bars, sizes, radii, focus ring;
- native-looking themes (Aqua-like, Fluent-like, Adwaita-like) are optional stylesheets for 0.3.0. They wait for `box-shadow` and gradients;
- real native widgets were rejected.

**Lawh's job:** good defaults that need no styling (light, dark, high contrast, RTL), the per-OS tuning, and the theme mechanism, which is a stylesheet the app can extend. That stylesheet is Dalil's ask: an app CSS sheet merged after the kit's.

**The app's job:** its brand on top, such as Dalil's active-pane accent.

**To decide (8):** you now say "native OS looks for each OS". Does that mean:

- **(A′)** keep the Lawh theme as the default and ship the three native-like sheets as options in 0.3.0; or
- **(B)** make the native-like sheet the default on each OS?

B costs more: each OS gets its own sheet, its own goldens and parity checks (spec 016 already measures look against AppKit and SwiftUI twins), and it needs shadows, gradients and vibrancy (Dalil also asks for sidebar material) in the style compiler first.

*Default: A′, with macOS's native-like sheet first, since Dalil and Midad are Mac-first.*
