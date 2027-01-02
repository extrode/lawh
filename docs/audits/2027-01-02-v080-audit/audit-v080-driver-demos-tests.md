# Audit v0.8.0: driver, testkit, demos, scripts

Base: HEAD `3ee06e83`. Method: static reading plus grep; no `bayan build`, no `bayan test`, no script was run as a gate. Every "Bug" is reasoned from source and not reproduced, unless it says otherwise. Proposed tests are unwritten.

Limits: not read in full: `driver/viewer/`, testkit `text-fuzz.byn` and `gallery.byn`, most `tests/` bodies (names only), `scripts/release/*`, `scripts/cleanup/*`, `uia-tree.ps1`, `budget-macos.sh` past its header. Paths without a directory: driver = `src/kit/driver/`, testkit = `src/kit/ui/testkit/`.
Related, not repeated here: LTB-09 (spec 015 R10 suite), SCL-010 and SCL-016 (L012, compact goldens).

Counts: P0 0, P1 1, P2 17, P3 13.

## P1

### DDT-01: The Windows window checks are not a release gate, and the gate list does not say so
- Severity: P1 (already tracked: `work/todo.md:467`; `docs/audits/2027-01-01-codebase-audit.md` item 16)
- File: `scripts/release-check.sh:95-97,109-113`; `scripts/windows-ui-check.sh:307`; `work/todo.md:15`
- Category: Test-Gap
- Description: `release-check.sh` starts `remote linux` and `remote windows`, which is the headless suite over ssh. `windows-ui-check.sh` is never started and never reported as skipped, so a green release says nothing about a real Windows window. `uia-tree.ps1` is called by no script; its recorded run returned `0 windows match, want 1`. The Windows list has 10 comparison cases against 33 on macOS: no close/veto, double or triple click, copy/paste, IME, menu keys, grid edit or palette.
- Proposed Fix: add `windows-ui-check.sh` as a gate, printing an explicit `SKIPPED` line when the machine is not reachable. Fix the UIA window match, then call `uia-tree.ps1` from that script. Port the close, edit, menu and grid cases first.
- Proposed Regression/Mutation Test: break the Windows mouse-down translation on a branch; the release check must go red. Then make the host unreachable; the summary must name the skipped gate.
- Lesson: a platform without a gate must appear in the summary as skipped; silence reads as a pass.

## P2: driver

### DDT-02: `wait` can answer with an idle written before it asked
- Severity: P2
- File: `client.byn:309-325` (compare `:122-129`)
- Category: Bug
- Description: `wait` writes `idle?` and returns the first `idle` in the pipe. An idle already queued satisfies it, and the real answer stays in the pipe for the next reader. `resize` drains old idles for exactly this reason; `wait` does not.
- Proposed Fix: drain waiting lines before `idle?`, with the same code as `resize`.
- Proposed Regression/Mutation Test: let `FakeHost` report queued lines (DDT-10), queue `idle 1 1`, answer `idle?` with `idle 2 2`, and require `settled` 2. Mutation: remove the drain.
- Lesson: on a shared pipe, a request must first discard what was written before it.

### DDT-03: `expect` asks for an idle once and never again
- Severity: P2
- File: `driver/expect.byn:178-236` (`idle?` at `:182`); `actions.byn:155-158`
- Category: Bug
- Description: `actions.byn` says an AX frame can settle after the idle line, so it asks again. `expect` asks once, then reads only when the app writes. If AX settles late in an app that is now quiet, `expect` times out on a condition that holds.
- Proposed Fix: use the re-ask rule of `actions.byn` until the deadline.
- Proposed Regression/Mutation Test: a fake host whose tree changes on the second walk with no further unsolicited idle; `expect` must pass. Mutation: remove the re-ask.
- Lesson: an auto-wait rule belongs in one place; two loops drift apart.

### DDT-04: A living app's refusal is reported as `appExited`
- Severity: P2
- File: `client.byn:276`; `actions.byn:502`
- Category: Bug
- Description: an `err` line from the app for `axPress`, `setValue` or `selectText` becomes `ActionError.host`, which always maps to the wire code `appExited`. A client then restarts an app that is running.
- Proposed Fix: give an app refusal its own `ActionError` case and map it to an existing non-exit code.
- Proposed Regression/Mutation Test: a fake host answers `err no such slot`; the code must not be `appExited`. A second case, where the host really exits, must be.
- Lesson: "the app said no" and "the app is gone" need different recovery, so they need different codes.

