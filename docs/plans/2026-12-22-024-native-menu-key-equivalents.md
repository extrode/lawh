# Plan 024 — native menu shifted key equivalents

Date: 2026-12-22  
Branch: `fix/native-menu-key-equivalents`  
Ask: Midad, coordination board 2026-12-22 (blocking Midad plan 024)

## Problem

Lawh 7ecc60b builds `shift-cmd-g` as key `g` with Shift+Command and `shift-cmd-[` as `[` with
Shift+Command. It also synthesizes both NSEvent character fields from the unshifted chord character. AppKit can
therefore route a shifted press to a preceding unshifted item. Midad's driven and snapshot frames differ.

A local AppKit probe (`tmp/menu-shift-probe.swift`, log beside it) established the matching rule:

- With competing `cmd-g` then `shift-cmd-g` items, menu key `G` routes event characters `G` and ignoring-modifiers
  `g` to `cmd-g`; characters `G` and ignoring-modifiers `G` route to `shift-cmd-g`.
- Menu key `{` behaves the same way for `{`/`[` versus `{`/`{` with competing bracket items.
- This holds at key code 0, including with `cmd-a` and `shift-cmd-a` present. A disabled shifted item consumes its
  chord without falling through to the enabled unshifted twin. Synthetic Option+Shift+Command and Control+Shift
  letter events also match their uppercase items.

Neon reviewed the design twice; the second review incorporates these probe results and corrects the first proposal's
unshifted `charactersIgnoringModifiers` assumption.

## Design

1. Add pure `Native.shiftedCharacter` and `Native.unshiftedCharacter` helpers in `src/kit/platform/keys.byn`.
   Cover ASCII letters and the US-ANSI digit/punctuation shift pairs with literal returns, not string slices:
   `Native.keyFor`/`keyEvent` are leak-sensitive and Bayān does not free built strings, so these helpers and their
   shared implementation must not need `uses alloc`. Pass named keys, private-use characters, already shifted
   characters and non-ASCII text through. Document the US-ANSI layout scope; this is not a new cross-layout keyboard
   translator.
2. In `src/kit/platform/macos/menu.byn`, apply `shiftedCharacter` to the resolved key when the modifier mask contains
   Shift. Keep the Shift mask bit. Thus `shift-cmd-g` registers `G`, and `shift-cmd-[` registers `{`; unshifted and
   named-key equivalents stay unchanged.
3. In `Native.keyFor`, keep the existing lowercase/canonical-input check. Character chords with Shift put
   `shiftedCharacter(k)` in **both** `characters` and `plain`; already shifted input such as `"` passes through, and
   the quote key keeps code 39. `appkit.byn` already passes those fields to NSEvent and needs no change. Named,
   function and keypad keys return before this branch and stay unchanged. A noncanonical alias such as `shift-cmd-{`
   may normalize to the canonical `shift-cmd-[` event name.
4. In `Native.keyEvent`, choose `raw = latin ? key.ascii : key.plain` as today, then reverse-map `raw` when Shift is
   held before lowercasing it for a Command/Control chord name. Apply this after choosing either field, not only to
   `plain`: `asciiOf` calls `nativeAsciiOn(..., by: key.shift)` and `keyboard-layout.test.byn` proves that fallback is
   shifted too (`S`, `?`). This preserves canonical names such as `shift-cmd-g`, `shift-cmd-[` and `shift-cmd-/` for
   real and synthetic events, including when no menu owns the chord, and preserves driven/snapshot event-log parity.
5. Preserve the existing legacy quote exception: real Control-Shift-quote remains `ctrl-shift-"`, as required by
   `tests/edit-mac.test.byn` and the mac editing bindings. Therefore `unshiftedCharacter` deliberately does not map
   `"` back to `'`; do not migrate editing bindings in this task.

## Implementation and regression coverage

1. Extend `tests/platform-native.test.byn` for the shift pairs, passthrough cases, shifted `keyFor` character fields,
   canonical `keyEvent` round trips, real-like shifted punctuation, and unchanged named/function/keypad keys. Keep the
   existing Control-Shift-quote test green.
2. Extend `src/kit/platform/macos/menu.test.byn` for shifted key/mask construction and live `NSMenu` routing. Build
   competing `cmd-g`/`shift-cmd-g` and `cmd-[`/`shift-cmd-[` items in that order, plus `cmd-a`; construct events from
   `Native.keyFor`, including key code 0. Assert exactly one correct command and no duplicate key. Cover a disabled
   shifted item with an enabled unshifted twin, and Option/Control+Shift letters. Extend the event helper to allow
   distinct `characters` and `charactersIgnoringModifiers` where needed.
3. Extend `tests/control-menu-bar.test.byn` with the same competing pairs on the fake/snapshot route, including a
   disabled shifted item. Exact chord ownership must not fall through and no chord may emit both menu and key events.
4. Add a small `demo/menu-keys/` app (package and one main file) with a menu whose unshifted item precedes each
   shifted twin. Its visible label shows the last executed `control command` id or unhandled key, so matching blank
   frames cannot pass; do not enable `wantTicks`. Add `build demo/menu-keys/main.byn "$dir/menu-keys"` and a
   `menu-key-equivalents` case to `scripts/ui-check-macos.sh`, driving `cmd-g,shift-cmd-g,cmd-[,shift-cmd-[` and an
   unowned `shift-cmd-]`. The driven and snapshot event logs and PNGs must match; the final label proves the last
   shifted command rather than its unshifted predecessor. Generate
   `testdata/golden/native/menu-key-equivalents.png` only from an agreeing driven/snapshot run.
5. Keep the change scoped to key normalization, menu construction and these tests/demo. Do not change plan 014 or its
   blocked V3 work.

## Verification

```sh
B=$(bash scripts/install-bayan.sh)
"$B" test --only 'platform-native:' --only 'menu bar:' --only 'a chord maps' --only 'the NSMenu'
"$B" test
bash scripts/l10n-check.sh
git diff --check
deno run -A ~/.claude/tools/structure-audit.js
deno run -A ~/.claude/tools/laws-check.js --run
BAYAN="$B" bash scripts/with-screen.sh --watching bash scripts/ui-check-macos.sh --write
BAYAN="$B" bash scripts/with-screen.sh --watching bash scripts/perf-check.sh --native
```

The direct AppKit menu tests need no visible window. The final ui-check and native leak/perf gate need an unlocked
screen; if it is locked, record those gates as pending rather than treating snapshot-only success as driven verification. Neon must review the
final diff before integration. Report structure-audit errors and warnings separately.

## Progress

- Sol implemented the design in `5cb240f7`. Neon's early review found one medium allocation issue; follow-up
  `dcfa2ff9` replaced all 47 slice mappings with literal returns and removed `uses alloc` from the helpers. Sol's
  focused 72 and full 2,789 tests passed after that change.
- Neon's final review of `1bb8873f...6b2e9d6d` found no high/medium issues. Main integrated it as `c9003ed7`.
- Main's independent gates passed: 72 focused tests, 2,789 full-suite tests (11.63 s), demo build, l10n-check and
  `git diff --check`. Structure audit reported 0 errors and 113 known warnings (exit 1). The standard full laws command
  printed `All laws hold. (36 enacted, 19 proposed)`, exit 0.
- The screen remains asleep/locked (`with-screen.sh` exit 4). Driven/snapshot parity, the native golden and native
  leak/perf remain pending; no golden has been generated. M1 therefore remains unchecked.
