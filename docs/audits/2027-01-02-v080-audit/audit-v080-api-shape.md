# Audit v0.8.0: public API and Bayan language shape

Base: `3ee06e83`. Paths are relative to the repo; `ui.byn` = `src/kit/ui/control/ui.byn`, `view/` = `src/kit/ui/view/`.

## Scope and confidence

- Read in full: `src/lawh/lawh.byn` (one doc line, exports nothing), `package.byn`, `view/{view,controls,handles,jobs,keyed,cell,cell.test}.byn`.
- `ui.byn` (10843 lines): every public signature listed, bodies read in part. Not covered: the grid and text view bodies, 1946-2110, parts of 505-1030, and most private code after 6330. No finding there means not read, not clean.
- Everything is from reading code. Nothing was compiled, run or reproduced; "should trap" is an inference. Proposed tests are unwritten and unrun.
- `bayan unused` on `view/` named nothing in that module. Semble was not used.
- Dalil and Midad showed no `kit.ui.view` use: both call `Ui` directly, so `ui.byn` bugs reach them first.

| Severity | Count | IDs |
|---|---|---|
| P0 | 0 | |
| P1 | 2 | API-01, API-02 |
| P2 | 4 | API-03 to API-06 |
| P3 | 13 | API-07 to API-19 |

## P1

### API-01: `setFocusable` and `attach` write by slot without checking the node
- **Severity:** P1
- **File:** `ui.byn:1902-1908`, `ui.byn:3302-3311`
- **Category:** Bug
- **Description:** Both index per-slot lists with `node.slot` and never call `table.contains(node)`. An empty handle (`noNode()`, slot -1, `view/handles.byn:7`) skips the growth loop and indexes `[-1]`, which should trap. A stale id whose slot was reused changes the new control: `setFocusable` flips its Tab stop, `attach` replaces its behaviour. This breaks the promise in `view/handles.byn:1-3` that a gone handle "never reaches another control". The neighbouring setters that were read do check. Exposure: about 25 `setFocusable` calls in Dalil, 14 in Midad; no consumer call was shown to pass a stale id.
- **Proposed Fix:** `return unless table.contains(node)` as the first line of both.
- **Proposed Regression/Mutation Test:** (a) Call each with slot -1: no trap. (b) Remove a button, add another that reuses its slot (assert the slots match), call `setFocusable(old, to: false)`: the new button is still reached by Tab. Same for `attach(.none, to: old)`: it still presses. Mutation: delete either guard, its test must fail.
- **Lesson:** Every public `Ui` call that indexes a per-slot list checks the generation first; the slot alone names whatever lives there now.

### API-02: a `.replace` start drops a running critical job
- **Severity:** P1 (data-loss footgun; the intended rule needs settling)
- **File:** `view/jobs.byn:251-254`, via `cancel` 159-168 and `abandon` 308-311
- **Category:** Bug
- **Description:** `begin` cancels every entry with the same key and never reads `critical`. Jobs started without a key share `""`, so in a `.replace` `Jobs` any ordinary start cancels a running critical save and drops its result, with no action and no sign to the app. The sources disagree: 019 R17a has a critical job outlive its control; `docs/specs/013-responsive-ui/013-spec.md:107` says it "is not cancelled"; line 138 lists a `replace` start as a cancel and exempts critical jobs only from a close. `docs/guide/08-background-work.md` ("Work that must finish") does not warn of it. Tests use `critical: true` only with `.concurrent` (`tests/view-jobs.test.byn:135,166`).
- **Proposed Fix:** Decide the rule. Recommended: a start that meets a critical entry with its key waits behind it, as `.queue` does, and replaces only ordinary entries. If cancelling is intended, say so on `critical`, in the spec and in the guide. An explicit `cancel(key)` can stay as it is.
- **Proposed Regression/Mutation Test:** In a `.replace` `Jobs`, start a critical job, then an ordinary one, both without a key: the critical action arrives, then the other. A second case with two ordinary jobs still yields only the newer. Mutation: drop the critical check, the first case must fail.
- **Lesson:** Test a job option under every policy, not only the one it was written for.

## P2