### DDT-05: The error code is chosen by searching the message text
- Severity: P2
- File: `client.byn:275`
- Category: API-Shape
- Description: `m.contains("not actionable")` picks between `notActionable` and `timeout`. The message includes locator text, so an element named "not actionable" changes the code, and so does rewording the message.
- Proposed Fix: a separate `.notActionable(string)` case in `ActionError`.
- Proposed Regression/Mutation Test: time out on a locator whose name is `not actionable`; the code must be `timeout`.
- Lesson: never branch on prose meant for people.

### DDT-06: Scroll `phase` and `momentum` are accepted and ignored
- Severity: P2
- File: `protocol.byn:601-602`; `client.byn:266-271`; `actions.byn:363`; plan `docs/specs/007-ui-driver/007-plan.md:251`
- Category: Bug
- Description: the fields are parsed but not copied into `Action`, and the `ScrollPost` carries neither. A client asking for a momentum scroll gets a plain one and `ok`. `tests/driver-protocol.test.byn:420-445` pins only the JSON round trip, so it stays green.
- Proposed Fix: carry both through to `ScrollPost`, or refuse them as `protocol` until they work.
- Proposed Regression/Mutation Test: send `phase: began` through `Server` to a fake host and assert the recorded post. Mutation: drop the field in `client.byn`.
- Lesson: a round-trip test proves parsing, not behaviour.

### DDT-07: `locale.region` can inject a line into the app channel
- Severity: P2
- File: `protocol.byn:666-670`; `client.byn:187`
- Category: Bug
- Description: `region` is refused only when it contains a space. A newline passes and is written into `locale {tags} {region}`, so `"US\nquit"` sends a second command. This is a robustness fault more than a security one: the client already controls the app.
- Proposed Fix: accept only ASCII letters and digits in `region`.
- Proposed Regression/Mutation Test: `region: "US\nquit"` and `"US\r"` give `badField("region")`, and the fake host receives no line.
- Lesson: in a line protocol, validate against what is allowed, not one forbidden character.

### DDT-08: `fill` and `selectText` post key code 0 as Cmd-A
- Severity: P2
- File: `actions.byn:355-357,372-374`
- Category: Bug
- Description: key code 0 is a position, not a letter. It is A on US layouts but Q on AZERTY, where Cmd with it is Quit. The likely result is that `fill` closes the app under test. Not reproduced on an AZERTY machine.
- Proposed Fix: use the `set-selection` channel line whenever the app has the channel, as `selectText` does; otherwise look up the key code for "a" in the current layout.
- Proposed Regression/Mutation Test: `fill` on a fake host with the channel must record `set-selection` and no key post with code 0.
- Lesson: key codes name places on a keyboard; shortcuts name characters.

### DDT-09: Unknown modifier names are ignored
- Severity: P2
- File: `protocol.byn:600`; `mac.byn` (`MacHost.flags`)
- Category: Bug
- Description: neither the parser nor `flags` refuses an unknown name, so a click with `modifiers: ["command"]` is a plain click answered with `ok`. Unknown keys in a chord are refused (`client.byn:262`).
- Proposed Fix: validate against the known names and fail with `badField("modifiers")`.
- Proposed Regression/Mutation Test: `["comand"]` is refused; each valid name sets its own flag bit.
- Lesson: an input harness that drops what it does not know tests something else.

### DDT-10: `FakeHost` never has waiting lines, so the drains are untested
- Severity: P2
- File: `host.byn:202`
- Category: Test-Gap
- Description: `FakeHost.waiting` always returns null. The drain loops in `Actions.newest` and in `resize` therefore never run a body in headless tests, and deleting them keeps the suite green.
- Proposed Fix: return the next scripted line when one is queued.
- Proposed Regression/Mutation Test: queue two idles before an action and assert the newer one is used. Mutation: delete each drain.
- Lesson: a fake that cannot produce the awkward state hides the code written for it.

## P2: testkit

