# Caret demo mouse editing: result (2026-12-11)

A click places the caret at the nearest slot (`LineGeometry.nearestSlot`), a drag selects from the press, a
shift-click extends from the anchor. New UI-script names `shift-click:XxY` and `drag:X1xY1-X2xY2`; `PlatformEvent`
carries `shift`. Native case `caret-mouse` added to `scripts/ui-check-macos.sh` with its golden.

## Golden changed: caret-walk

`testdata/native/caret-walk.png` was regenerated because its script's `click:100x60` now acts: it lands in the text
band and moves the caret, where before the demo ignored clicks. Nothing else in the case changed. Check: with the
demo's mouse-down branch disabled (`&& false`) and the pre-branch golden (`feat/caret-editing`) restored,
`scripts/ui-check-macos.sh` failed only `caret-mouse`, so `caret-walk` still matched its old golden.
`testdata/demo/caret-walk.txt` and the other goldens and event logs are unchanged.

## Break-checks

Each break was applied on c261a05, the named tests run (`bayan test --only …`), the file restored with
`git checkout --`. All 17 failed as expected (exit 3); the full suite passed afterwards (579).

| Broke | Tests that failed |
|---|---|
| geometry.byn: `gap < bestGap` to `gap <= bestGap` | "geometry: nearestSlot takes the left slot at a midpoint" |
| geometry.byn: past the end returns `1` | "nearestSlot on an empty line is slot 0", "nearestSlot clamps left of the line to 0 and past its end to the last slot" |
| geometry.byn: `bestGap = pos + 100.0` | "geometry: nearestSlot gives the slot boundary closest to x" |
| caret.byn `place`: `caret = slot` (no stop lookup) | "caret-editor: a click on an Arabic line takes the visual slot: slot 0 is the logical end" |
| caret.byn `place`: anchor always collapses | "caret-editor: a drag keeps the press as the anchor …", "caret-editor: shift-click extends the selection from the anchor" |
| caret.byn `place`: `anchor = caret if extend` (inverted) | 7: "caret-editor: a click puts the caret at a slot and collapses the selection", the drag and shift-click editor tests, and the four ui-caret mouse tests |
| caret.byn `place`: `typing = false` removed | "caret-editor: a click ends the typing step" |
| caret.byn run: press `extend: false` | "ui-caret: shift-click extends the selection from the anchor; a plain click collapses it" |
| caret.byn run: drag move `extend: false` | "ui-caret: a drag selects from the press to each move, one frame per move" |
| caret.byn run: band top `e.y >= 0.0` | "ui-caret: a click above or below the text band, a release, or a move with no press draws nothing" |
| caret.byn run: release no longer clears `pressed` | same test |
| caret.byn run: press x offset by 10 | "ui-caret: a click inside the Arabic run puts the caret at the nearest slot, logically backwards" |
| options.byn: shift-click down line without ` shift` | "platform-native: script names for shift-click and drag become mouse lines" |
| options.byn: drag midpoint not truncated | same test |
| options.byn: `ends.length != 2` to `< 2` | "platform-native: bad shift-click and drag forms append nothing" |
| options.byn: `shift-click:XxY` dropped from the usage | same test |
| platform.byn `line()`: no ` shift` | "platform: an event's line is the event line that gives it", "platform: event lines read back to the same line" |
| platform.byn parse: `held = false` | "platform: a mouse line's trailing shift sets shift …", "platform: event lines read back to the same line" |
| caret.byn run: drag move `extend: false` (native) | `scripts/ui-check-macos.sh` exit 1, only "caret-mouse: the frame differs from testdata/native/caret-mouse.png" |
