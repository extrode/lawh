# 023 plan — Accessible everywhere
Spec `023-spec.md`, audit `023-audit.md`, tasks `023-tasks.md`. Written 2026-12-24 against 972ede63 and the nine fixes on this
branch.

## Order
1. **The rules** (R32, R33, R35). First, so all that follows is held by them, and what they find is counted before it is
   fixed.
2. **The way back** (R1 to R4), on 020 T5's `ax` events and `LawhAxControlElement`.
3. **What things are and what they tell** (R5 to R16): kit's tree, then publisher, then sink, each testable without a window
   but for the sink's last step.
4. **Announcing and focus** (R17 to R22).
5. **Seeing and reaching** (R23 to R31), after the owner's answers.
6. **Listening**, fixing, listening again.

## Where each part lives

| Part | File | Change |
|---|---|---|
| Rules | `src/kit/platform/ax-rules.byn` (new) | `AxRules`, `AxRule`, `AxNeed`, `AxFault`; no import from `kit.ui` |
| Rules on the fake host | `Platform.publish` (`platform.byn:986`) | with no native host and `noting`: judge, note `ax-fault …` |
| Rules in tests | `testkit/ui.byn` `UiTest.frames`, `testkit/fuzz.byn` `uiFuzzRules`, `testkit/session.byn` | fail on `ax-fault`; `uiFuzzRules` calls the table; `UiStart.excuses` |
| Tree | `kit.ui.node`: `ax.byn`, `node.byn` | roles `heading`, `column`, `busy`, `sortButton`, `region`; `AxCaps.busy`, `error`, `level`, `sort`, `language`; `macRole` goes |
| Kit | `Ui.axTree`, `grid-access.byn`, one new `access-act.byn` | who answers which act; `uiGridAx` moves in |
| Publisher | `kit.platform/ax.byn` | notes by kind of change; `gone` |
| Sink | `macos/ax.byn` | one element class for all that acts: 020's `LawhAxControlElement` with the grid's methods in it, so there are two classes left, that and the text mirror's |
| App API | `view/view.byn`, `view/controls.byn` | `heading`, `beginRegion`, `setLabel`, `setError`, `announce`, `setLive`, `setTextScale`, `addAction` |
| Look | `tokens.css`, `controls.css`, `look-gen.byn` | R25; goldens in a commit of their own |

## Decisions and what they rest on
- **One tree, judged where it is published.** The rules see what an assistive app sees, not what the kit meant. Only X5 looks
  at the table, as the dropped image is the finding.
- **Rules as data, judged by one `switch`.** A list of closures would read better and doesn't compile: a struct with a function
  field isn't sendable (BYN6017), a capturing lambda can't be stored (BYN3223).
- **Say it once.** `AxNote` is chosen in the publisher from the difference of two trees, so no control posts for itself
  and a new control is right without code. Announcements (R17 to R19) are the exception, being events and not state.
- **Focus moves after layout** (R21, R22). A flag kept until the next frame: the target may be made, shown or enabled in the
  same `refresh`. A7 uses the last layout, as Tab goes only to what is already laid out.
- **Shortcuts of menu items** go to AXMenuItemCmdChar and its kin, which `NSAccessibilityProtocol` doesn't have: the sink
  answers them through the older `accessibilityAttributeValue:`. T3 starts with a probe of whether an
  `NSAccessibilityElement` subclass is asked. If not, the shortcut goes into the help.

## Tests
Each task's tests carry the requirement number. Headless: tree, notes and calls of a recording sink; acts as `ax …` lines in a
script; `UiFuzz` with acts among its steps (law LE). On a screen, once each: the driver's walk of the gallery, the
Accessibility Inspector audit, the session.

## Risks

| Risk | What then |
|---|---|
| Rules fail hundreds of existing tests on the first day | T1 lands with excuses made from the run, by control; each later task removes its own |
| `ax-fault` lines or new roles change demo transcripts and tree goldens | faults are noted only when there are any; tree goldens regenerated in one commit |
| Apps find elements by the old roles (`AXButton` for a menu item, `AXList`) | said in the changelog; `el` finds an item by either role for one release |
| Announcements talk over the user's typing | `.next` and `.quiet` only, but for errors; the session judges |
| R16 turns the full tree on for every client, password managers and window tools too | the cost of a text mirror and of cell tips, already budgeted for VoiceOver (018 R19, 017 R37); measured in T4 |
| Row and element churn slows scrolling with VoiceOver on | the publisher's diff keeps elements by key (L039); T4 measures a fling with the tree on |