### DDT-11: `UiSession` clicks do not check that the target can receive them
- Severity: P2
- File: `testkit/session.byn:729-745`
- Category: Inconsistency
- Description: `spot` checks only that the centre lies inside the window. A disabled, covered or scrolled-out target is clicked anyway, and the event goes to whatever is there. The driver checks enabled and receives-events for the same action (`007-plan.md:153`). A test that expects "nothing happened" passes for the wrong reason.
- Proposed Fix: hit-test the point and fail when another element owns it; check enabled, with an opt-out for tests that click disabled controls on purpose.
- Proposed Regression/Mutation Test: `ui.click` on a button under an open dialog fails and names the covering element.
- Lesson: two harnesses for one UI need the same meaning of "click".

### DDT-12: The fuzzer can pass having done nothing
- Severity: P2
- File: `testkit/fuzz.byn:33,199-208`
- Category: Test-Gap
- Description: a step whose target is not found is skipped without being counted. A run in which every step is skipped passes, for example after a role rename. Each skip also waits the full tick budget.
- Proposed Fix: count performed and skipped steps and fail below a minimum performed share.
- Proposed Regression/Mutation Test: run a generator that names only absent targets; the run must fail.
- Lesson: a generative test must report how much it did.

### DDT-13: The role aliases due to last one release are still active
- Severity: P2
- File: `testkit/el/target.byn:577-590`
- Category: Inconsistency
- Description: the comment calls them "one-release compatibility aliases for spec 023 T3", and T3 is done (`023-tasks.md:19`). While they stay, `el.button` matches an `AXMenuItem`, `el.menuItem` matches a plain `AXButton`, and `el.row` and `el.listItem` match a plain `AXRow`. A regression from menu item back to button passes. Which release was meant is not written down.
- Proposed Fix: remove the aliases and fix the callers.
- Proposed Regression/Mutation Test: `el.button` does not match a node published as `AXMenuItem`. Mutation: publish menu items as `AXButton`; a palette or menu test must fail.
- Lesson: a compatibility shim needs a removal version next to it, or a test that fails when it is due.

### DDT-14: `FakeMeasurer` counts UTF-8 bytes as characters
- Severity: P2
- File: `testkit/measurer.byn:35`
- Category: Bug
- Description: `split` adds one per byte although the docs say characters. Arabic letters are two bytes, so Arabic words measure about twice their intended width, and wrap points in headless layout tests differ between scripts for no typographic reason.
- Proposed Fix: count `content.runes`; then review the expectations that change.
- Proposed Regression/Mutation Test: a four-letter Arabic word measures the same as `abcd`. Mutation: go back to bytes.
- Lesson: an ASCII-only fixture cannot tell bytes from characters.

## P2: tests and demos

### DDT-15: The gallery's character count is a byte count
- Severity: P2
- File: `src/demos/gallery/gallery.byn:669`
- Category: Bug
- Description: `Msg.fieldCharCount(current.length)` uses `string.length`, which is bytes (Bayan `SPEC.md:2369`). The Arabic gallery therefore shows about double. The existing test types only `Lawh UI`.
- Proposed Fix: `current.runeCount` (`SPEC.md:291`), or a grapheme count if the label should match what a user sees.
- Proposed Regression/Mutation Test: type `سلام` and expect a count of 4. Mutation: `.length` gives 8.
- Lesson: in Bayan `length` is bytes; any count shown to a user needs a named unit.

### DDT-16: No interactive UI test starts in Arabic, and no UI golden shows the gallery in Arabic
- Severity: P2
- File: `testkit/session.byn:15,868`; `testkit/fuzz.byn:50`; `src/demos/goldens/goldens.byn`; `testdata/golden/ui/`; `src/demos/gallery/gallery.test.byn`
- Category: Test-Gap
- Description: `UiStart.languages` defaults to `["en"]`, and a grep of `tests/` and `src/demos/` finds nothing that sets it. Both call sites fix the region to `"US"`. `testdata/golden/ui/` has `gallery-en` and `gallery-grids` but no Arabic pair. The responsive RTL test uses an inline catalog of about 17 messages rather than `locales/ar.ftl`, and opens no overlay. Arabic gallery pixels are covered by the native cases on macOS and by `gallery-ar` in the ungated Windows script (DDT-01).
- Proposed Fix: add `region` to `UiStart`, add `gallery-ar` and `gallery-ar-scale-2` goldens from the real catalog, and run the gallery fuzz in `ar` too.
- Proposed Regression/Mutation Test: mutation: swap leading and trailing padding in one container under RTL; a headless golden must fail.
- Lesson: an RTL option nobody sets is not coverage.

