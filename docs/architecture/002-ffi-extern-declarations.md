# 002 — The `extern c` declarations Lawh needs for its five platform calls

Status: draft, 2026-12-10. Written against Bayān `chore/worker-ffi-023` at 31f8daa70c (parse of `extern c` and
`unsafe because`, `cstr`, decisions Q1–Q10 in bayan `docs/handoffs/2026-12-09-ccc-023-ffi.md`) and spec §18.

This is the acceptance test for Bayān FFI run 2. Run 2 is done for Lawh when the declarations below check, emit,
link and run as written, or when each one Bayān cannot take has an agreed replacement written into this file.
`docs/architecture/001-platform-boundary.md` says *what* the five calls do; this file says *which C symbols* they
reach and *how they are declared in Bayān*. When FFI lands, `src/kit/platform/` gains a macOS backend built on
these and the Swift host (`demo/bidi-caret/macos/main.swift`) is deleted.

Target: macOS 14+ on arm64 (LP64). x86_64 differs only where marked (`objc_msgSend_stret`).

## Shape of the replacement (no callbacks)

Q4 leaves callbacks out of run 2. A first window does not need them:

- **Surface.** One `CGBitmapContext` over a pixel buffer. `fillRect` and `drawGlyphs` draw into it. `present` makes a
  `CGImage` from it and sets it as the content view layer's `contents`. Nothing subclasses `NSView`.
- **Events.** `nextEvent` polls `-[NSApplication nextEventMatchingMask:untilDate:inMode:dequeue:]`, forwards each
  event with `sendEvent:`, and maps key/mouse events to `PlatformEvent`. Resize: compare the content view's frame
  after each event. Close: `isVisible` turns false. ⌘Q: mapped to `quit` in Lawh.
- **Text input.** Committed characters come from `-[NSEvent characters]`. IME composition needs
  `NSTextInputClient`, a callback interface; it waits for callbacks (Q4).
- **Shaping.** As the stand-in host does today: `CTTypesetter` with a forced embedding level, then `CTLine` →
  `CTRun`s, then the four `CTRunGet…` out-array calls. The UTF-16 → UTF-8 cluster mapping moves into `kit.platform`
  (`s.utf16`, spec §3.2).

## Items beyond (1)–(6)

Found while writing the declarations; each is used below. (1)–(6) are on the coordination board line lawh → bayan FFI.

| # | Need | Why | Conservative option, if Bayān prefers |
|---|---|---|---|
| 7 | Rename attribute: `@cName("objc_msgSend")` on an extern function | Q6 makes the declared name the C symbol, so `objc_msgSend` can have one signature. AppKit needs ~14 (below). This is item (4) with a spelling | Function-pointer cast (also (4)); or one C shim file compiled with `build.addCSource`, which reintroduces a non-Bayān layer |
| 8 | Extern constants: `extern c { readonly CFString* kCTFontAttributeName }` | `kCTTypesetterOptionForcedEmbeddingLevel`, `kCFTypeDictionaryKeyCallBacks`/`ValueCallBacks`, `NSDefaultRunLoopMode` are globals, and Q6 rejects variables in the block | Without them: wrap each run in U+202D/U+202E … U+202C instead of the forced-level option, and create attribute keys at run time (`"NSFont"`, `"kCFRunLoopDefaultMode"`), which relies on undocumented values |
| 9 | A pointer from a span inside `unsafe because`: `span.pointer` (`readonly T*`), `mutableSpan().pointer` (`T*`); and the address of a local (`&level` for `CFNumberCreate`) | Every array in (6) is a Bayān `List` on the Lawh side | Address of a local can be a one-element `List` plus `.pointer` |
| 10 | `size_t`: `c_size` (OQ10 omits it) or a ruling that `c_ulong` is `size_t` on the targets | `CGBitmapContextCreate`, `CTFontDrawGlyphs` count | `c_ulong` on macOS, with a note that it is wrong on Win64 |
| 11 | `bool` in extern signatures as C `_Bool` (ObjC `BOOL` on arm64); `f64`/`f32` as `double`/`float` | `setWantsLayer:`, `isVisible`, `dequeue:`; every `CGFloat`. The parse case `f64 sqrt(f64 x)` already assumes `f64` | `c_uchar` for `BOOL` (x86_64 `BOOL` is `signed char`); `c_double` from item (2) |
| 12 | Extern names exempt from the naming and grammar checks (BYN5014 and casing) | `CTFontDrawGlyphs`, `objc_getClass`, `sel_registerName` are C symbols | None; a rename attribute (7) would let the Bayān-side name follow Bayān rules |

