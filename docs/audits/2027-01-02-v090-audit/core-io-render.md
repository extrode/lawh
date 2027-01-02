# Lawh v0.9.0 audit: core, IO, layout, render, text, edit

Scope: `src/kit/io` and `src/kit/ui/{node,view,run,present,anim,access,layout,render,raster,shape,text,edit}`.
Paths below are relative to `src/kit/ui/` unless they start with `src/`, `tests/`, `docs/` or `io/` (`io/` is `src/kit/io/`).

## Method and limits

- Every finding comes from reading code. Nothing was built, run or reproduced. The Bayān `check` and `unused` scans were denied, so neither was run.
- v0.8.0 items were re-checked against `git diff 3ee06e83 HEAD`. Inside the scope only `render/recorder.byn` (RRA-01) and `shape/shape.byn` (LTB-01) changed.
- Not read in full: `view/view.byn`, `layout/flex.byn`, `text/bidi.byn`, `edit/{bindings,commands,convention}.byn`, `node/ax.byn`, `node/node.byn:1-379`, `render/{batch,paint}.byn`, `raster/{blend,buffer}.byn`, and the other `text/` files except `linefill`, `hyphenation` and part of `decomposition`. No finding there does not mean they are clean.

## Counts

| Severity | New | Still open from v0.8.0 |
|---|---|---|
| P0 | 0 | 0 |
| P1 | 1 | 0 |
| P2 | 3 | 20 |
| P3 | 11 | 39 (not re-verified one by one) |

## P0

None found.

## P1, new

### CIR-01: On Windows, a failed `ReplaceFileW` can lose the old file and the new one
- **Where:** `io/save-windows.byn:264-280`
- **Root cause:** `winReplace` is called with a null backup name. Errors 1, 50 and 87 fall back to a move. Any other error goes to `winDiscard(made.path, by: -1)`, which deletes the temp. `ReplaceFileW` can fail partway: with errors 1176 and 1177 and no backup name, the target may already be gone and the temp is then the only copy.
- **Confidence:** the control flow is certain. The meaning of 1176 and 1177 is from memory of the Win32 documentation; confirm it before fixing.
- **Fix:** when the replace fails and the target no longer exists (`winAttributes(to) == winNoAttributes`), try `winMove`. If that fails too, keep the temp and return its path in the error.
- **Guard:** put the choice in a pure function of error code and "target exists", giving move, discard or keep. Test 1176 and 1177 with the target gone: never discard. No title in `tests/io-save.test.byn` covers a failed replace.

## P2, new

### CIR-02: A `.replace` `Task` cancels critical jobs (the layer under API-02)
- **Where:** `run/task.byn:167-171`, `284-287`
- **Root cause:** `start` cancels every running job without reading `critical`, and `take` drops any result of an older generation. `TaskScope` close does spare critical jobs (`run/scope.byn:84`), so the two paths disagree. Fixing only `view/jobs.byn` would leave direct `Task` users exposed.
- **Fix:** settle it with the API-02 decision. The simplest rule: when `critical` is set, `.replace` queues the new input behind the running job.
- **Guard:** bind a `.replace` task with `critical: true`, start twice, and assert the first job is not cancelled and its result is delivered.

### CIR-03: Cut deletes the text even when the clipboard refused it
- **Where:** `edit/field.byn:521-525`; `src/kit/platform/platform.byn:697`; `src/kit/platform/windows/clipboard.byn:444`, `709-720`
- **Root cause:** `setClipboard` returns nothing. On Windows `winPutUnicodeText` returns false when another program holds the clipboard, and `setClipboard` discards that. The contract of `endClipboardText` already says "a cut must then keep its text" (`src/kit/platform/platform.byn:2167`). The field then removes the selection. Undo recovers the text, but the next paste gives the old clipboard.
- **Fix:** use the call that reports failure, as the text view does (`control/textview-transfer.byn:161`): `beginClipboardText`, `addClipboardText`, then remove only if `endClipboardText()` is true.
- **Guard:** with the test hook that makes `endClipboardText` fail (`src/kit/platform/platform.byn:858`), cut a selection and assert the content is unchanged.