### DDT-17: The gates that prove other gates can fail are in no gate
- Severity: P2
- File: `scripts/release-check.sh:87-113`; `scripts/check-budget-fail.sh`, `check-hang-fail.sh`, `check-torture.sh`, `check-unicode-tables.sh`, `check-style.sh`, `check-style-goldens.sh`, `check-ahem.sh`
- Category: Test-Gap
- Description: none of these is named in `release-check.sh` or in a law's `check:` line. Apart from `torture.sh`, which runs `check-torture.sh`, no other script was found calling them. Freshness of the generated style and Unicode files, and the proof that budget and hang reports turn a run red, depend on someone remembering. `check-raster-imports.sh` and `check-service-callers.sh` do run, as law checks.
- Proposed Fix: add the cheap headless ones to `cheap_gates`; list the rest in `docs/releasing.md` as manual.
- Proposed Regression/Mutation Test: edit one line of `properties-gen.byn` by hand; the release check must fail.
- Lesson: a check no gate calls is documentation.

## P2: scripts

### DDT-18: Composed input can be skipped while the result line says it passed
- Severity: P2
- File: `scripts/ui-check-macos.sh:166-188,247`; `scripts/driver-check-macos.sh:191-195,322`
- Category: Bug
- Description: on a layout that is not US or ABC, the dead-key case is skipped with a note on stderr. The run exits 0 and the closing lines still say "composed key presses equal their text" and "compose and the spec 006 mac cases".
- Proposed Fix: count the skip and print it in the final line; exit non-zero in release mode.
- Proposed Regression/Mutation Test: stub `defaults` to report a French layout; the last line must say compose was skipped.
- Lesson: build the PASS line from what ran, not from a fixed sentence.

## P3

### DDT-19: `hello` does not list `menu`
- Severity: P3
- File: `client.byn:83` (served at `:133`)
- Category: Inconsistency
- Description: the server handles `menu` but omits it from `capabilities`, so a client that checks first will not use it. Protocol tests round-trip sample lists only (`tests/driver-protocol.test.byn:271-297`).
- Proposed Fix: add `menu`.
- Proposed Regression/Mutation Test: for every op the server serves, `hello` lists it. Mutation: remove one name.
- Lesson: derive a capability list from the dispatch, or test one against the other.

### DDT-20: `locate` keeps the last identical node, `expect` reads the first
- Severity: P3
- File: `actions.byn:236-240`; `driver/expect.byn:121-123`
- Category: Inconsistency
- Description: when two nodes agree in frame, name, id, value and role, an action goes to the last and an expectation reads the first. They can have different slots.
- Proposed Fix: have `Locate.resolve` return the index, and drop both searches.
- Proposed Regression/Mutation Test: two identical nodes with different slots; the act and the reading use one slot.
- Lesson: return identity from a lookup; do not search for it again by value.

### DDT-21: The accessibility audit passes an empty tree, and long walks are cut silently
- Severity: P3
- File: `audit.byn:17`; `mac.byn` (`macWalk`, 10000 nodes, depth 64)
- Category: Test-Gap
- Description: `isOk` is true when no node was read, so an app publishing nothing looks accessible. The walk stops at its limits without saying so.
- Proposed Fix: fail on an empty tree, and add a `truncated` flag to the result.
- Proposed Regression/Mutation Test: auditing an empty list is not ok. Mutation: make the publisher return no children.
- Lesson: "no violations" needs "and something was examined".

### DDT-22: Matcher and locator disagree on `text`
- Severity: P3
- File: `client.byn:369-383`; `driver/expect.byn:126`; `locator.byn:63-65`
- Category: API-Shape
- Description: locator `text` matches name or value; matcher `text` reads the name only. A field found by its text can fail `toHaveText` with the same text. The `visible` matcher and the `contains` and `matches` modes are in the protocol but refused.
- Proposed Fix: use one rule, and document the refused forms as not built.
- Proposed Regression/Mutation Test: a node found by `text: X` through its value satisfies `toHaveText X`.
- Lesson: one word in a protocol should have one meaning.

