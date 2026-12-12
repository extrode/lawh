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
| `nextEvent()` | — | `key <name>`, `text <hex UTF-8>`, `resize w h [rescale]`, `mouse down\|up\|move x y`, `quit` | `NSApplication nextEventMatchingMask:…`, `NSEvent keyCode`/`modifierFlags`/`characters`/`locationInWindow`, `interpretKeyEvents:` + `insertText:` for typed text, window resize notification; `objc_msgSend` under several typed signatures |

What that asks of Bayān FFI (board line items (1)–(5), plus this):

1. `@link` frameworks: CoreText, CoreGraphics, CoreFoundation, AppKit.
2. `c_double` (`CGFloat`) and `c_float`.
3. `@cLayout` structs by value: `CGPoint`, `CGSize`, `CGRect`, `CGAffineTransform`.
4. `objc_msgSend` under several typed signatures (AppKit window, view, event).
5. Opaque handles: `CTFontRef`, `CTLineRef`, `CTRunRef`, `CGContextRef`, `CFStringRef`, `NSWindow*`.
6. **New:** CoreText calls by value and by out-array (`CTRunGetGlyphs(run, range, CGGlyph*)`), and arrays of
   `u16` glyphs, `CGPoint`, `CGSize` and `CFIndex` passed across the boundary in both directions.

## The native transport (Bayān FFI)

`src/kit/platform/macos/appkit.byn` declares the AppKit, CoreText, CoreGraphics, CoreFoundation and ImageIO calls
as `extern c` and holds the window in a `NativeHost`, which implements `kit.platform`'s `IPlatformHost`; `Platform`
holds it as an `Owned<dyn IPlatformHost>` and dispatches to it when its backend is `.native`. It sits in its own
module because on Bayān v0.5.2 `@link(os: .macos)` only drops the link flag, so `kit.platform` alone links on
Linux. A demo parses its command line with `PlatformOptions` (`src/kit/platform/options.byn`) and opens the backend
with `NativePlatform.open` (`src/kit/platform/macos/native.byn`): no arguments open a window
(`NativePlatform.window`), `--snapshot <png> --keys k,…` renders off-screen and writes the last frame
(`NativePlatform.snapshot`), `--stdio` uses the stand-in host.

| Call | Native implementation |
|---|---|
| `shapeRun` | The system UI font in an `NSMutableDictionary` of attributes, `kCTTypesetterOptionForcedEmbeddingLevel` 0/1, `CTTypesetterCreateLine`; runs read by their left edge, the pen from the leftmost glyph (an RTL run's trailing space hangs at a negative x), UTF-16 indices mapped with `Utf16Map.byteOffsets`. Font handles index a list of retained fonts, deduplicated with `CFEqual` |
| `fillRect`, `drawGlyphs` | Straight into a `CGBitmapContext` in sRGB at the backing scale, the CTM flipped to y down; glyphs with the text matrix (1, 0, 0, −1) |
| `present` | `CGBitmapContextCreateImage` set as the content view's `layer.contents`; a snapshot counts the frame |
| `nextEvent` | A polling `nextEventMatchingMask:untilDate:inMode:dequeue:` loop. Key presses go through the host's key table (`Native.keyEvent`) and are not passed to AppKit unless they are ⌘ shortcuts Lawh does not use; mouse events in the content area are passed on with y flipped. A content-size change gives `resize`, a closed window `quit` |

Limits, each a line in `work/todo.md`: no IME composition (no `interpretKeyEvents:`), and no redraw during a live
resize (AppKit runs its own loop while the edge is dragged; needs Bayān callbacks). `scripts/native-check.sh`
checks the backend against the stand-in host: equal shaping, and snapshot pixels equal away from glyph edges.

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
| `next` | one event line: `key <name>`, `text <hex>`, `resize <w> <h> [rescale]` (`rescale`: same size, new backing scale, so draw everything again), `mouse <down\|up\|move> <x> <y>`, `quit`. Key names: `left right up down home end row-left row-right` (⌘← and ⌘→ send `row-left`/`row-right`, the row's screen edges; Home and End send `home`/`end`), each also `shift-<name>`, `backspace delete undo redo`. `text` is the typed characters as hex UTF-8 (Return is `0a`), so spaces and newlines stay inside one field. IME composition (marked text) is not forwarded yet |

End of stdin is `quit`. The host stops with exit 1 on a line it cannot parse, an unknown font handle, or a
child that exits without `quit`; it exits with the child's status when that is not 0.

Bayān makes this possible: `Io.stdin.read(to:)` waits for input and flushes stdout first. Since 0.5.1 it takes an
`Untrusted` buffer, returns the filled part (`null` at end of input) and `uses suspend`, so every `kit.platform`
call that reads a reply carries `suspend` up to its callers.
