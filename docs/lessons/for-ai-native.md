# Lessons for AI agents: native UI, AppKit, CoreText

Part of `for-ai.md` (its editing rules apply). Key: →2001 = error BYN2001.

## 3. Native truth (cap 15)

- `bayan test` & the fake host prove nothing about native pixels: before merging a control-layer change run scripts/ui-check-macos.sh or drive the real window (`--ui-script … --snapshot x.png`) & look at the PNG.
- Transcripts can match while layout is wrong: `cmp` PNGs at every script step. Bisect: build demo per commit (~30 s) & `md5` its snapshot. A golden differing while window & snapshot agree was missed.
- Screen-needing commands only via `bash scripts/with-screen.sh [--watching] <cmd>` (machine-wide lock; `--watching` keeps windows off-screen). Bare ui-check-macos.sh opens windows on owner's screen.
- Display asleep/screen locked → scaled clicks (`61.1 10.9` for `100 60`), every check unmet from one test on. with-screen.sh exits 4 if it happened mid-run; `caffeinate` doesn't stop a lock. A driver timeout names the tree it read.
- JXA: CF dictionary needs `ObjC.castRefToObject` before `deepUnwrap`, else every key is undefined (lock check always said unlocked). driver-check failing every case w/ `no window` = locked screen.
- AXWindows omits other Spaces: "0 nodes" in driver timeout = someone switched desktops mid-run (check `log show`, process Dock, "finished animating"). Off-screen windows join all Spaces for this.
- Release gates run the suite w/ `LAWH_OFFSCREEN`: before a release also run once under `with-screen.sh --watching`, not only bare.
- `runModal` panel can't be driven w/ display asleep: keys posted to pid reach an NSAlert, not a save panel (remote view service). `CGWindowListCopyWindowInfo` by pid shows what's on screen when AX shows nothing.
- Off-screen (`--watching`): `beginSheet:` moves parent on-screen, titled child brings one on, `runModal` centres, AX won't grow below screens; `screencapture -l` & hit-tests fail; `CGEventPostToPid` keys arrive.
- `LAWH_DAMAGE_CHECK=1` redraws each damage-only frame whole & compares; diff → stderr, exit 3 at quit. Use when touching recording, extents or damage (ui-check sets it).
- ui-check: `wait:` in a native case breaks window-vs-snapshot log check (real elapsed times): give frames w/ resizes. `--write` rewrites every golden it passes: restore others w/ `git checkout --`.
- Driver input is real: press ≤ 3 pt from an edge or in 12 pt bottom corner resizes the window (driver-check skips those). Element frames are screen points: subtract the `role: "window"` element's x & y.
- Synthetic `resize:` never enters AppKit live-resize: test w/ held drag (scripts/driver-resize-macos.sh). Undrawn strips show only in a recording (scripts/ax/fling.swift, `LAWH_UNDRAWN=1`, `LAWH_SLOW_FRAME=1`).
- Leaks: `MallocStackLogging=1 leaks --atExit [--list] -- <bin …>`, group by last .byn frames; pools: `OBJC_DEBUG_MISSING_POOLS=YES`. perf-check's bytes/event include `--ui-script` parsing.
- Profile before guessing: `sample <pid> 4` on a `--ui-script` run of a few thousand keys (plain `bayan build` has symbols; suspected resize work was 4/1,423 samples). Check pixels w/ `--snapshot` + `cmp`.
- Measure mac text behaviour w/ a ~20-line Swift `NSTextView` probe, don't reason about it.
- Screen-timing editors: blinking carets & always-repainting windows never "hold still": make caret solid, else stop at first frame (`ACT_FIRST=1`) & check saved file.

## 4. macOS / AppKit / CoreText (cap 10)

- CoreText returns NULL typesetter past ≈10,000 UTF-16 units (10,239 ok, 10,241 failed, macOS 26). Kit shapes in `shapeChunk` (4,096-byte) pieces; bound input on any new CoreText path over user text.
- Never pass text maybe starting w/ U+FEFF to raw `CFStringCreateWithBytes`: drops the BOM, shifting indexes by one. Kit uses `nativeStringOf`; `tools/native` builds from UTF-16 (`CFStringCreateWithCharacters`).
- ObjC method = stateless `@exportC` fn added w/ `class_addMethod`: state on the object (`objc_setAssociatedObject`), queue work for `poll`. Nil-able param is `c_void*?` in both, or it traps.
- AppKit live-resize loops inside `sendEvent:` until mouse-up, so a pull loop draws nothing then; host resizes per drag itself (`NativeHost.grab`/`follow`). macOS 26 zones: 3 pt in from edge, 10–12 pt bottom corner.
- `postEvent:atStart:` of an app-defined event from a compute thread wakes main's wait (100/100, ~6 ms apart, worst 9.7). Fiber timers don't shorten the AppKit wait; only a posted event does.
- Never call `NSSharingServicePicker` or other tracking-loop UI from an unattended native run: waits for the pointer.
- AppKit can draw actual controls into a bitmap in an unordered `NSWindow`; this does not exercise popup/hover tracking, and field-editor compositing can clip the native focus mask. Mark those reference gaps rather than passing a rest image off as that state.
- Shifted menu chord needs the shifted twin (`G`, `{`) in item & both NSEvent char fields, else AppKit picks unshifted (`G`/`g` → ⌘G). Map back to canonical chord name in `Native.keyEvent`.
- `NSURL.setResourceValue` on Finder tags can block in synchronous Spotlight XPC, even on a local temp file. Write the binary Finder tag xattr and verify it through the normal URL getter.
- ICU links from `libicucore` w/ lawh's own `extern c` decls under `comptime if Target.os is .macos`.

## 4b. Windows / Direct2D / Win32 (cap 10)

- Direct2D `pushClip(..., d2dAntialiasAliased)` snaps logical DIPs inward/nearest at fractional scales (`1.25x`/`1.5x`): snap `WindowsFrame.clip` outward to physical pixels (`floor` left/top, `ceil` right/bottom) so `LAWH_DAMAGE_CHECK` matches whole-frame redraws.
- Win32 `lParam` quantizes mouse coordinates to 16-bit integer physical pixels: normalize `event mouse` coordinates in `events_from_log` (`scripts/windows-ui-check.sh`), not in `pointer.byn`.
- Filter standalone invisible bidi format glyphs (`U+061C`, `U+200E`–`U+200F`, `U+202A`–`U+202E`, `U+2066`–`U+2069`) in `WindowsText.shapePiece` or DirectWrite renders dotted `[FSI]`/`[PDI]` boxes.