### DDT-23: The trace stores nanoseconds under the key `ms`
- Severity: P3
- File: `trace.byn:205-209`; `viewer/viewer.html:56`; comment at `trace.byn:48`
- Category: Inconsistency
- Description: `t0`, `t1` and `t2` are nanosecond readings under `ms`, and the viewer prints them raw. The comment at `:48` names `Actions.traced`, which does not exist.
- Proposed Fix: divide by 1000000 or rename the key; correct the comment.
- Proposed Regression/Mutation Test: a step with known clock readings writes the expected milliseconds.
- Lesson: a unit in a name is a claim a test can check.

### DDT-24: A failure inside `ui.wait` names the previous step
- Severity: P3
- File: `testkit/session.byn:607`
- Category: Bug
- Description: `tryWait` never calls `enter`, unlike every other step, so a failure while ticking is reported against the earlier call.
- Proposed Fix: `enter($"ui.wait({ms})")` as the first line.
- Proposed Regression/Mutation Test: a frame rule broken during `ui.wait(100)` gives a report naming `ui.wait(100)`.
- Lesson: a wrong location in a failure costs more than none.

### DDT-25: An unreadable tree golden equals an empty tree
- Severity: P3
- File: `testkit/session.byn:665-671`
- Category: Test-Gap
- Description: a missing or invalid UTF-8 golden becomes `""`. If the app also publishes an empty tree, the check passes with no golden.
- Proposed Fix: fail at once when the file cannot be read or decoded.
- Proposed Regression/Mutation Test: an empty tree against a path that does not exist must fail.
- Lesson: keep "could not read" apart from "empty".

### DDT-26: UI goldens cannot show corner radius or font size
- Severity: P3
- File: `testkit/ui.byn:430`
- Category: Test-Gap
- Description: `framesOf` drops the `rrect` radius and draws every glyph at one height, and it ignores call lines it does not know. This is partly documented. Native goldens cover radius and size, but need a screen.
- Proposed Fix: assert radius and size on the display list, and fail on unknown call lines.
- Proposed Regression/Mutation Test: change a button radius from 6 to 0; a headless test must fail.
- Lesson: write down what a golden cannot see beside the golden.

### DDT-27: Two rows renamed at once can take the same name
- Severity: P3
- File: `src/demos/edit/edit.byn:20-31`
- Category: Bug
- Description: the header says a name already there is refused, but `take` compares each new name only with the old `names`. Two rows committed together as `a.txt` are both accepted. It also refuses swapping two names.
- Proposed Fix: apply the edits to a copy, then refuse if the copy has duplicates.
- Proposed Regression/Mutation Test: commit `a.txt` to rows 0 and 1; `take` returns false and `names` is unchanged.
- Lesson: validate a batch against its result, not its starting state.

### DDT-28: Most demos drop the last budget and hang reports
- Severity: P3
- File: `src/kit/ui/run/loop.byn:135`; used only at `src/demos/title/title.byn:50` and `src/demos/edit/edit.byn:104`
- Category: Inconsistency
- Description: the doc says an app calls `flush` when its loop ends. Gallery, editor, parts, caret, window and accept do not, so a report from the final turn is lost.
- Proposed Fix: call `loop.flush(ref p)` after each loop.
- Proposed Regression/Mutation Test: a hang in the turn that handles close is reported before exit.
- Lesson: if every app must call it at the end, the loop should do it.

### DDT-29: Accessibility excuses point at a finished task
- Severity: P3
- File: `src/demos/goldens/goldens.byn:53,59,66,73`; `src/demos/gallery/gallery.test.byn:91,166,213`; `driver/ax-audit/main.byn:91`; 12 more in `tests/`
- Category: Inconsistency
- Description: the X7 excuse for "Example progress" reads "until 023 T11". T11 is ticked (`023-tasks.md:32`) and is about text scale, not that name. The excuse has no live end condition.
- Proposed Fix: rename the progress bar so X7 holds and delete the excuses, or cite the right task.
- Proposed Regression/Mutation Test: fail a test whose excuse matched nothing, so stale ones surface.
- Lesson: an excuse should fail when it is no longer needed.