### API-03: `removeTab` skips the removal bookkeeping
- **Severity:** P2
- **File:** `ui.byn:4361-4370`; counter at `ui.byn:4842`; `view/view.byn:725-727`
- **Category:** Bug
- **Description:** It calls `table.remove(tab)` but not `forget(tab)`, the only place that raises `removals`. `View.sweep` returns early when that count is unchanged, so the tab's `tabSelect` and `tabClose` bindings and their payloads stay until something else is removed. The other cleanup in `forget` is skipped too. `Controls.remove(tab)` takes this path through `Ui.remove` (4872-4875); a direct `removeTab` also skips `prune()`. In Midad (`removeTab` twice) only the `Ui` bookkeeping part applies, as it has no `View`.
- **Proposed Fix:** Call `forget(tab)` after `leaveFocus(tab)`, and prune as `Ui.remove` does.
- **Proposed Regression/Mutation Test:** Note `v.actions`, add and remove 200 tabs, pass one event through `v.action(from:)`: `v.actions` is back at the start value. Mutation: drop the `forget` call, the test must fail. `tests/control-tab-bar.test.byn` has removal tests, none of which look at bindings.
- **Lesson:** A special-case remove must go through the same `forget` as the general one.

### API-04: `Controls.addAction` offers an action nobody hears
- **Severity:** P2
- **File:** `view/controls.byn:367`; compare `view/view.byn:662`
- **Category:** API-Shape
- **Description:** The names match, but only the `View` form takes `to action` and binds it. The `Controls` form registers the accessibility action alone: in a `View` app VoiceOver lists it, and choosing it gives null from `View.action`.
- **Proposed Fix:** Remove the `Controls` form (`c.ui.addAction` remains for apps that read raw events), or state in its doc that no action comes of it.
- **Proposed Regression/Mutation Test:** For an action added by `View.addAction`, send its event and expect the bound action. Mutation: skip the bind, the test must fail. If the `Controls` form stays, pin its null result.
- **Lesson:** Two layers should not share a name when only one completes the work.

### API-05: twelve builders take no `class`
- **Severity:** P2
- **File:** `view/view.byn:161` (`split`), 212 (`beginSheet`), 272 (`beginPopover`), 412 (`slider`), 424 (`number`), 505 (`level`), 623 (`icon`), 627 (`image`), 631 (`canvas`), 635 (`progress`), 642 (`spinner`), 649 (`statusBar`)
- **Category:** Inconsistency
- **Description:** Sibling builders (`beginDialog`, `date`, `calendar` and others) take `string class = ""`; these need a second call to be styled.
- **Proposed Fix:** Add `string class = ""` last, applied with `dress`. Existing calls stay valid.
- **Proposed Regression/Mutation Test:** One test builds each with a class and checks `hasClass` on the returned node (for `statusBar`, on the bar, as the handle is its label). Mutation: drop one `dress` call, the test must fail.
- **Lesson:** A parameter most builders have belongs on all of them; check the set when adding one.

### API-06: common calls are missing from `Controls`
- **Severity:** P2
- **File:** `view/controls.byn` (absent); `ui.byn:1400` `cellsChanged`, 1418 `gridReset`, 1902 `setFocusable`, 3187 `setSplitPosition`, 3202 `setSplitLimits`, 3401 `setTruncate`, 3609 `setFieldDirection`; also `setBusy` and split collapse
- **Category:** API-Shape
- **Description:** A `View` app must call `controls.ui.*` with a raw `NodeId` for these, losing typed handles: a split call accepts a button's node and silently does nothing. `setFieldDirection` is new in 015 and tested only through `Ui`.
- **Proposed Fix:** Add one-line typed forwards, first for split limits, position and collapse, field direction and grid changes. Add the rest when an app needs them.
- **Proposed Regression/Mutation Test:** One test per forward: call it, read the effect through `Ui`, then call it with an empty handle and expect no change. Mutation: an empty body must fail.
- **Lesson:** A new `Ui` feature is finished when `Controls` reaches it.

## P3

### API-07: `setSplitLimits` places the divider with the raw limits
- **Severity:** P3
- **File:** `ui.byn:3212`
- **Category:** Bug
- **Description:** Inverted limits are corrected into `held` and stored, but the position is computed with `limits`. With `firstMost < firstLeast` on a laid-out split, `splitPosition` reads the too-small most until a later re-clamp. The existing test (`tests/control-split.test.byn`, "a most under its least is the least") sends keys before reading, so it does not see this.
- **Proposed Fix:** `with: held`.
- **Proposed Regression/Mutation Test:** On a laid-out split set `firstLeast: 60, firstMost: 50` and assert `splitPosition == 60` with no frame or key between. Mutation: restore `limits`, the test must fail.
- **Lesson:** After normalising an argument, use only the normalised value.

### API-08: relinking a label leaves the old control named by it
- **Severity:** P3
- **File:** `ui.byn:3379-3395`
- **Category:** Bug
- **Description:** When `label` already names control A and is set on B, the link moves to B but A keeps `labelledBy = label`. A click goes to B, while assistive apps read the label on both.
- **Proposed Fix:** Before moving the link, clear `labelledBy` on the old control if it still equals `label`.
- **Proposed Regression/Mutation Test:** Label A, then B, with one label: A's `labelledBy` is clear, B's is set, a click focuses B. Mutation: drop the clearing, the test must fail.
- **Lesson:** Moving one side of a two-way link must undo the other side.

