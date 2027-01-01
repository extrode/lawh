# 001 — The platform boundary (`kit.platform`)

Status: in force from 2026-12-10. This is the contract Bayān FFI must cover for Lawh to drop the Swift host
(coordination board line lawh → bayan FFI).

## Rule

Lawh reaches the OS through one module, `kit.platform` (`src/kit/platform/`), and on macOS its native backend
`kit.platform.macos` (`src/kit/platform/macos/`), which only macOS entry points import. Nothing else in Lawh talks to a
host, a pipe or (later) a C function. The host executes; Lawh decides. Lawh owns BiDi runs and visual order, line
breaks, caret and selection mapping (from the cluster offsets `shapeRun` returns) and layout. The host owns a
window, a surface, input events, and CoreText shaping and glyph drawing. No layout, text or widget logic lives in
the host.

On macOS `kit.platform` makes the five calls itself through Bayān FFI (the native backend, below), with no host
process. The Swift host `demo/bidi-caret/macos/main.swift` and its stdio transport stay as a stand-in until P4
deletes them (`--stdio` on a demo, `scripts/demo-macos.sh --stdio-host`). Callers do not change.

## The calls

| Call | In | Out | C-level surface FFI must cover |
|---|---|---|---|
| `shapeRun(text, size, rtl)` | UTF-8 bytes of one directional run, point size, direction | glyphs in visual (left-to-right) order: font handle, glyph id, advance, offset from the pen (`dx`, `dy` up), cluster byte offset into `text` | `CFAttributedStringCreate`, `CTTypesetterCreateWithAttributedStringAndOptions` (`kCTTypesetterOptionForcedEmbeddingLevel`), `CTTypesetterCreateLine`, `CTLineGetGlyphRuns`, `CTRunGetGlyphCount`, `CTRunGetGlyphs`, `CTRunGetAdvances`, `CTRunGetStringIndices`, `CTRunGetAttributes` (font), `CTRunGetPositions`, `CTFontCreateUIFontForLanguage` or `CTFontCreateWithName`. CoreText gives UTF-16 indices: the stand-in host maps them to UTF-8 bytes today; under FFI `kit.platform` does, with `Utf16Map.byteOffsets` |
| `drawGlyphs(font, glyphs, positions, color)` | font handle from `shapeRun`, glyph ids, points (top-left origin, y down), RGBA | — | `CTFontDrawGlyphs`, `CGContextSetRGBFillColor`, `CGContextSetTextMatrix`; `CGGlyph` and `CGPoint` arrays across the boundary |
| `fillRect(x, y, w, h, color)` | points, RGBA | — | `CGContextFillRect`, `CGContextSetRGBFillColor` |
| `present()` | — | — | `NSView setNeedsDisplay:` / `CALayer` contents, or blit of a `CGBitmapContext` |
| `nextEvent()` | — | `key <chord>`, `text <hex UTF-8>`, `resize w h [rescale]`, `mouse down\|up\|move x y[ shift][ clicks N][ button B]`, `tick T`, `focus in\|out`, `quit` | `NSApplication nextEventMatchingMask:…`, `NSEvent keyCode`/`modifierFlags`/`characters`/`locationInWindow`, `interpretKeyEvents:` + `insertText:` for typed text, window resize notification; `objc_msgSend` under several typed signatures |

What that asks of Bayān FFI (board line items (1)–(5), plus this):

1. `@link` frameworks: CoreText, CoreGraphics, CoreFoundation, AppKit.
2. `c_double` (`CGFloat`) and `c_float`.
3. `@cLayout` structs by value: `CGPoint`, `CGSize`, `CGRect`, `CGAffineTransform`.
4. `objc_msgSend` under several typed signatures (AppKit window, view, event).
5. Opaque handles: `CTFontRef`, `CTLineRef`, `CTRunRef`, `CGContextRef`, `CFStringRef`, `NSWindow*`.
6. **New:** CoreText calls by value and by out-array (`CTRunGetGlyphs(run, range, CGGlyph*)`), and arrays of
   `u16` glyphs, `CGPoint`, `CGSize` and `CFIndex` passed across the boundary in both directions.