### DDT-30: Scripts hide a failed compiler install and use whatever is on PATH
- Severity: P3
- File: `scripts/check-goldens.sh:22`, `check-budget-fail.sh:13`, `check-hang-fail.sh:14`, `build-check.sh:17`, `check-style.sh:14`, `demo-check.sh:25`, `torture.sh:30`, and six more of the same form
- Category: Inconsistency
- Description: `install-bayan.sh 2>/dev/null || command -v bayan` hides even a checksum failure, then runs an unpinned compiler. Release runs are safe: `release-check.sh:28-29` exports the pinned one, and `release/package.sh:21-22` checks the version.
- Proposed Fix: drop the fallback and the redirect; `BAYAN` already covers an intended override.
- Proposed Regression/Mutation Test: corrupt the cached archive; `check-goldens.sh` must exit non-zero and show the checksum error.
- Lesson: a fallback from a pinned tool removes the pin.

### DDT-31: Smaller script faults that hide or invent a result
- Severity: P3
- File and description:
  - `scripts/ui-check-macos.sh:38-50`, `driver-check-macos.sh:36-46`: an interrupt between stamp and reset leaves `src/kit/version/build-gen.byn` stamped, though the `stamp-build.sh` header says callers reset by trap. That file is dirty now; the cause was not established.
  - `scripts/driver-check-macos.sh:94,303-312`: an empty `front.txt` passes as "no demo became the frontmost app".
  - `scripts/windows-check.sh:26`: if the last listed file is deleted, the loop ends with status 1 and strict mode stops the script with no message.
  - `scripts/windows-ui-check.sh:293`: `tr | grep -q` under `pipefail` can fail a passing case through SIGPIPE on a long log.
  - `scripts/windows-ui-check.sh:219,430`: a missing Python PIL is reported as a wrong scroll-bar side.
- Category: Bug
- Proposed Fix: in order: reset in an EXIT trap; fail when `front.txt` is empty; use `if [ -e ]`; use `grep` with output to `/dev/null`; check for PIL at the start.
- Proposed Regression/Mutation Test: one each: send INT during a build and check `git diff`; stub `lsappinfo` to fail; delete the last tracked file in a scratch clone; a 1 MB log with the match on line 1; run without PIL.
- Lesson: for each check, ask what it prints when its input is empty.

## v0.8.0 features: where they are tested

From test names and greps; bodies were not reviewed for strength.

| Feature | Headless | macOS window script | Windows window script |
|---|---|---|---|
| Command palette | `palette.test.byn`, 18 tests, one RTL | none found | none |
| BiDi input P1 | `bidi-input.test.byn`, 13 tests | caret and text cases, none for the direction commands found | caret cases only |
| CSS `transition` | `transition.test.byn`, 9 tests, with reduced motion and interruption | none found | none |

## Checked, no finding
- `en.ftl` keys for the kit, gallery and `driver/locale` are all in `ar.ftl`.
- `testdata/golden/windows` has goldens for all 10 Windows cases.
- Missing-path scan: the hits in `demo-check.sh`, `look-matrix-macos.sh` and `demo-macos.sh` are generated files, a longer real path or a variable default. The hits in `check-style-a8.sh` and `site-check-examples.sh` were not followed up.
- `type` and `press` not requiring focus matches the plan's table (`007-plan.md:153`).

## Noticed
- `mac.byn` `MacLines.take` turns invalid UTF-8 into `""` without an error.
- `fill` with `""` selects all, then posts an empty text event; whether that clears the field is unverified.
- `testkit/step.byn:84` writes `menu:{command}` unescaped, so a command containing `,` would break the script form.
- `gallery.test.byn` ends with `!(hasClass(...) catch false)`, which also passes on an error.
- `editor.byn` and `parts.byn` import `kit.ui.testkit` into demo apps for `FakeTextSource`.
- `budget-macos.sh` cites Bayan 0.5.1; the pin is 0.5.8.
- `release-check.sh:92,108` needs tools in `~/.claude`, outside the repo.
- `.github/workflows` has no test run, only `boomerang-mirror.yml` and `pages.yml`.