### API-09: `setBusy(off)` removes the app's own spinner
- **Severity:** P3
- **File:** `ui.byn:3089-3092`
- **Category:** Bug
- **Description:** It removes every direct child of class `spinner`, including one the app added. It also uses `table.remove` without `forget` or `styler.childrenChanged`, unlike other removals, so styles that depend on siblings may go stale.
- **Proposed Fix:** Mark the spinner `setBusy` makes, remove only that one, and use the normal remove path.
- **Proposed Regression/Mutation Test:** In a box holding an app spinner, `setBusy` on then off: the app spinner remains, the kit's is gone, `removals` rose. Mutation: match by class again, the test must fail.
- **Lesson:** Remove what you made by identity, not by a class others can use.

### API-10: a ninth waiting dismissal loses the first
- **Severity:** P3
- **File:** `ui.byn:5324`; `view/view.byn:78`
- **Category:** Bug
- **Description:** `dismissed` keeps 8 ids and drops the oldest. If nine overlays are dismissed before their events are handled, `wasDismissed` is false for the first and its action is dropped. Entries for overlays with no bound action are never forgotten, so they use up places. Unlikely with a loop that drains events.
- **Proposed Fix:** Drop first the entries whose event was already handled, bound or not; grow instead of evicting one still waiting.
- **Proposed Regression/Mutation Test:** Dismiss nine bound overlays, then handle all events: nine actions. Mutation: restore the cap, the test must fail.
- **Lesson:** A fixed cap on undelivered events is silent loss.

### API-11: range labels differ by layer
- **Severity:** P3
- **File:** `view/view.byn:412,424,475,496` (`from/to`); `ui.byn:2053,2080,2173,2184` (`from/until`); `ui.byn:2249,2311` (`from/to`)
- **Category:** Inconsistency
- **Description:** The same inclusive range is `to` in `View` and in the `Ui` setters, but `until` in the `Ui` builders, where `to` is the parent. In this code `until` elsewhere marks an exclusive end (`jobs.remove(from: i, until: i + 1)`).
- **Proposed Fix:** Either use `through` in all of them at the next breaking release, or document the builders' end as inclusive.
- **Proposed Regression/Mutation Test:** For each builder, set the value to the upper bound and read it back unchanged. Mutation: make the bound exclusive, the test must fail.
- **Lesson:** One particle, one meaning: `until` excludes its end.

### API-12: `setSplitSidebar(as bool)`
- **Severity:** P3
- **File:** `view/controls.byn:347`, `ui.byn:3225`
- **Category:** Inconsistency
- **Description:** Other bool setters read `to bool on`. `setSplitSidebar(s, as: true)` does not say what is true.
- **Proposed Fix:** `to bool inset`, in both layers.
- **Proposed Regression/Mutation Test:** The compiler checks the label; keep the existing sidebar test, and assert that the class `sidebar-inset` goes on and off. Mutation: ignore the argument, the test must fail.
- **Lesson:** `as` names a kind; `to` gives a new value.

### API-13: one operation, two names
- **Severity:** P3
- **File:** `view/controls.byn:74,115,122,143,148,158`; `ui.byn:2706,3331,3692,3934,4145`
- **Category:** Inconsistency
- **Description:** `Controls` / `Ui` pairs: `setHint` / `setPlaceholder`, `setTip` / `setTooltip`, `fill` / `setText`, `setText` / `setTitle`, `setOn` / `setTicked`, `renew` / `renewRows`. The worst is `setText`: it sets a title in one layer and a field's content in the other.
- **Proposed Fix:** Name the `Ui` counterpart in each `Controls` doc line now. Consider renaming `Controls.setText` at the next breaking release.
- **Proposed Regression/Mutation Test:** On a field: `Controls.fill` changes the content and not the accessible name. On a button: `Controls.setText` changes the title. Mutation: swap the forwards, the test must fail.
- **Lesson:** Never reuse a lower layer's name for a different operation.

### API-14: two reads need `ref this` and `uses alloc`
- **Severity:** P3
- **File:** `view/controls.byn:230` (`isPicked`), 322 (`index(Tab)`)
- **Category:** API-Shape
- **Description:** Neighbouring reads (`picked`, `isShown`) are plain, so these two cannot be called where the app holds `Controls` read-only.
- **Proposed Fix:** Make the underlying `Ui` lookups plain reads, then drop `ref` and the effect. Whether the compiler allows it was not checked.
- **Proposed Regression/Mutation Test:** A helper without `ref` access calls both: it compiles only when fixed. Assert both values for a present and a gone handle. Mutation: return a constant, the test must fail.
- **Lesson:** A getter that asks for `ref` spreads `ref` to every caller.

