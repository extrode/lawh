# Audit v0.8.0: platform, access, run, live, io, locale

## Scope and confidence

- Base `3ee06e83` plus the dirty working tree, 2027-01-02. Paths are under `src/kit/` unless they start with `tests/`, `docs/`, `work/` or a spec number. `host.byn`, `menu.byn`, `drag.byn`, `ime.byn`, `ax.byn`, `ax-actions.byn`, `ax-text.byn` without a folder are in `platform/windows/`.
- Static reading only. No build, no test run, no Windows machine. Every finding is an inference from source; none was reproduced.
- Method deviation: the task named Read, Grep, semble and bayan MCP. Early reads also used Bash `sed` and `grep` (read-only). Semble and bayan MCP searches were not used. "No caller" claims rest on text search.
- The Windows gaps sit under spec 022 tasks T16-T23, still unchecked in `022-tasks.md`. The missing wiring named here is not listed there.
- Not read, so not cleared:
  - `platform/windows/{files,com,settings,formats,dialogs,shell,window,frame,text,fonts,pointer,keys,driven,session,contrast,win32}.byn`, most of `title-bar.byn`, `ax-text.byn` 1-999 and 1500+, `clipboard.byn` 1-439, `ime.byn` 1-479 (some lines seen through search only).
  - `platform/{ax-rules,ax-text,keys,options,pdf,image,image-windows,files,shape-cuts,clipboard-image}.byn`.
  - `platform/macos/{ax,ax-mirror,window,formats,control-formats,popover,surfaces,material,title-bar,files,close,clipboard-image,native,offscreen,drag}.byn`, most of `appkit.byn`, part of `drop.byn`.
  - `live/{wire,legal-gen}.byn`, `locale/{compile,fluent,xliff}.byn`, most tests. The `live/` module is therefore NOT audited beyond `platform/live.byn`; macOS AX was read only through the shared publisher.

| Severity | Count |
|---|---|
| P0 | 0 |
| P1 | 4 |
| P2 | 13 |
| P3 | 12 |

## P1

### PLA-001: Windows incoming drag and drop does nothing
- Severity: P1
- File: `drag.byn:981-1003`, `1007-1028`, `1031-1044`, `1047-1072`; `host.byn:1766`, `2091-2097`
- Category: Bug
- Description: The `IDropTarget` methods discard the data object (`let _ = data`) and the client point, and queue no event. No Windows production code produces `.dragEnter`, `.dragOver`, `.dragExit` or `.drop`; only `platform/macos/drop.byn` and the scripted line parser do. `dataObjectReadFiles/Text/Payload` (`drag.byn:726-741`) have no callers. The answer starts at -1 and changes only through `acceptDrop`, which the kit calls in reply to an event that never comes, so every drop is refused. Violates spec 022 R40.
- Proposed Fix: In enter, over and drop, read the data object, build the event with the existing `dragEventFromNative` (`drag.byn:147`) and queue it on the host's event queue, as `queueDragging` does in `macos/drop.byn:252`. Give the target a live owner at `host.byn:1766` instead of 0. Leave queues `.dragExit`.
- Proposed Regression/Mutation Test: Windows test that calls the registered target's vtable with a data object of two files, then asserts `dragEnter`, `dragOver`, `drop` with both paths, and the accepted effect. Mutation: remove the enqueue in `winDropPerform`; the test must fail.
- Lesson: A callback that ends in `let _ = data` is a stub. Test the callback, not only the helpers it should call.

### PLA-002: Windows outgoing drag never sends `dragEnd`
- Severity: P1
- File: `host.byn:1085-1088`; contract `platform/platform.byn:2296`
- Category: Bug
- Description: `let _ = startShellDrag(...)` throws away the operation done. `macos/drop.byn:360` is the only native producer of `.dragEnd`. The source control never learns that its drag ended or whether it was a move. Violates R40 ("It returns the effect: `dragEnd`").
- Proposed Fix: Queue `PlatformEvent { kind: .dragEnd, ops: result }` after `startShellDrag` returns, for cancel and failure too (0).
- Proposed Regression/Mutation Test: Run the beginDrag job with a substituted drag result of move, none and failure; assert exactly one `dragEnd` each with the right `ops`. Mutation: restore `let _ =`.
- Lesson: When a platform call reports its result by event, every return path must queue that event.