### CIR-04: `CloseGuard` never answers a quit that comes after a close
- **Where:** `run/scope.byn:147-148`, `183-184`
- **Root cause:** a finished close sets `done = true`, and `request` returns at once when `done`. A later `.quitRequest` gets no `replyQuit`, so an app that outlives its window leaves the quit request unanswered. Nothing in `src` or `demos` uses `CloseGuard`, so only apps are affected.
- **Fix:** set `done` only after a quit. After a close, let a quit close the app scope and reply; keep ignoring repeated closes.
- **Guard:** in `tests/run-scope.test.byn`, finish a close, send `.quitRequest`, and assert exactly one `replyQuit`. Repeat with a critical job in the app scope.

## P2, still open from v0.8.0

Full root cause, fix and guard are in the v0.8.0 reports. All 20 deferred P2 items in this area still apply.

| Item | Where now | Note |
|---|---|---|
| API-02 `.replace` drops a running critical job | `view/jobs.byn:251-254` | Waits for the owner; decide with CIR-02 |
| API-03 `removeTab` skips `forget` | `control/ui.byn:4363-4372`, `4874-4878` | Also reached through `remove` |
| API-04 `Controls.addAction` offers an action nobody hears | `view/controls.byn:367` | `View.addAction` (`view/view.byn:662-667`) binds it |
| API-05 twelve builders take no `class` | `view/view.byn:161,212,272,412,424,505,623,627,631,635,642,649` | |
| API-06 common calls missing from `Controls` | `view/controls.byn` | |
| LTB-02 transpose splits CRLF and crosses lines | `edit/field.byn:936-947` | Also `work/todo.md:334` |
| LTB-03 isolating several lines orphans marks | `edit/field.byn:550-587` | |
| LTB-04 flex base not floored at padding plus border | `layout/flex.byn:109-110,135,428-430` | |
| LTB-05 quadratic paste of many lines | `edit/layout.byn:131-134,215-217,249-254` | |
| LTB-06 public edits while composing leave stale marks | `edit/field.byn:216,446,541,550,613` | `handle` drops marks for keys (`302-304`); the public calls do not |
| LTB-07 marked text reported with the committed selection | `control/field.byn:444-448` | |
| LTB-08 delete-by-decomposing splits CRLF | `text/decomposition.byn:28-38` | |
| LTB-09 spec 015 R10 suite incomplete | `tests/bidi-ui-live.test.byn` | File still absent |
| RRA-02 declared damage drops other changes | `render/recorder.byn:73-102,149-194,202-335,442-456` | |
| RRA-03 restyling a clip node re-records its subtree | `render/recorder.byn:162-163` | |
| RRA-04 per-side borders blend corners twice | `render/recorder.byn:844-859` | |
| RRA-05 presenter's square ring can leave its box | `present/present.byn:317-323` | |
| RRA-06 rounded clip is square for children | `render/recorder.byn:470,767-776` | |
| RRA-07 corner radii capped one by one | `raster/raster.byn:152,598-601`; `present/present.byn:436-443,460` | |
| RRA-08 law scenes draw no effects | `testkit/scenes.byn` | No shadow or backdrop in the file |

Fix first: LTB-06 (wrong edits), RRA-02 (stale pixels), API-03 (stale bookkeeping), LTB-02 with LTB-08 (one CRLF rule).

## P3, new