### API-15: `Settings` exposes its parts and does not switch itself
- **Severity:** P3
- **File:** `view/handles.byn:228-237`; `view/view.byn:288-330`; `view/controls.byn:352`
- **Category:** API-Shape
- **Description:** `tabs`, `panes`, `active`, `bar` and `body` are public and writable, so an app can put `active` out of step with the screen. A tab press does not show its pane: the app must call `setSettingsPane`. `beginSettings` pushes nothing on `open`, so `endSettings` cannot notice a pane left open.
- **Proposed Fix:** Make the lists private with read-only access, state in the `beginSettings` doc that the app switches panes, and check for an open pane in `endSettings`.
- **Proposed Regression/Mutation Test:** `tests/s4-polish.test.byn:206` covers index 1 only. Add index -1, index `panes.length` and a removed pane: no trap, and the visible pane matches `active`. Mutation: drop the bounds check, the test must fail.
- **Lesson:** A helper whose state can be written from outside needs a test for every way it can disagree with the screen.

### API-16: dialog and sheet build their button rows separately
- **Severity:** P3
- **File:** `view/view.byn:192-207`, `view/view.byn:229-245`
- **Category:** Inconsistency
- **Description:** `endDialog(by:)` and `endSheet` hold nearly the same code; only `endDialog` gives the row the class `actions` (line 195), so a sheet rule on that class misses sheets.
- **Proposed Fix:** One private function for the row, used by both, with the class.
- **Proposed Regression/Mutation Test:** Same buttons in a dialog and a sheet, for `.mac` and another convention: same order, and both rows have `actions`. Mutation: drop the class in the shared code, the test must fail.
- **Lesson:** Platform button order belongs in one place.

### API-17: `Cell.now` can be written past `set`
- **Severity:** P3
- **File:** `view/cell.byn:28`
- **Category:** API-Shape
- **Description:** `now` is a public mutable field; writing it changes the value and updates no control. Also, showing the same control twice by the same `put` adds two places, so each `set` runs it twice.
- **Proposed Fix:** Keep the field private and read it through a public getter. Document that `show` is called once per control.
- **Proposed Regression/Mutation Test:** `set` updates the value and every shown control. Mutation: skip the places loop, the test must fail. The write itself is then refused by the compiler.
- **Lesson:** If a setter has a side effect, the field behind it is not public.

### API-18: `Ui` internals are public and mutable
- **Severity:** P3
- **File:** `ui.byn:165-467` (`table`, `pipeline`, `removals`, `bound`, `recorded`, `frameDamage` and others)
- **Category:** API-Shape
- **Description:** Any app can write them. Resetting `removals` stops `View.sweep`; `table.remove` skips `forget`, which is the mistake in API-03. They also make internal changes breaking ones.
- **Proposed Fix:** Start with `removals` and the frame counters: private field, public getter. Leave `table` and `pipeline` until a list of consumer uses exists.
- **Proposed Regression/Mutation Test:** An invariant check in the view fuzz test: after a sweep, every binding but a pending dismiss names a live node. Mutation: remove the `removals` increment in `forget`, the fuzz must fail.
- **Lesson:** A counter another module relies on is an invariant; only its owner writes it.

### API-19: `hit` is both verb and noun in the package grammar
- **Severity:** P3
- **File:** `package.byn:9`, `package.byn:10`
- **Category:** Inconsistency
- **Description:** The one word in two lists (31 verbs, 132 nouns, 36 adjectives; no repeats within a list). The name check cannot tell an action from a thing for it.
- **Proposed Fix:** Keep the class the code uses and rename the other uses, or note that both are meant.
- **Proposed Regression/Mutation Test:** A script check that no word is in two grammar lists, with an allow list. Mutation: add a duplicate, the check must fail.
- **Lesson:** Each grammar word loosens the name check for the whole package; add it to one class.

## Checked, no finding

`setShown`/`setHidden`, `setCustom`, `setClass`, `setFlag`, `Ui.addAction`, `setSize`, `setPaint`, and the list and value setters that were read ignore gone nodes. `Keyed` ordering and removal, `Jobs.startWaiting` and the NaN handling of the text scale read correct.

## Noticed outside the findings

- `ui.byn:1937-1938`: a stray repeated doc line.
- `package.byn`, the README and `version.byn` still say 0.7.0.