### PLA-003: Windows standard menu items do nothing
- Severity: P1
- File: `host.byn:1302-1308`, `1055-1083`; `menu.byn:365`, `767`; `ui/control/ui.byn:6334-6352`
- Category: Bug
- Description: WM_COMMAND and the popup job push `.menu` with the item's role as key (`quit`, `minimize`, `zoom`, `full-screen`, `about`). `menuPick` finds no command of that name and drops it. `WindowsMenu.systemCommand` and `WindowsMenuChordMatch.event`, which do the mapping, are called only by tests. Quit, Minimize, Zoom, Full Screen and About are dead from the menu. Violates R41.
- Proposed Fix: At both sites, route items with a standard role through the existing mapping (system command or the role's event) before the `.menu` push.
- Proposed Regression/Mutation Test: Send WM_COMMAND for each standard role to the host proc; assert the system command or event it gives, and that an app command still gives `.menu`. Mutation: bypass the role branch.
- Lesson: A mapping table with only test callers proves the table, not the feature.

### PLA-004: Windows menu chords are never resolved
- Severity: P1
- File: `host.byn:1215-1226`; `menu.byn:599`; `platform/platform.byn` (`nextEvent`, about 2871)
- Category: Bug
- Description: Key-down goes out as a plain `key` event. `WindowsMenuPlan.resolveChord` has only test callers, and `nextEvent` skips its own menu-owner lookup when there is a host window. Chords that exist only in the menu never fire, standard chords (F11, minimize) are dead, and a disabled item does not consume its chord. Violates R41.
- Proposed Fix: Call `resolveChord` in WM_KEYDOWN and WM_SYSKEYDOWN before queueing the key; on a match queue its event (or nothing when disabled) and mark the message handled.
- Proposed Regression/Mutation Test: Host-level key-down for an enabled menu-only chord, a disabled one and an unowned one; assert `.menu`, nothing, `.key`. Mutation: skip the disabled branch.
- Lesson: When shared code skips work because "the host does it", a test per host must show that the host does.

## P2

### PLA-005: A press while composing on Windows discards the syllable
- Severity: P2 (P1 if Korean input is a release criterion)
- File: `host.byn:1293`, `2125-2144`; `ime.byn:561-581`, `779`; `ui/control/ui.byn:9123`
- Category: Bug
- Description: `imeCompleteComposing` is called only on WM_KILLFOCUS. On a press the kit calls `endComposing`, which cancels (`CPS_CANCEL`) with text dropped. R37 requires completion before the press. `ImeSteps.step(.mouseDown)` models the right order and is tested, but production does not use it.
- Proposed Fix: In the button-down messages, call `imeCompleteComposing` when composing, before queueing the press.
- Proposed Regression/Mutation Test: Host-level: start composition, send WM_LBUTTONDOWN, assert commit text then press. Mutation: swap the order or use cancel.
- Lesson: A state model with its own tests must be the one production runs.

### PLA-006: UIA Level is off by one
- Severity: P2
- File: `ax.byn:1292-1293`; source `ui/control/ui.byn:1447`; `tests/control-grid-access.test.byn:210-211`
- Category: Bug
- Description: `placeLevel` is 0-based (roots 0, children 1) and UIA Level is 1-based. The `> 0` guard gives top rows no level and children level 1.
- Proposed Fix: Report `placeLevel + 1` for outline rows and keep the property absent for other roles.
- Proposed Regression/Mutation Test: Root, child and grandchild report 1, 2, 3; a plain row reports none. Mutation: drop the `+ 1`.
- Lesson: State the base of every index that crosses a platform API.

### PLA-007: The Windows tree loses the kit's roles (Law 019)
- Severity: P2
- File: `ax.byn:119-162`, `494`, `501`, `741-744`; `ui/node/ax.byn:268-269`
- Category: Bug
- Description: `WindowsAxSink.make` passes no kind, and `setKind` and `setHidden` have no callers. `PlatformAxNode.kind`, which R47 requires, does not exist. Roles are rebuilt from Mac names, so `list` and `listItem` become DataGrid and DataItem; `statusBar`, `tabPanel` and unnamed groups become Group or leave the control view. IsOffscreen is always false. The Mac's own role loss is tracked at `work/todo.md:57`.
- Proposed Fix: Add `kind` to `PlatformAxNode`, fill it in the publisher, pass it in `make`, and drive hidden state from the node.
- Proposed Regression/Mutation Test: Table test over every kit role from node to published control type. Mutation: clear `kind`.
- Lesson: Carry the kit's role to each platform; do not derive one platform's role from another's.

### PLA-008: UIA lacks RangeValue, Grid, Table, Selection and Window patterns (Law 039)
- Severity: P2
- File: `ax-actions.byn:33-45`, `99-102`; `ax.byn:213`, `766-771`, `1247-1299`
- Category: Bug
- Description: Only six patterns exist. Sliders, progress bars and steppers are excluded from Value because they have a range, and get no RangeValue, so their value can be neither read nor set. Table row and column data reaches the sink and is dropped. `labelledBy` has an id but no branch in the property getter; heading level and accelerator key are absent. Required by the spec 022 R47 table and spec 023 line 216.
- Proposed Fix: Add RangeValue first, then Grid, GridItem, Table, TableItem, Selection, then Window, and the missing properties.
- Proposed Regression/Mutation Test: For one node of each role, assert the pattern set from the R47 table; read and set a slider; compare Grid counts with the kit table. Mutation: remove one pattern from a role.
- Lesson: When a rule excludes a node from one pattern, assert which other pattern serves it.

### PLA-009: UIA change events are wrong or missing
- Severity: P2
- File: `ax.byn:766-793`; `platform/ax.byn:671-677`
- Category: Bug
- Description: Selection changes raise `isSelected` on the container, not on the item. Expand changes are published only for `AXRow`; combo box, pop-up and menu buttons raise nothing, and a disclosure triangle raises Value instead of ExpandCollapseState. Range controls raise Value, which they do not support. Menu open and close raise only structure events.
- Proposed Fix: Raise item selection events (or Selection_Invalidated for large changes) and ExpandCollapseState for every node with that pattern, RangeValue.Value for range controls, and the UIA menu events.
- Proposed Regression/Mutation Test: Record raised ids for each state change and compare with a table. Mutation: send the selection event to the container.
- Lesson: An event must name a property that its element supports.

### PLA-010: Windows menus show Mac chords as "Win+"
- Severity: P2
- File: `ui/control/menu-bar.byn:108-160`, `178-203`, `206-221`; `platform/keys.byn:836`
- Category: Inconsistency
- Description: `MenuBar.resolved` passes the `cmd-` chords unchanged on every system, and the Windows display form of cmd is `Win`. Undo reads "Win+Z" and Quit "Win+Q", while `editChord(.windows)` in the same file knows the Ctrl forms. `tests/control-menu-bar.test.byn:85` pins `cmd-q`. Once PLA-004 is fixed, the wrong chords would also be the ones matched.
- Proposed Fix: Resolve the edit entries through `editChord(for:)` with the running convention, and give standard entries a Windows chord or none. Fix this with PLA-004.
- Proposed Regression/Mutation Test: Resolve the standard bar for Windows; assert no chord contains `cmd` and Undo shows "Ctrl+Z". Mutation: pass `.mac`.
- Lesson: Test shown chords per convention, from the built menu rather than the formatter.

### PLA-011: Windows `setMenuBar` drops state-only and direction-only changes
- Severity: P2
- File: `host.byn:2266-2284`; `platform/menu.byn:50`; `ui/control/ui.byn:2549-2555`
- Category: Bug
- Description: The early return depends on `PlatformMenuItem.same`, which ignores enabled and ticked. `syncMenus` records the new list as shown, so later diffs find nothing to send and the native item stays stale. A change of `rtl` alone is ignored too. macOS compares direction (`macos/appkit.byn:3425`) and syncs state.
- Proposed Fix: Rebuild when `rtl` changes; otherwise call `setMenuState` for each item whose enabled or ticked differs.
- Proposed Regression/Mutation Test: Two `setMenuBar` calls differing only in enabled, ticked, then rtl; assert the native state after each. Mutation: restore the bare early return.
- Lesson: An equality that skips fields needs a second path for the skipped fields.

### PLA-012: Windows ignores the dark-menu rule when choosing native menus
- Severity: P2
- File: `host.byn:2298`, `1366-1384`, `2327`; `menu.byn:855`
- Category: Bug
- Description: `showsMenus` checks only for a live window. `WindowsMenu.showsNative`, which holds the R42 rule, has only test callers. `applyLook` runs only from `setAppearance`, not when a menu opens or on WM_SETTINGCHANGE, so a system theme change leaves menus in the old look.
- Proposed Fix: Use `showsNative` in `showsMenus`; call `applyLook` from the setting-change handler.
- Proposed Regression/Mutation Test: Host with dark look and failed dark-menu support must answer false; WM_SETTINGCHANGE must reapply the look. Mutation: drop the `showsNative` condition.
- Lesson: A policy function belongs in the public answer it governs.

### PLA-013: No menu access on Windows with `contentUnderTitle`
- Severity: P2
- File: `host.byn:2272-2273`; `menu.byn:840`
- Category: Bug
- Description: With content under the title no bar is attached, and the Alt/F10 popup that should replace it is not wired: `barPopUpPoint` has only test callers. `work/todo.md:12-13` tracks revisiting the decision, not the missing code.
- Proposed Fix: On Alt or F10, when there is no attached bar, open the planned menu at `barPopUpPoint`.
- Proposed Regression/Mutation Test: Send F10 to an under-title host; assert a popup request at the expected point, and none with an attached bar. Mutation: invert the under-title condition.
- Lesson: When a mode removes a standard control, test its replacement in the same change.

### PLA-014: `Locale.system` can skip the user's first language
- Severity: P2
- File: `locale/text.byn:128-145`; `tests/locale-review-fixes.test.byn:52-56`
- Category: Bug
- Description: The chain keeps only tags found in `localizations`. The existing G2 test shows that `localizations` may omit the source language. With user languages `["en", "ar"]`, source `en` and localizations `["ar"]`, the result is `[ar, en]`: an English-first user gets Arabic and a right-to-left layout.
- Proposed Fix: Treat the source language as available when filtering.
- Proposed Regression/Mutation Test: The case above must give `en` first; `["ar", "en"]` must still give `ar` first. Mutation: remove the source clause.
- Lesson: The source language is always an available language; test fallback with it as first choice.

### PLA-015: A replaced job can overwrite the new job's progress
- Severity: P2
- File: `ui/run/task.byn:51-69`, `322-328`, `344`
- Category: Bug
- Description: All jobs of a `Task` report into one cell. A cancelled job that is still running can call `report` after its replacement starts, and the UI shows the old job's value. Law 032 is checked only for `take()`. Value, total and version are also separate writes, so a reader can see a mixed pair.
- Proposed Fix: Give each generation its own progress cell. Publish value and total under one version check.
- Proposed Regression/Mutation Test: Start job A, replace with B, let A report 90 after B reports 10; assert 10. Mutation: share the cell again.
- Lesson: Extend L032 to progress: nothing from a stale generation may reach the UI.

### PLA-016: Tested Windows helpers have no production caller
- Severity: P2
- File: `menu.byn:365`, `599`, `767`, `840`, `855`; `drag.byn:726-741`; `ime.byn:561-581`; `ax.byn:494`, `501`, `1523`
- Category: Test-Gap
- Description: The unit tests pass while the features of PLA-001, 003, 004, 005, 007, 012 and 013 are dead. This is the common cause of most findings here. `work/todo.md:467` already tracks the missing end-to-end UIA run.
- Proposed Fix: Add host-level tests that send a window message and read the resulting event. Add a check that lists functions referenced only from `*.test.byn` and `tests/`.
- Proposed Regression/Mutation Test: The check must report a planted helper with only a test caller. Mutation: count test files as callers; the check must then miss it and its own test must fail.
- Lesson: A task is done when a production path calls the code, not when its helper's test passes.

### PLA-017: The Windows popup ignores `search`
- Severity: P2
- File: `host.byn:1055-1083`, `2300-2306`
- Category: Inconsistency
- Description: `popUpMenu` passes `search` into the job, but the job never reads `job.detail`. macOS adds a search field (`menuAddSearch`). A long menu that asks for search opens without it and with no sign that it was refused.
- Proposed Fix: Have Windows use the in-window overlay menu when `search` is not empty.
- Proposed Regression/Mutation Test: Request a popup with search on the Windows host; assert that the overlay opens with the field. Mutation: drop the condition.
- Lesson: A host that cannot honour a parameter must fall back, not ignore it.

## P3

### PLA-018: Tag dots and submenu icons are missing in Windows menus
- Severity: P3
- File: `menu.byn:454`
- Category: Inconsistency
- Description: The `tags` entry becomes an ordinary submenu and submenu icons are forced to -1. Finder tags are empty on Windows by design, so the dots have no data there; the lost submenu icon is a plain gap.
- Proposed Fix: Keep the submenu's icon index; omit the `tags` entry on Windows.
- Proposed Regression/Mutation Test: Plan a submenu with an icon and a `tags` entry; assert the index is kept and the entry is absent. Mutation: force -1.
- Lesson: Record each entry kind a host omits in its plan test.

### PLA-019: The attached menu is destroyed before it is replaced
- Severity: P3
- File: `host.byn:2271-2276`
- Category: Bug
- Description: `nativeMenuBar.destroy()` runs while the window still holds that HMENU; `SetMenu` follows. Between the two the window refers to a dead handle.
- Proposed Fix: Attach the new bar (or 0), then destroy the old one.
- Proposed Regression/Mutation Test: Record the call order and assert attach before destroy. Mutation: swap them.
- Lesson: Replace a borrowed handle before freeing it.

### PLA-020: UIA says focusable where SetFocus refuses
- Severity: P3
- File: `ax.byn:177-195`; `UiaActions.focus` in `ax-actions.byn`
- Category: Inconsistency
- Description: `canFocus` answers by role, so buttons without `acts.focus` report IsKeyboardFocusable true and then fail SetFocus with InvalidOperation.
- Proposed Fix: Derive both from `acts.focus`.
- Proposed Regression/Mutation Test: For every role with and without the action, assert that the property equals whether SetFocus is accepted. Mutation: restore the role test.
- Lesson: A capability and its action must read one source.

### PLA-021: UIA text range rectangles go stale when the window moves
- Severity: P3
- File: `ax-text.byn:1130-1149`; `ax.byn:893`
- Category: Bug
- Description: Providers and ranges copy the window origin and scale at creation. R46 asks for the value at the time of the call.
- Proposed Fix: Read origin and scale from the live bridge in the rectangle call.
- Proposed Regression/Mutation Test: Create a range, move the window by (100, 50), assert shifted rectangles. Mutation: use the stored origin.
- Lesson: Do not cache screen coordinates in objects a client keeps.

### PLA-022: Dropped UIA providers are never disconnected
- Severity: P3
- File: `ax.byn:1523`
- Category: Bug
- Description: `disconnectProvider` has no production caller; R46 says dropping an element calls it. Clients can hold dead elements and their memory longer than needed.
- Proposed Fix: Call it when the sink removes an element that has a provider.
- Proposed Regression/Mutation Test: Remove a node with a provider; assert one disconnect. Mutation: delete the call.
- Lesson: Test the release half of every lifetime rule.

### PLA-023: The Windows accessibility sink repeats work and keeps old roles
- Severity: P3
- File: `ax.byn:741-744`, `788-793`
- Category: Bug
- Description: Clipping by role is decided only in `make`, so a later role change does not update it. Structure changes are raised by both `post` and `add`/`remove`. Entries are found by linear scan, so a full publish is quadratic.
- Proposed Fix: Recompute clipping on role change and raise structure events from one place. Index entries by handle only if a measurement shows a cost.
- Proposed Regression/Mutation Test: Change a node's role and check clipping; add one child and assert one structure event. Mutation: raise from both places.
- Lesson: Each event needs one owner.

### PLA-024: Locale tag helpers disagree on accepted forms
- Severity: P3
- File: `locale/tag.byn:54-56`, `171-183`; `locale/plural.byn:18`; `locale/text.byn:128-145`
- Category: API-Shape
- Description: `LocaleTag.parse` rejects tags with a `-u-` extension and that preference is lost. `tagWords(at:)` ignores its separator. `pluralLanguage` splits only on `-` and is case-sensitive. `Locale.system` compares the raw source string, so `en_US` does not equal `en-US`.
- Proposed Fix: Parse and drop `-u-` extensions, remove or use the separator, and normalize through `LocaleTag` in the other two.
- Proposed Regression/Mutation Test: `ar-SA-u-nu-latn`, `en_US` and `EN-us` through parse, plural and system selection. Mutation: remove the extension handling.
- Lesson: Normalize a tag once, at the boundary.

### PLA-025: An empty variant may return empty text (Law 028)
- Severity: P3
- File: `locale/catalog.byn:84-107`, `449-468`
- Category: Bug
- Description: `flatten` and `resolve` return "" for a message whose pattern is `{ "" }`. Whether the catalog compiler rejects it was not checked (`locale/compile.byn` not read).
- Proposed Fix: Check the compiler first. If it accepts the message, reject it there.
- Proposed Regression/Mutation Test: Compile a message of `{ "" }` and expect a diagnostic. Mutation: remove the check.
- Lesson: Hold L028 for text after evaluation, not only for a missing key.

### PLA-026: POSIX save edge cases
- Severity: P3
- File: `io/save-posix.byn:57-58`, `74-83`, `120`, `170-174`, `251`; `io/save-windows.byn:159`
- Category: Bug
- Description: The temp name is 8 bytes longer than the target's, so a valid name near the limit cannot be saved. A new file always gets 0o644, even when the umask is stricter (documented in `io/save.byn:107`). `lastError` allocates before it reads errno, which may change it, and keeps only the low byte.
- Proposed Fix: Shorten the base in the temp name, apply the umask to new files, and read errno first as a full integer.
- Proposed Regression/Mutation Test: Save to a 255-byte name; save a new file under umask 077 and expect 0600. Mutation: restore the full base name.
- Lesson: Test a save at the name limit and under a strict umask.

### PLA-027: The loop trace writes two fields outside its version pair
- Severity: P3
- File: `ui/run/loop.byn` (the writes of `kind` and `phase`)
- Category: Bug
- Description: `kind` and `phase` are stored outside the seqlock's begin and end, so the watchdog can pair a new phase with an old beat. The effect is a wrong label in a hang report.
- Proposed Fix: Move both stores inside the version pair.
- Proposed Regression/Mutation Test: Step the writer one store at a time and assert that the reader never accepts a mixed record. Mutation: move one store out.
- Lesson: Every field read under a version check must be written under it.

### PLA-028: Spell checker locking, pool and parity
- Severity: P3
- File: `platform/spell.byn:33-36`, `185-188`, `229-243`
- Category: Inconsistency
- Description: Each `SpellChecker.system()` has its own mutex, but all share one NSSpellChecker, so two of them can call it at once. `openDocument` and `closeDocument` push no autorelease pool, so off the main thread autoreleased objects may stay. Windows and Linux have no checker; the file header documents that.
- Proposed Fix: Share one book for the system checker and add pools to both calls. Track a Windows checker as its own task.
- Proposed Regression/Mutation Test: Two system checkers on two threads with a counter that asserts no overlap. Mutation: give each its own mutex.
- Lesson: Lock the shared object, not the wrapper.

### PLA-029: A failed wake event could leave the Mac waker pending
- Severity: P3
- File: `platform/macos/waker.byn:73-87`
- Category: Bug
- Description: If creating the NSEvent returns null, the pending flag stays set and later wakes are merged into one that was never posted. Theoretical; no known trigger.
- Proposed Fix: Clear the flag on the null path.
- Proposed Regression/Mutation Test: Substitute a null event once; assert that the next wake posts. Mutation: leave the flag set.
- Lesson: Undo a coalescing flag on every path that does not post.

## Parity summary

| Area | macOS | Windows | Linux |
|---|---|---|---|
| Native host | yes | yes | none found in `src/kit`; portable code only |
| Spell checker | NSSpellChecker | none (documented) | none (documented) |
| Menu bar | yes | PLA-003, 004, 010, 011, 013 | no host |
| Context menu | native, search | PLA-012, 017, 018 | overlay |
| Drag and drop | yes | PLA-001, 002 | no host |
| IME | yes | PLA-005 | no host |
| Clipboard text | yes | sound where read | no host |
| Clipboard image | yes | missing, tracked | no host |
| App icons, services, tags | yes | empty by design (`windows/files.byn:817-829`) | empty by design |
| Accessibility | AX | PLA-006 to 009, 020 to 023 | no host |

## Checked, no finding

- Locale: calendars, digits, region, watch, pseudo, the chain's script guard.
- Run: scope and CloseGuard, BusyLook, HangCheck, clock fallbacks.
- macOS: clipboard, input, debugger and menu code; the autorelease pools of the drop code.
- Windows pump: modal accounting, event and waker coalescing, WM_QUERYENDSESSION, popup bitmap ownership.
- Windows memory: clipboard HGLOBAL ownership, open/close pairing and retry; drag PIDL and COM release; refcounts of drop objects, UIA elements, patterns and ranges; IMM context pairing.

## Noticed outside the findings

- Already tracked, not counted: unchecked `calloc` in `ax.byn` and a partial SAFEARRAY leak in `ax-text.byn` (`docs/audits/2027-01-01-codebase-audit.md`); missing Windows clipboard images, blur, turned text, `setEdited` and `announcePriority` (`work/todo.md:470`); owner and xattr loss on save (`work/todo.md:60`).
- `.replace` dropping a critical job is API-02 in `audit-v080-api-shape.md`.
