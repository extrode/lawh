# Lessons for AI agents: kit internals

Part of `for-ai.md` (its editing rules apply). Key: →2001 = error BYN2001.

## 5. Kit internals across files (cap 12)

- Page = `ui.column(to: ui.root)`: kit pads only `window > .column`. Growing column holding a scroll view needs `min-block-size: 0` (flex item's auto minimum = content height).
- Label text is placed by its own paragraph's direction (`TextShaper.place`), not `text-align` (parsed, never applied) or parent `direction`: keep labels at own width; extra columns out of flow.
- `position: relative` paints after in-flow boxes: positioning a control reorders demo transcripts (testdata/demo/*.txt), not the picture.
- `pipeline.setRuns` overwrites every run's colour w/ node ink: multi-colour label calls `renderer.setRuns` itself. Declare `setRects` bands as damage (`setDamage`) before they shrink, or old bands stay.
- A driven run idling after its script must present or call `Platform.keepFrame` every turn, or it never ends.
- `kit.io` doesn't build for Windows: `kit.ui.control` must not import it (build-check `windows-x64` fails).
- Kit places grid scroll bars (`uiGridPlace`), not `scrollView`/`list` CSS: overlay-bar rules must name `table > scrollBar` too. Grid parts are hidden probe nodes under `table` (`control-grid-node` counts them).
- Grid scroll range: measure from assigned content size, not overflow (translating content can create overflow even after rows fit).
- `overflow: hidden` clips at padding box; a field's row label inherits `white-space: nowrap` from `textInput`.
- Changing gallery layout moves tests/ui-fuzz.test.byn A6's planted-failure seed: pick one whose shrink has no `wait:`.
- Arrows move visually by default (decision 012): logical-move tests set `.logical` on field (`setArrowStyle`) & view (`arrowStyle`). By hand, W2 makes digits after Arabic AN: `15%` shows `%15`.
- Copying a reference engine copies its bugs (Chromium & Firefox arrows loop at other-direction paragraphs): check held-key walk is monotone (tests/caret-walk.test.byn); time-limit each Playwright WebKit probe.