## Declarations

Spelling follows the parse case `tests/cases/parse/extern-c.byn`: type-first signatures, opaque `struct Name` with no
body, `out T*` for a C `T**`, `@link` on the block. Framework links are spelled `@link(framework: "…")` on
the `extern c` block (owner's answer to Bayān Q5, 2026-12-10; Bayān records it when FFI lands).

### Structs passed by value (item 3)

```csharp
@cLayout struct CGPoint { f64 x  f64 y }
@cLayout struct CGSize { f64 width  f64 height }
@cLayout struct CGRect { CGPoint origin  CGSize size }
@cLayout struct CGAffineTransform { f64 a  f64 b  f64 c  f64 d  f64 tx  f64 ty }
@cLayout struct CFRange { c_long location  c_long length }
```

### CoreFoundation

```csharp
@link(framework: "CoreFoundation")
extern c {
    struct CFType          // any CFTypeRef
    struct CFString
    struct CFAttributedString
    struct CFDictionary
    struct CFArray
    struct CFNumber
    struct CFAllocator

    readonly CFType* kCFTypeDictionaryKeyCallBacks     // item 8; address taken, never read
    readonly CFType* kCFTypeDictionaryValueCallBacks

    CFString* CFStringCreateWithBytes(CFAllocator* alloc, readonly u8* bytes, c_long length, u32 encoding, bool external)
    CFAttributedString* CFAttributedStringCreate(CFAllocator* alloc, CFString* text, CFDictionary* attributes)
    CFDictionary* CFDictionaryCreate(CFAllocator* alloc, readonly CFType** keys, readonly CFType** values, c_long count,
                                     readonly CFType* keyCallBacks, readonly CFType* valueCallBacks)
    CFType* CFDictionaryGetValue(CFDictionary* dict, readonly CFType* key)
    CFNumber* CFNumberCreate(CFAllocator* alloc, c_long type, readonly c_void* value)   // type 3 = kCFNumberSInt32Type
    c_long CFArrayGetCount(CFArray* array)
    CFType* CFArrayGetValueAtIndex(CFArray* array, c_long index)
    bool CFEqual(CFType* a, CFType* b)
    void CFRelease(CFType* value)
}
```

`encoding` 0x08000100 is `kCFStringEncodingUTF8`. Item (5) is all of the opaque handles above: each `struct` is
Bayān-side only and crosses the boundary as a pointer. Passing a `CFString*` where `CFType*` is declared needs either
a pointer cast in `unsafe` (`bitcast<CFType*>(s)`, T4.4) or one more signature per type; the cast is assumed.

### CoreText (items 6, 8)

```csharp
@link(framework: "CoreText")
extern c {
    struct CTFont
    struct CTTypesetter
    struct CTLine
    struct CTRun

    readonly CFString* kCTFontAttributeName
    readonly CFString* kCTTypesetterOptionForcedEmbeddingLevel

    CTFont* CTFontCreateUIFontForLanguage(u32 uiType, f64 size, CFString* language)   // uiType 2 = kCTFontUIFontSystem
    CTTypesetter* CTTypesetterCreateWithAttributedStringAndOptions(CFAttributedString* text, CFDictionary* options)
    CTLine* CTTypesetterCreateLine(CTTypesetter* typesetter, CFRange range)
    CFArray* CTLineGetGlyphRuns(CTLine* line)
    c_long CTRunGetGlyphCount(CTRun* run)
    CFDictionary* CTRunGetAttributes(CTRun* run)
    void CTRunGetGlyphs(CTRun* run, CFRange range, u16* buffer)
    void CTRunGetAdvances(CTRun* run, CFRange range, CGSize* buffer)
    void CTRunGetPositions(CTRun* run, CFRange range, CGPoint* buffer)
    void CTRunGetStringIndices(CTRun* run, CFRange range, c_long* buffer)
    void CTFontDrawGlyphs(CTFont* font, readonly u16* glyphs, readonly CGPoint* positions, c_ulong count, CGContext* context)
}
```

The four `CTRunGet…` calls fill Bayān memory: `List<u16>`, `List<CGSize>`, `List<CGPoint>`, `List<c_long>` sized to
the glyph count, passed as `list.mutableSpan().pointer` (item 9). `CTFontDrawGlyphs` reads two lists the same way.

### CoreGraphics

```csharp
@link(framework: "CoreGraphics")
extern c {
    struct CGContext
    struct CGColorSpace
    struct CGImage

    CGColorSpace* CGColorSpaceCreateDeviceRGB()
    CGContext* CGBitmapContextCreate(c_void* data, c_ulong width, c_ulong height, c_ulong bitsPerComponent,
                                     c_ulong bytesPerRow, CGColorSpace* space, u32 bitmapInfo)   // data null: CG owns it
    CGImage* CGBitmapContextCreateImage(CGContext* context)
    void CGContextSetRGBFillColor(CGContext* context, f64 red, f64 green, f64 blue, f64 alpha)
    void CGContextFillRect(CGContext* context, CGRect rect)
    void CGContextClearRect(CGContext* context, CGRect rect)
    void CGContextTranslateCTM(CGContext* context, f64 tx, f64 ty)
    void CGContextScaleCTM(CGContext* context, f64 sx, f64 sy)
    void CGContextSetTextMatrix(CGContext* context, CGAffineTransform matrix)
    void CGContextRelease(CGContext* context)
    void CGImageRelease(CGImage* image)
    void CGColorSpaceRelease(CGColorSpace* space)
}
```

`bitmapInfo` = `kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little` (2 | 8192). The context is flipped once
(`TranslateCTM(0, h)`, `ScaleCTM(1, -1)`) so `kit.platform` coordinates stay y-down; the text matrix is
`(1, 0, 0, -1, 0, 0)` and glyph y is negated, as the stand-in host does.

### Objective-C runtime and AppKit (items 1, 4/7, 11)

```csharp
@link(framework: "AppKit")
@link(framework: "QuartzCore")
@link("objc")
extern c {
    struct ObjcObject       // id
    struct ObjcClass        // Class
    struct ObjcSelector     // SEL

    ObjcClass* objc_getClass(cstr name)
    ObjcSelector* sel_registerName(cstr name)

    readonly ObjcObject* NSDefaultRunLoopMode   // item 8 (an NSString*)

    // One C symbol, one Bayān name per signature (item 7).
    @cName("objc_msgSend") ObjcObject* msgSend(ObjcObject* receiver, ObjcSelector* op)
    @cName("objc_msgSend") void msgSendVoid(ObjcObject* receiver, ObjcSelector* op)
    @cName("objc_msgSend") void msgSendObject(ObjcObject* receiver, ObjcSelector* op, ObjcObject* argument)
    @cName("objc_msgSend") void msgSendBool(ObjcObject* receiver, ObjcSelector* op, bool argument)
    @cName("objc_msgSend") bool msgSendPolicy(ObjcObject* receiver, ObjcSelector* op, c_long policy)
    @cName("objc_msgSend") ObjcObject* msgSendInitWindow(ObjcObject* receiver, ObjcSelector* op, CGRect contentRect,
                                                         c_ulong styleMask, c_ulong backing, bool defer)
    @cName("objc_msgSend") ObjcObject* msgSendNextEvent(ObjcObject* receiver, ObjcSelector* op, c_ulong mask,
                                                        ObjcObject* untilDate, ObjcObject* inMode, bool dequeue)
    @cName("objc_msgSend") c_ulong msgSendULong(ObjcObject* receiver, ObjcSelector* op)     // type, modifierFlags
    @cName("objc_msgSend") c_ushort msgSendUShort(ObjcObject* receiver, ObjcSelector* op)   // keyCode
    @cName("objc_msgSend") bool msgSendGetBool(ObjcObject* receiver, ObjcSelector* op)      // isVisible
    @cName("objc_msgSend") f64 msgSendF64(ObjcObject* receiver, ObjcSelector* op)           // backingScaleFactor
    @cName("objc_msgSend") CGPoint msgSendPoint(ObjcObject* receiver, ObjcSelector* op)     // locationInWindow
    @cName("objc_msgSend") CGRect msgSendRect(ObjcObject* receiver, ObjcSelector* op)       // frame; x86_64: objc_msgSend_stret
    @cName("objc_msgSend") cstr msgSendCString(ObjcObject* receiver, ObjcSelector* op)      // UTF8String
}
```

Selectors used: `sharedApplication`, `setActivationPolicy:`, `finishLaunching`, `activateIgnoringOtherApps:`,
`alloc`, `initWithContentRect:styleMask:backing:defer:`, `makeKeyAndOrderFront:`, `setTitle:`, `contentView`,
`setWantsLayer:`, `layer`, `setContents:`, `frame`, `isVisible`, `backingScaleFactor`, `distantFuture`/`distantPast`
(on `NSDate`), `nextEventMatchingMask:untilDate:inMode:dequeue:`, `sendEvent:`, `type`, `keyCode`, `modifierFlags`,
`characters`, `UTF8String`, `locationInWindow`. A `CFString*` passes as an `ObjcObject*` (toll-free bridging)
through the same cast as the CF types.

## How the five calls use them

| `kit.platform` call | C reached |
|---|---|
| `shapeRun(text, at: size, rtl:)` | `CFStringCreateWithBytes`, `CTFontCreateUIFontForLanguage`, `CFDictionaryCreate` ×2, `CFNumberCreate`, `CFAttributedStringCreate`, `CTTypesetterCreateWithAttributedStringAndOptions`, `CTTypesetterCreateLine`, `CTLineGetGlyphRuns`, `CFArrayGet…`, `CTRunGetGlyphCount`/`Attributes`/`Glyphs`/`Advances`/`Positions`/`StringIndices`, `CFDictionaryGetValue`, `CFEqual` (font dedupe), `CFRelease` |
| `drawGlyphs(glyphs, from: font, at: points, as: color)` | `CGContextSetRGBFillColor`, `CGContextSetTextMatrix`, `CTFontDrawGlyphs` |
| `fillRect(rect, as: color)` | `CGContextSetRGBFillColor`, `CGContextFillRect` |
| `present()` | `CGBitmapContextCreateImage`, `msgSendObject(layer, setContents:)`, `CGImageRelease` |
| `nextEvent()` | `msgSendNextEvent`, `msgSendObject(app, sendEvent:)`, `msgSendULong`/`UShort`/`Point`/`CString`, `msgSendRect` + `msgSendGetBool` for resize and close; on resize a new `CGBitmapContextCreate` |

Window setup (once, in `Platform.macos()`): `objc_getClass`, `sel_registerName`, `msgSend`, `msgSendPolicy`,
`msgSendInitWindow`, `msgSendBool(view, setWantsLayer:)`, `CGColorSpaceCreateDeviceRGB`, `CGBitmapContextCreate`.

## Acceptance, in order

1. `bayan check` accepts every block above, with the item (7)–(12) answers applied. Each rejection is either fixed
   in Bayān or replaced here with the agreed form.
2. The emitted C compiles and links with `-framework CoreFoundation -framework CoreText -framework CoreGraphics
   -framework AppKit -framework QuartzCore -lobjc`.
3. A run case shapes `"abc"` (3 glyphs, clusters 0 1 2) and `"مرحبا"` right to left (clusters descending), the same
   numbers the stand-in host prints with `lawh-bidi-caret --shape 20 1 مرحبا` (`scripts/host-check.sh`).
4. Lawh side: `Platform.macos()` passes `tests/platform.test.byn`'s contract tests, and `scripts/demo-macos.sh`
   opens the BiDi caret window with no Swift.