A key event is a chord `[ctrl-][alt-][shift-][cmd-]<key>`, the modifiers in that order: `<key>` is one of `left right
up down home end pageup pagedown backspace delete return tab escape insert f10 menu`, or the key's one printable
unmodified character, lowercased (`cmd-z`, `shift-cmd-z`, `ctrl-a`). A key with neither ⌘ nor ⌃ that types is `text`
(⌥ letters too: ⌥S is `text ß`); Return with no ⌃⌥⌘ is `text` `0a`, Tab is `tab`. A mouse line's `clicks N` is the
click count (absent for 1), `button B` the button (absent for 0, the primary; 1 secondary, 2 middle). `tick T` is
the time `T` in seconds since the window opened; `focus in`/`focus out` the window took or lost the keyboard. Ticks
and focus come only after `wantTicks(on: true)` (off by default, so a program that draws per event does not draw
for time passing); a script's `wait:` and `focus:` give them either way.

`Platform.fake(events, recordDraws: false)` skips building and recording draw, clip and present lines.
Events, shaping, accessibility and other platform calls are unchanged; presents still count as frames.

Calls with no stand-in host protocol, kept in memory with no window (fake, scripted, snapshot, stdio); the fake and
scripted backends record each as a line in `calls`:

| Call | Recorded | Native implementation |
|---|---|---|
| `wantTicks(on)` | `ticks on`, `ticks off` | idle wakes (every 0.1 s) give `tick`; a change of `isKeyWindow` gives `focus`. A driven window is never key: it sends `focus in` once |
| `clipboard(primary)` → string | `clipboard general\|primary` | `NSPasteboard generalPasteboard` `stringForType:` `public.utf8-plain-text`; `primary` gives "" (macOS has no primary selection) |
| `setClipboard(s, primary)` | `set-clipboard general\|primary[ <hex UTF-8>]` | `clearContents`, `setString:forType:` `public.utf8-plain-text`; `primary` does nothing |
| `beginClipboardText(size)`, `addClipboardText(bytes)`…, `endClipboardText()` | at the end, as `setClipboard`; over 64 KB `set-clipboard general bytes <count>` | an `NSMutableData` filled by `appendBytes:length:`, then `clearContents`, `setData:forType:` `public.utf8-plain-text`: text of any length with no Bayān string |
| `openClipboardText()` → length, `readClipboardText(from, until, to)`…, `closeClipboardText()` | `clipboard general` | the `NSData` of `dataForType:` (else `stringForType:`'s UTF-8) kept until the close, read by `getBytes:range:` |
| `publishText(update)` | (not recorded; the mirrors are in `publishedTexts`, an ask outside one gives the event `ax miss <key> <start> <length>`) | a no-op until 018 T20b: a `PlatformAxText` per text element |
| `copyFiles(paths)` | `copy-files[ <hex UTF-8 path>…]` | `clearContents`, `writeObjects:` one `NSPasteboardItem` per path holding `public.file-url` (`NSURL fileURLWithPath:` `absoluteString`), the first also the paths, one per line, as `public.utf8-plain-text`. No cut flag: Finder has none; an app that moves on paste keeps its own marker |
| `pastedFiles()` → paths | `pasted-files` | `readObjectsForClasses: @[NSURL] options: @{NSPasteboardURLReadingFileURLsOnlyKey: @YES}`, each URL's `path` |
| `clipboardHasFiles()` → bool | (not recorded) | `canReadObjectForClasses:options:` as above; reads no item |
| `clipboardChanges()` → count | (not recorded) | `changeCount`; the fake counts its own general-clipboard writes |
| `clipboardHasImage()` → bool | (not recorded) | false when `clipboardHasFiles`; else `availableTypeFromArray:` of `public.png`, `public.tiff`; reads no data |
| `pastedImage()` → PNG bytes | `pasted-image` | `dataForType:` `public.png`, else `public.tiff` encoded by ImageIO ("Images") |
| `copyImage(png)` → bool | `copy-image <byte count>` | `clearContents`, `setData:forType:` `public.png` |
| `wantImageDrops(on)` | (not recorded) | `registerForDraggedTypes:` with or without `public.png` and `public.tiff` |
| `droppedImage()` → PNG bytes, once | `dropped-image` | the `NSData` the drop kept on the content view |
| `setPointer(shape)` | `pointer arrow\|text\|hidden` | `NSCursor arrowCursor`/`IBeamCursor` `set`; `hidden` is `setHiddenUntilMouseMoves:YES` |
| `setTextCaret(rect)` | none (`textCaret`) | kept on `LawhInputView`, whose `firstRectForCharacterRange:actualRange:` answers it on screen: where candidates and accents open |
| `endComposing()` | `endComposing` | `-[NSTextInputContext discardMarkedText]`, and the input view emptied |
| `settings()` → `PlatformSettings` | `settings` | `doubleClickInterval` from `+[NSEvent doubleClickInterval]`; `blinkOn`/`blinkOff` 0.65/0.35 or the user's defaults, 0 with "Prefer non-blinking cursor" and in driven windows (`caretBlink`); `doubleClickDistance`, `blinkTimeout` 0 (not read). With no window, what `setSettings` gave (all 0 by default) |

## The native transport (Bayān FFI)

`src/kit/platform/macos/appkit.byn` declares the AppKit, CoreText, CoreGraphics, CoreFoundation and ImageIO calls
as `extern c` and holds the window in a `NativeHost`, which implements `kit.platform`'s `IPlatformHost`; `Platform`
holds it as an `Owned<dyn IPlatformHost>` and dispatches to it when its backend is `.native`. It sits in its own
module because on Bayān v0.5.2 `@link(os: .macos)` only drops the link flag, so `kit.platform` alone links on
Linux. A demo parses its command line with `PlatformOptions` (`src/kit/platform/options.byn`) and opens the backend
with `NativePlatform.open` (`src/kit/platform/macos/native.byn`): no arguments open a window
(`NativePlatform.window`), `--snapshot <png> --keys k,…` renders off-screen and writes the last frame
(`NativePlatform.snapshot`). `--snapshot-scale 1|2|3` sets pixels per point without changing the point size;
without it the snapshot uses the display scale. `--stdio` uses the stand-in host.

| Call | Native implementation |
|---|---|
| `shapeRun` | The system UI font in an `NSMutableDictionary` of attributes, `kCTTypesetterOptionForcedEmbeddingLevel` 0/1, `CTTypesetterCreateLine`; runs read by their left edge, the pen from the leftmost glyph (an RTL run's trailing space hangs at a negative x), UTF-16 indices mapped with `Utf16Map.byteOffsets`. Font handles index a list of retained fonts, deduplicated with `CFEqual` |
| `fillRect`, `drawGlyphs` | Straight into a `CGBitmapContext` in sRGB at the backing scale, the CTM flipped to y down; glyphs with the text matrix (1, 0, 0, −1) |
| `present` | `CGBitmapContextCreateImage` set as the content view's `layer.contents`; a snapshot counts the frame |
| `nextEvent` | A polling `nextEventMatchingMask:untilDate:inMode:dequeue:` loop. Key presses go through the host's key table (`Native.keyEvent`) and are not passed to AppKit unless they give no event (⌘Space, a ⌘ key with no printable character); mouse events in the content area are passed on with y flipped, `clickCount` as `clicks`, right and other buttons (`buttonNumber`) as `button`. A content-size change gives `resize`, a closed window `quit`; with `wantTicks(on: true)` an idle wake gives `tick` and a key-window change `focus`. A driven window's script posts `clickCount`, right and other mouse events, and chords with their modifier flags; `wait <ms>` holds the script that long |

Limits, each a line in `work/todo.md`: no IME composition (no `interpretKeyEvents:`), and no redraw during a live
resize (AppKit runs its own loop while the edge is dragged; needs Bayān callbacks). `scripts/native-check.sh`
checks the backend against the stand-in host: equal shaping, and snapshot pixels equal away from glyph edges.

### Drag and drop (spec 017 R60)

- **Out**: `Platform.beginDrag(paths, as: payload, for: ops)` builds one `NSPasteboardItem` per file
  (`public.file-url`, the first also `org.extrode.lawh.drag-payload`) in an `NSDraggingItem` framed with the file's
  Finder icon (AppKit adds the count badge), and calls `beginDraggingSessionWithItems:event:source:` on the content
  view with `NSApp.currentEvent`. The content view is the `NSDraggingSource`: its
  `draggingSession:sourceOperationMaskForDraggingContext:` answers the mask `beginDrag` set (in and out of the app),
  and `draggingSession:endedAtPoint:operation:` queues `dragEnd` with the operation done.
- **In** (`src/kit/platform/macos/drop.byn`, Bayān 0.5.7 callbacks): at window creation the content view's class is
  swapped (`object_setClass`) for `LawhContentView`, a subclass made at run time whose `draggingEntered:`,
  `draggingUpdated:`, `draggingExited:`, `prepareForDragOperation:` (YES) and `performDragOperation:` are stateless
  `@exportC` functions added with `class_addMethod`; the view is registered for `public.file-url` and
  `org.extrode.lawh.drag-payload`. The callbacks run inside AppKit's wait in `poll`, so they never call the program:
  each builds the event (point in the view, flipped to top-left as mouse events; `NSEvent.modifierFlags`;
  `draggingSourceOperationMask`; the file URLs of `draggingPasteboard` by the `pastedFiles` code; the payload by
  `stringForType:`), appends its event line to an `NSMutableArray` associated with the view and posts an
  application-defined event marked `dropMark` (ASCII "lawd") to end the wait. `poll` takes the queued lines first,
  oldest first, and parses them as script lines; `Platform` then fills them as scripted ones (`fillDrag`).
  `acceptDrag` stores its op on the view (an associated NSNumber); `draggingEntered:` clears it, and
  `draggingUpdated:`/`performDragOperation:` answer it when the source offers it: the app answers a turn late, as
  AppKit asks again. Until the app answers, a drag from another app is answered none, and one of the app's own
  (`draggingSource` not nil) is answered copy, else move, else link: AppKit may track its own session in a loop of
  its own where the app gets no turn, and a drag answered none is never dropped. No state lives in Bayān globals:
  a function cannot read a module `var`, so the queue and answers are the view's associated objects.
- **Headless**: drag event lines `drag enter|over|drop X Y ops N [alt] [cmd] [files <hex>] [payload <hex>]`,
  `drag exit`, `drag end <op>`; calls `begin-drag <ops> <hex payload or -> <hex path>…` and `accept-drag <op>`.
  Needs a screen to check: the drag image, Finder taking the files, the session's operation, a drop from Finder and
  an in-app drag between two grids (whether the app gets turns during its own session).

### Images

An app pastes a screenshot or takes a picture dragged from a browser as the bytes of a PNG file (asked by Midad).

- **One format out.** A PNG is given as it is. A TIFF, which AppKit apps and screenshots put on the pasteboard, is
  encoded by ImageIO (`CGImageSource` to `CGImageDestination`), its largest picture when it holds several.
  `NSBitmapImageRep` was not used: it decodes before its size can be asked.
- **Limits** (`PlatformImage`): 64 MB of PNG and 64 megapixels, a TIFF of 256 MB. The size is read from the header, so a
  picture that claims more is refused undecoded. Past a limit, or unreadable, gives empty bytes.
- **Read only when asked.** `clipboardHasImage` asks for the types alone, and no focus or wake reads the pasteboard. A
  TIFF is encoded in `pastedImage` or `droppedImage`, on the caller's thread.
- **Files win.** Finder's copy of a file carries its icon as a picture, so a clipboard or a drag with files is no image.
- **Drops are asked for** (`wantImageDrops`): a program that knows only files would otherwise be offered drags whose
  `files()` is empty. The event has `image`; the bytes stay out of the event line. `performDragOperation:` keeps the
  pasteboard's `NSData` on the view when the drop is accepted, since the source may take its data back afterwards;
  `droppedImage` takes it, and the next drag's enter lets go of one left unread.
- **Headless**: `drag-enter:XxY@image:<hex PNG>`, or an event line ending `image[ <hex PNG>]`. For the clipboard a test
  calls `copyImage`.
- **Not covered**: a picture a source only promises as a file (`NSFilePromiseReceiver`) or gives in another type alone
  (JPEG, HEIC, PDF). Needs a screen to check: a real screenshot pasted, and a picture dragged from a browser.

### Menu bar (spec 011 R20)

- **Calls**: `Platform.setMenuBar(items, rtl)` takes the bar flattened (`PlatformMenuItem`: `menu` … `end`, `item`
  naming a command, `separator`, `standard` for an item the OS performs: about, hide, hide-others, show-all, quit,
  minimize, zoom, front, full-screen); `setMenuState(id, enabled, ticked)` syncs a command's items. `Ui` makes both from `MenuBar`
  and `ui.commands` at the start of a frame (`syncMenus`): the whole bar after a new bar, a change of language or a
  retitle, else one `menu-state` per changed command.
- **Full screen**: AppKit keeps one visible `toggleFullScreen:` item: it hides the app's, whose chord (⌃⌘F) still works,
  behind a twin showing 🌐F, and titles it itself (Enter or Exit Full Screen, in the system's language for the app).
- **macOS** (`src/kit/platform/macos/menu.byn`): an `NSMenu` tree made NSApp's main menu; menus marked `services`,
  `window`, `help` go to `setServicesMenu:`, `setWindowsMenu:`, `setHelpMenu:`. Command items target one
  `LawhMenuTarget` (a class made at run time): its `lawhMenuPick:` queues `menu <id>` on the target as the drag
  callbacks do (`queueDrop`, `dropMark`), and `poll` takes it; `validateMenuItem:` answers the item's `tag`, the
  command's enabled state as last synced (state on the item; no program code in a callback). Standard items have
  AppKit's own actions (`terminate:` asks the app as the Dock's Quit: `quitRequest`). Key equivalents: Lawh reads key
  downs itself in `poll`, so before turning a ⌘ or ⌃ key down into a `key` event it asks the main menu's
  `performKeyEquivalent:`, as `sendEvent:` would; when the menu takes it, the key is not given. AppKit takes a
  disabled item's chord too and performs nothing (checked in `menu.test.byn`), so the fake backend does the same.
- **RTL**: every `NSMenu` gets `userInterfaceLayoutDirection` from the app's locale (`ui.locale`), so the dropdowns
  lay out right to left in Arabic. The bar itself (the order of the menus across the screen) follows
  `NSApp.userInterfaceLayoutDirection`, which comes from the OS language (or `AppleLanguages`), not from the app's
  in-app language: an app switched to Arabic on an English Mac gets RTL menus in a left-to-right bar.
- **Headless**: calls `menu-bar ltr|rtl | <entry> | …` (`PlatformMenuItem.line`) and `menu-state <id> on|off[ ticked]`;
  event line `menu <id>`; script step `menu:<id>`. A `key` line whose chord an item owns comes as `menu <id>`, as on
  macOS. Needs a screen to check: the bar shown, a pick by pointer, Services filled, the Window menu's window list.

### Window frame, animated frame changes and window modes

- **Animated frame changes** (zoom, Window ▸ Fill and Center, tiling): `-[NSWindow setFrame:display:animate:]` with
  animate YES runs its own loop inside `sendEvent:` for about 0.25 s, so the program, which only draws between
  `poll`s, showed the old content until the end, then jumped. Kit windows are `LawhWindow`
  (`src/kit/platform/macos/window.byn`, a subclass made at run time; the watching-mode class derives from it), whose
  `setFrame:display:animate:` stores the target on the window (an associated NSValue), posts the idle mark and
  returns; a hidden window, or animate NO, gets `setFrame:display:` at once. `step` takes the target
  (`animateFrame`) and plays a `FrameAnimation` over AppKit's own `animationResizeTime:`, eased, whole points: each
  pass sets the frame for now inside the CATransaction the program's next frame commits (`liveOpen`, as the live
  resize does), then gives `resize`; `poll` waits at most 8 ms while one plays. So content and frame move together,
  one program frame per step. Live edge resizes still go through `grab`/`follow`. Unverified on a screen: whether
  macOS 15+'s Fill/Center and tiling go through `setFrame:display:animate:` (a private path would still jump);
  `window.test.byn` checks the method, the target hand-off and the eased steps headless.
- **Smooth-maximize check (2026-12-20, macOS 26.6.2)**: an Objective-C probe (`tmp/zoom-probe/h.m`, gitignored) makes
  a `NSWindow` subclass that does what `LawhWindow` does (`setFrame:display:animate:` records the target and returns)
  and logs `setFrame:display:`, `windowDidResize` and `windowDidMove` with times, then sends each path through
  `[NSApp sendAction:to:from:]`. AppKit's selectors for the Window menu's Fill and Center are `_zoomFill:` and
  `_zoomCenter:` (with `_zoomLeft:`, `_zoomTopLeft:`… for the tiling items, all private). Run on a window never
  ordered in (`tmp/zoom-probe/hidden.txt`; `with-screen.sh --watching` refused: the screen was locked):

  | Path | `setFrame:display:animate:` | Other frame change |
  |---|---|---|
  | `zoom:` | called, animate YES | none |
  | `performZoom:` | called, animate YES | none |
  | `_zoomFill:` | not called | none (handled, no frame change at all) |
  | `_zoomCenter:` | not called | none (handled, no frame change at all) |

  So zoom (the green button, a title-bar double click, Window ▸ Zoom) goes through the hook, and `step` plays it with
  a `resize` per pass as above. Fill and Center did nothing to a window on no screen, so this run cannot tell whether
  they use the hook or a private path; no fix made. Still to check, on a session where a window may show: the probe
  with `PROBE_SHOW=1` (ordered in off every screen, alpha 0, never active) for Fill and Center; if either moves the frame with no
  `setFrame:display:animate:`, play it from `windowDidResize` (or a `_zoomFill:`/`_zoomCenter:` override on
  `LawhWindow` that computes the frame and calls the hook).
- **Frame**: `Platform.windowFrame()` is the content area in screen points, top-left origin, y down, from the top-left
  of the main display (`NSScreen.screens[0]`); `setWindowFrame(rect)` and `PlatformOptions.origin` (at open) take the
  same, kept on the visible frame of the screen showing most of it (shrunk to fit), so a frame saved on a gone display
  comes back. Watching mode takes the size only. Headless: `window-frame <x> <y> <w> <h>`; `windowFrame` gives the
  last one set.
- **Appearance**: `setAppearance(.system|.light|.dark)` sets `NSApp.appearance` (title bar, menus, alerts follow);
  the effective look is read at the next wakes and a change comes as the existing `settings` event. Headless:
  `appearance <look>`.
- **Attention**: `notify(title, body)`: a bundled app posts through NSUserNotificationCenter
  (UNUserNotificationCenter's authorization takes an Objective-C block, which Bayān cannot make yet); a bare binary
  has no notification center, so it runs AppleScript's `display notification` (shown under Script Editor).
  `requestAttention()` is one informational Dock bounce; `setBadge(label)` the Dock tile's badge ("" clears).
  Headless: `notify <title>|<body>`, `attention`, `badge <label>`.
- **Modes**: `setFloating(on, allSpaces)` sets the floating level (and `CanJoinAllSpaces`); `setOpacity(a)` the
  window's `alphaValue`. Headless: `floating on|off[ all-spaces]`, `opacity <a>`.
- **Materials**: `setMaterials(areas)` keeps one `NSVisualEffectView` per area in the window's frame view, just under
  the content view; `clearRect(rect)` empties the frame there so it shows. `showsMaterials()` is false for a snapshot
  and outside macOS. Headless: `material <name> <x> <y> <w> <h>` per area or `material none`, `clear <x> <y> <w> <h>`.
  The names are `PlatformMaterial`'s, each for the part of a window it is for (`sidebar`, `menu`, `sheet`…).
- **Shadows and blur inside the window**: `shadeRect` draws a rounded box's shadow outside the box only; `blurRect`
  blurs and saturates what the frame already holds under a rounded box (Accelerate). Headless: `shadow …`, `blur …`.

## Windows (spec 022, in progress)

`kit.platform.windows` (`src/kit/platform/windows/`) implements the same `IPlatformHost`; `WindowsHost` is its
`NativeHost`. Win32, Direct2D, DirectWrite, WIC, IMM32, OLE and UI Automation are called straight from Bayān, COM
included. An app imports `kit.platform.native`, which picks the host of the OS built for. What holds on Windows only:

| Part | How | File |
|---|---|---|
| Loop | Two fibers on the UI thread: the program's, and a pump that waits, dispatches and runs what blocks (size and move loops, menus, dialogs, drags). So the program draws on while one is open. Idle is a wait with no deadline | `pump.byn` |
| Points | `resize` gives client pixels / scale, unrounded; the scale is the monitor's DPI / 96 (per-monitor, version 2), and a change gives `resize` with `rescale` | `window.byn` |
| Frame | Direct2D in software into a bitmap the host owns, copied to the window with `SetDIBitsToDevice`; no swap chain | `frame.byn`, `host.byn` |
| Text | DirectWrite shaping with font fallback, gray anti-aliasing (decision 024, D3) | `text.byn`, `fonts.byn` |
| Keys | One key message becomes a chord or text; AltGr gives text; a chord on a non-Latin layout has its US name; `cmd-` is never given | `keys.byn` |
| Input methods | IMM32 through a state machine that runs on every OS; no Text Services Framework | `ime.byn` |
| Accessibility | A UI Automation provider per window, answering `WM_GETOBJECT` on the UI thread from a copy of the published tree. The action and text patterns are written but no element hands them out yet (T21, T22) | `ax.byn`, `ax-actions.byn`, `ax-text.byn` |
| Services | Clipboard, menus, drag, dialogs, title bar and Mica, settings, shell, files, images | the file of each name |

Each file splits what Windows said from what it means, so most tests run on every OS. `scripts/windows-check.sh` runs the
suite there over ssh. `scripts/windows-ui-check.sh` runs real windows in a logged-on session;
`scripts/windows/uia-tree.ps1` reads and drives one there as a screen reader does. `--driver` has no Windows transport
(spec 022, out of scope).

## The stand-in transport (until P4)

Lawh runs as a child of the host: Lawh's stdout carries calls, its stdin carries replies and events. Every
exchange is started by Lawh, so replies and events never interleave. One call per line, fields separated by one
space; text is the rest of the line (a single line never holds a newline). Numbers are decimal; points may have a
fraction. Lawh's stderr goes straight to the terminal.

The host runs any program that speaks this protocol: `lawh-bidi-caret --program <path> [-- <program arguments>]`
(Midad's editor runs in it too). `--size WxH` sets the window and snapshot size in points (900x240 when absent),
`--title <text>` the window title. `--snapshot <png> --keys k1,k2,…` (key names as below, or `text:<hex>`) writes the
last frame the program presented before it asked for an event and none was left.

| Lawh writes | Host replies |
|---|---|
| `shape <size> <0\|1> <text>` | `shaped <n>`, then `n` lines `<font> <glyph> <advance> <dx> <dy> <cluster>` |
| `fill <x> <y> <w> <h> <rrggbbaa>` | nothing |
| `draw <font> <rrggbbaa> <n>`, then `n` lines `<glyph> <x> <y>` | nothing |
| `present` | nothing; the host shows everything since the last `present` |
| `next` | one event line: `key <chord>`, `text <hex>`, `resize <w> <h> [rescale]` (`rescale`: same size, new backing scale, so draw everything again), `mouse <down\|up\|move> <x> <y>`, `quit`. Chords as in `nextEvent` above; the stand-in host sends only `left right up down home end` and `cmd-left cmd-right` (⌘← and ⌘→, the row's screen edges; Home and End send `home`/`end`), each also with `shift-`, and `backspace delete cmd-z shift-cmd-z`. `text` is the typed characters as hex UTF-8 (Return is `0a`), so spaces and newlines stay inside one field. IME composition (marked text) is not forwarded yet |

End of stdin is `quit`. The host stops with exit 1 on a line it cannot parse, an unknown font handle, or a
child that exits without `quit`; it exits with the child's status when that is not 0.

Bayān makes this possible: `Io.stdin.read(to:)` waits for input and flushes stdout first. Since 0.5.1 it takes an
`Untrusted` buffer, returns the filled part (`null` at end of input) and `uses suspend`, so every `kit.platform`
call that reads a reply carries `suspend` up to its callers.
