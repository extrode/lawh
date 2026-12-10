# 001 — The platform boundary (`kit.platform`)

Status: in force from 2026-12-10. This is the contract Bayān FFI must cover for Lawh to drop the Swift host
(coordination board line lawh → bayan FFI).

## Rule

Lawh reaches the OS through one module, `kit.platform` (`src/kit/platform/`). Nothing else in Lawh talks to a
host, a pipe or (later) a C function. The host executes; Lawh decides. Lawh owns BiDi runs and visual order, line
breaks, caret and selection mapping (from the cluster offsets `shapeRun` returns) and layout. The host owns a
window, a surface, input events, and CoreText shaping and glyph drawing. No layout, text or widget logic lives in
the host.

The macOS host today is `demo/bidi-caret/macos/main.swift`, a **temporary stand-in** until Bayān FFI can emit
these calls. With FFI, `kit.platform` calls CoreText and AppKit itself, with the same five calls below. Callers do not
change.

## The calls

| Call | In | Out | C-level surface FFI must cover |
|---|---|---|---|
| `shapeRun(text, size, rtl)` | UTF-8 bytes of one directional run, point size, direction | glyphs in visual (left-to-right) order: font handle, glyph id, advance, offset from the pen (`dx`, `dy` up), cluster byte offset into `text` | `CFAttributedStringCreate`, `CTTypesetterCreateWithAttributedStringAndOptions` (`kCTTypesetterOptionForcedEmbeddingLevel`), `CTTypesetterCreateLine`, `CTLineGetGlyphRuns`, `CTRunGetGlyphCount`, `CTRunGetGlyphs`, `CTRunGetAdvances`, `CTRunGetStringIndices`, `CTRunGetAttributes` (font), `CTRunGetPositions`, `CTFontCreateUIFontForLanguage` or `CTFontCreateWithName`. CoreText gives UTF-16 indices: the stand-in host maps them to UTF-8 bytes today; under FFI `kit.platform` does, with `Utf16Map.byteOffsets` |
| `drawGlyphs(font, glyphs, positions, color)` | font handle from `shapeRun`, glyph ids, points (top-left origin, y down), RGBA | — | `CTFontDrawGlyphs`, `CGContextSetRGBFillColor`, `CGContextSetTextMatrix`; `CGGlyph` and `CGPoint` arrays across the boundary |
| `fillRect(x, y, w, h, color)` | points, RGBA | — | `CGContextFillRect`, `CGContextSetRGBFillColor` |
| `present()` | — | — | `NSView setNeedsDisplay:` / `CALayer` contents, or blit of a `CGBitmapContext` |
| `nextEvent()` | — | `key <name>`, `text <hex UTF-8>`, `resize w h`, `mouse down\|up\|move x y`, `quit` | `NSApplication nextEventMatchingMask:…`, `NSEvent keyCode`/`modifierFlags`/`characters`/`locationInWindow`, `interpretKeyEvents:` + `insertText:` for typed text, window resize notification; `objc_msgSend` under several typed signatures |

What that asks of Bayān FFI (board line items (1)–(5), plus this):

1. `@link` frameworks: CoreText, CoreGraphics, CoreFoundation, AppKit.
2. `c_double` (`CGFloat`) and `c_float`.
3. `@cLayout` structs by value: `CGPoint`, `CGSize`, `CGRect`, `CGAffineTransform`.
4. `objc_msgSend` under several typed signatures (AppKit window, view, event).
5. Opaque handles: `CTFontRef`, `CTLineRef`, `CTRunRef`, `CGContextRef`, `CFStringRef`, `NSWindow*`.
6. **New:** CoreText calls by value and by out-array (`CTRunGetGlyphs(run, range, CGGlyph*)`), and arrays of
   `u16` glyphs, `CGPoint`, `CGSize` and `CFIndex` passed across the boundary in both directions.

## The stand-in transport (until FFI)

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
| `next` | one event line: `key <name>`, `text <hex>`, `resize <w> <h>`, `mouse <down\|up\|move> <x> <y>`, `quit`. Key names: `left right up down home end row-left row-right` (⌘← and ⌘→ send `row-left`/`row-right`, the row's screen edges; Home and End send `home`/`end`), each also `shift-<name>`, `backspace delete undo redo`. `text` is the typed characters as hex UTF-8 (Return is `0a`), so spaces and newlines stay inside one field. IME composition (marked text) is not forwarded yet |

End of stdin is `quit`. The host stops with exit 1 on a line it cannot parse, an unknown font handle, or a
child that exits without `quit`; it exits with the child's status when that is not 0.

Bayān makes this possible: `Io.stdin.read(to:)` waits for input and flushes stdout first. Since 0.5.1 it takes an
`Untrusted` buffer, returns the filled part (`null` at end of input) and `uses suspend`, so every `kit.platform`
call that reads a reply carries `suspend` up to its callers.