| ID | Where | Root cause | Fix and guard |
|---|---|---|---|
| CIR-05 | `io/save-posix.byn:58,248-251` | A new file gets 0o644 through `fchmod`, so a stricter umask is ignored. Documented and pinned by test S7c, but a user with umask 077 gets a world-readable file. | Apply the umask to new files. Test: umask 077 gives 0600. |
| CIR-06 | `io/save-posix.byn:234-310` | The rename detaches a target with several hard links: the other names keep the old text. `work/todo.md:60` covers owner, xattrs and ACLs, not this. | Document it, or write in place when the link count is above 1. Test: save over one of two links. |
| CIR-07 | `io/save-posix.byn:74-83,206-222,302` | `fsync` and `F_FULLFSYNC` are not retried on EINTR, though `write` is. The directory is opened without close-on-exec. `lastError` allocates before it reads `errno`, which the allocation may change. | Retry, pass `closeOnExec()`, allocate the buffer first. Guard: a pure "retry this errno" function with a test. |
| CIR-08 | `control/ui.byn:9066-9073` | `detachedDirty` is cleared even when `beginPopoverDraw` returns false (the macOS host does when it gets no context, `src/kit/platform/macos/appkit.byn:3455-3460`). The popover stays stale until something in it changes. Outside the scope, on the render path. | Clear it only after `presentPopover`. Test: fail one popover draw and expect a draw on the next frame. |
| CIR-09 | `edit/field.byn:119,997` | Undo history has no limit, and each step keeps its removed and inserted text. | Cap by bytes, dropping the oldest. Test: history stays under the cap and the newest undo works. |
| CIR-10 | `view/jobs.byn:193-218` | A job whose work gives null sends no action. It is announced only if it has a name and ran long enough, so a quick failure, even a critical one, is silent. | Count it and print to stderr when critical, as `lost` does. Test: a critical job giving null is counted. |
| CIR-11 | `run/budget.byn:51-53,293`; `run/loop.byn:63,132` | `reports` and `hangs` are never trimmed after they are sent, and `development` defaults to true with nothing in `src` or `demos` turning it off. | Drop sent reports, and say in the docs who sets `development`. Test: both lists stay bounded over many slow turns. |
| CIR-12 | `edit/layout.byn:280`; `shape/shape.byn:191-202` | A field starts a line only at `\n`; a label also breaks at CR, NEL, VT, FF, U+2028 and U+2029. Content set by the app can have different lines in each. | Share one line-end rule, or normalise in `setText`. Test: same line count for each separator. |
| CIR-13 | `shape/shape.byn:566-575` | `closeBand` truncates negative coordinates toward zero, while `fixed` (`597-600`) does not. A band scrolled past the left or top edge can be a pixel off. | Use the same rounding. Test: a band at x -1.2 starts at -1, not 0. |
| CIR-14 | `edit/field.byn:399-406,952-957`, compare `901-923` | `type` and `commitMarked` refuse a whole text for one refused character; `paste` filters that character out. An input method's commit can vanish with no sign. | Filter in all three. Test: commit text holding U+2028 and keep the rest. |
| CIR-15 | `run/loop.byn:106,150,178` | `phase` and `kind` are written outside the odd/even `turns` pair, so the watchdog can name the wrong phase in a hang report. Diagnostic only. | Write them inside the pair. Guard: a test that reads during a phase change. |

## P3, still open from v0.8.0

API-07 to API-19, LTB-10 to LTB-21 and RRA-09 to RRA-22. Their code in this scope is unchanged, except that LTB-13, LTB-15 and LTB-17 cite `shape/shape.byn`, whose lines have moved. Items citing `control/` were not re-checked. LTB-20 waits for the owner.

These were met again and are still true: LTB-10 (`edit/field.byn:1055-1061`), LTB-12 (`layout/layout.byn:901-907`), LTB-14 (`text/linefill.byn:256,267`), RRA-09 (`render/recorder.byn:621,626`), RRA-11 (`render/strips.byn:51-70`), RRA-14 to RRA-16 (`anim/clock.byn:98-144,229-241`).

## Checked and dismissed

- **LTB-01 fix locks a label with a neutral first line to left to right.** True, but not a regression: `firstStrongLevel` already stopped at the first paragraph separator (`text/bidi.byn:828`), so v0.8.0 gave the same base. The kept base is pinned at `tests/audit-api-render-text.test.byn:200`. A label starting with a blank line and then Arabic therefore reads left to right; that is a design choice to confirm, not a defect.
- **`Controls` setters that forward a gone handle.** The `Ui` methods sampled (`setLead`, `selectAll`, `setSpans`, `setCustom`, `setSize`, `setPaint`, `setLive`, `setDefault`, `setShown`) look up by full id or check the table. None writes by bare slot.
- **Removing a node inside a detached popover leaves it drawn.** `Table.remove` marks the parent for paint (`node/node.byn:479`), which sets `detachedDirty` (`render/recorder.byn:465`).
- **RRA-11 in the text view.** The only `setCompared` caller (`control/ui.byn:7254-7256`) passes text view parts. Turned runs come from labels and canvases, so RRA-11 is latent.

Already in `work/todo.md`, not counted: `:60`, `:61`, `:298`, `:307`, `:471`.

## Open question

Clicking, or losing focus, while composing discards the marked text (`edit/field.byn:307,321`). The spec was not checked. If the platforms should commit it instead, this is a P2.
