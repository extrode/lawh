# 003 — FFI window probe: a window with no Swift and no callbacks

Probed 2026-12-10 on Bayān boomerang `fix/023-ffi-b2` f63bce8dcd (built from source, not yet on Bayān dev). This
is the starting point for P3 (`kit.platform` over FFI).

## What it shows

A Bayān program alone can:

- open an `NSWindow`;
- draw boxes and CoreText glyphs into a `CGBitmapContext`;
- hand the image to the content view as `layer.contents`;
- run its own polling `nextEventMatchingMask:untilDate:inMode:dequeue:` loop.

The window showed the text on screen, and the loop dispatched 6 events in 3 s. **No C callback is needed**, so P3
does not wait for Bayān callbacks (task 5).

What works on this FFI:

| Need | Form |
|---|---|
| Frameworks | `@link(framework: "AppKit")` on the `extern c` block |
| Typed `objc_msgSend` | several `@cName("objc_msgSend")` prototypes |
| Messages with no result | `void`-returning prototypes (a dropped value is BYN3201, and `_ =` is not a discard) |
| Structs | `@cLayout` structs (`NSRect`, `CGPoint`) by value |
| Arrays into C | `list.span.pointer` (`readonly T*`) |
| Arrays out of C | `list.mutableSpan().pointer` (`T*`, `var` only) |

## Gaps, each with its workaround

| Gap | Code | Workaround |
|---|---|---|
| No pointer `==` | BYN2208 | Declare a nullable return (`nextEvent` is nil on timeout) as `u64`, test `!= 0`, then `bitcast<c_void*>` it |
| `T*?` cannot cross the boundary | BYN2881 | Same `u64` workaround |
| `~` is refused on `c_ulong` | BYN2883 | Declare the mask parameter `u64` |
| An all-ones literal does not fit `c_ulong` | BYN2203 | Same `u64` parameter |
| `@exportC` parameters cannot be pointers | BYN1067 | None yet |
| `@exportC` parameters get naming checks | BYN5004/5006 | None yet |
| A keyword can't be a parameter name (`defer`, `context`) | — | Rename the parameter |

**Owner decision, 2026-12-10, part of the round that lands FFI:**

- `T*?` and `cstr?` may appear in extern signatures and `@cLayout` fields. C NULL arrives as `null` (`??`, `is null`).
- Same-type pointers compare with `==`.
- A NULL arriving in a plain `T*` traps in every build mode.

Checked on boomerang `fix/023-ffi-b2` cf261f5e39 (probe 6, `tmp/ffiprobe6/`):

- The window loop runs with `c_void*? sendNext(…)` and `if let`.
- `objc_getClass` of a missing class `is null`.
- Pointer `==` gives `true` for the same class and `false` for different ones.
- A plain `c_void*` receiving NULL panics, exit 134: ``panic: `objc_getClass` returned C NULL into `c_void*`; declare it `c_void*?` ``.
- Not in that sha yet: `@cLayout` `T*?` fields and `T*? == null`. Use `is null` until then.

On boomerang `land/ffi-1211` b0ae67a368, the tree that lands on Bayān dev (probe 7, `tmp/ffiprobe7/`):

- Everything above still holds.
- A `@cLayout` field `cstr? item` takes `null` and reads `is null`.
- A `c_void*?` field is still BYN1067. This was reported to Bayān.
- `p == null` is refused (BYN2027); the form is `is null`.

When P3 starts on that FFI:

- Replace the `u64` + `bitcast` workaround with `T*?`.
- Declare every C call that can return NULL with a `?` (`objc_getClass`, `nextEventMatchingMask:`, `CGBitmapContextCreate`, `CTFontCreateWithName`…). Check the declarations in `002-ffi-extern-declarations.md` against this rule, or they trap.

Live resize redraws only after the drag ends, because AppKit runs its own loop while the user drags the window
edge. A `drawRect:` IMP (`void (*)(id, SEL, NSRect)`, main thread, no per-view state) fixes that once Bayān
callbacks land. That request is on the board.

## P3 result (2026-12-11)

`kit.platform` has a native backend built on this probe (`src/kit/platform/appkit.byn`, plan
`docs/plans/2026-12-11-004-ffi-platform.md`), built with Bayān land/ffi-1211 b0ae67a368. Both demos open a window
with no Swift process; a window closed with its close button quits, and a resize to 1200x400 keeps running.
Pointers stay `i64` handles in Lawh's structs, because pointer types are allowed only in extern declarations;
calls that can return NULL are declared `T*?`. Extern constants (`kCTFontAttributeName`,
`kCTTypesetterOptionForcedEmbeddingLevel`, `kCGColorSpaceSRGB`) are read from inside the extern block.

`scripts/native-check.sh` measured against the Swift host: 9 shaping cases equal to 4 decimal places. Snapshots
match once the Swift one is converted to sRGB: bidi-caret has 6926 pixels over 3/255 (max 27) and window 12534
(max 16), all within 2 px of a glyph edge. The bitmap is sRGB because a DeviceRGB bitmap differed by up to 13/255
in flat fills.

## Source

Build it with the FFI compiler (`tmp/bayan-ffi-bin/bayan-stage1 build <file> -o <out>`).

```bayan
// Lawh FFI probe 5: a window whose layer shows a CGImage drawn by Bayān, driven by a Bayān event loop.
@cLayout
struct NSRect {
    f64 x
    f64 y
    f64 w
    f64 h
}

@cLayout
struct CGPoint {
    f64 x
    f64 y
}

@link(framework: "AppKit")
extern c {
    c_void* objc_getClass(cstr name)
    c_void* sel_registerName(cstr name)
    c_void* CGColorSpaceCreateDeviceRGB()
    c_void* CGBitmapContextCreate(c_void* data, c_size width, c_size height, c_size bits, c_size row, c_void* space, c_uint info)
    c_void* CGBitmapContextCreateImage(c_void* ctx)
    void CGContextSetRGBFillColor(c_void* ctx, c_double r, c_double g, c_double b, c_double a)
    void CGContextFillRect(c_void* ctx, NSRect rect)
    c_void* CFStringCreateWithCString(c_void* alloc, cstr s, c_uint encoding)
    c_void* CTFontCreateWithName(c_void* name, c_double size, c_void* matrix)
    bool CTFontGetGlyphsForCharacters(c_void* font, readonly u16* chars, u16* glyphs, c_long count)
    void CTFontDrawGlyphs(c_void* font, readonly u16* glyphs, readonly CGPoint* positions, c_size count, c_void* ctx)
    @cName("objc_msgSend") c_void* sendInit(c_void* receiver, c_void* selector, NSRect rect, c_ulong style, c_ulong backing, bool lazily)
    @cName("objc_msgSend") c_void* sendLong(c_void* receiver, c_void* selector, c_long n)
    @cName("objc_msgSend") c_void* sendBool(c_void* receiver, c_void* selector, bool flag)
    @cName("objc_msgSend") c_void* sendDouble(c_void* receiver, c_void* selector, c_double d)
    @cName("objc_msgSend") u64 sendNext(c_void* receiver, c_void* selector, u64 mask, c_void* date, c_void* mode, bool dequeue)
    @cName("objc_msgSend") c_long sendForLong(c_void* receiver, c_void* selector)
    @cName("objc_msgSend") void call0(c_void* receiver, c_void* selector)
    @cName("objc_msgSend") void callLong(c_void* receiver, c_void* selector, c_long n)
    @cName("objc_msgSend") void callBool(c_void* receiver, c_void* selector, bool flag)
    @cName("objc_msgSend") void callObj(c_void* receiver, c_void* selector, c_void* obj)
    @cName("objc_msgSend") c_void* send0(c_void* receiver, c_void* selector)
    @cName("objc_msgSend") c_void* sendObj(c_void* receiver, c_void* selector, c_void* obj)
    @cName("objc_msgSend") c_void* sendUlongObj(c_void* receiver, c_void* selector, c_ulong n, c_void* obj)
    @cName("objc_msgSend") c_void* sendStr(c_void* receiver, c_void* selector, cstr s)
    @cName("objc_msgSend") bool sendObjBool(c_void* receiver, c_void* selector, c_void* obj, bool flag)
}

unsafe because "CoreGraphics and CoreText get live objects and buffers sized by count" {
    let nothing = bitcast<c_void*>(i64(0))
    let ctx = CGBitmapContextCreate(nothing, c_size(320), c_size(200), c_size(8), c_size(0), CGColorSpaceCreateDeviceRGB(), c_uint(1))
    CGContextSetRGBFillColor(ctx, r: c_double(0.14), g: c_double(0.25), b: c_double(0.35), a: c_double(1.0))
    CGContextFillRect(ctx, rect: NSRect { x: 0.0, y: 0.0, w: 320.0, h: 200.0 })
    CGContextSetRGBFillColor(ctx, r: c_double(1.0), g: c_double(0.91), b: c_double(0.66), a: c_double(1.0))
    let name = CFStringCreateWithCString(nothing, c"Helvetica", c_uint(0x08000100))
    let font = CTFontCreateWithName(name, size: c_double(36.0), matrix: nothing)
    var chars = List<u16>()
    for b in "Lawh".bytes { chars.append(u16(b)) }
    var glyphs = List<u16>()
    var points = List<CGPoint>()
    for i in 0..chars.length {
        glyphs.append(0)
        points.append(CGPoint { x: 20.0 + f64(i) * 24.0, y: 80.0 })
    }
    let mapped = CTFontGetGlyphsForCharacters(font, chars: chars.span.pointer, glyphs: glyphs.mutableSpan().pointer, count: c_long(chars.length))
    CTFontDrawGlyphs(font, glyphs: glyphs.span.pointer, positions: points.span.pointer, count: c_size(glyphs.length), ctx: ctx)
    let image = CGBitmapContextCreateImage(ctx)
    let app = send0(objc_getClass(c"NSApplication"), sel_registerName(c"sharedApplication"))
    callLong(app, sel_registerName(c"setActivationPolicy:"), c_long(0))
    call0(app, sel_registerName(c"finishLaunching"))
    let alloc = send0(objc_getClass(c"NSWindow"), sel_registerName(c"alloc"))
    let window = sendInit(alloc, sel_registerName(c"initWithContentRect:styleMask:backing:defer:"), NSRect { x: 200.0, y: 200.0, w: 320.0, h: 200.0 }, style: c_ulong(15), backing: c_ulong(2), lazily: false)
    let view = send0(window, sel_registerName(c"contentView"))
    callBool(view, sel_registerName(c"setWantsLayer:"), flag: true)
    callObj(send0(view, sel_registerName(c"layer")), sel_registerName(c"setContents:"), image)
    callObj(window, sel_registerName(c"makeKeyAndOrderFront:"), nothing)
    callBool(app, sel_registerName(c"activateIgnoringOtherApps:"), flag: true)
    print($"window {i64(sendForLong(window, sel_registerName(c"windowNumber")))}")
    let mode = sendStr(objc_getClass(c"NSString"), sel_registerName(c"stringWithUTF8String:"), c"kCFRunLoopDefaultMode")
    var events = 0
    for tick in 0..60 {
        let until = sendDouble(objc_getClass(c"NSDate"), sel_registerName(c"dateWithTimeIntervalSinceNow:"), c_double(0.05))
        let event = sendNext(app, sel_registerName(c"nextEventMatchingMask:untilDate:inMode:dequeue:"), u64(0xffffffffffffffff), date: until, mode: mode, dequeue: true)
        if event != 0 {
            events += 1
            callObj(app, sel_registerName(c"sendEvent:"), bitcast<c_void*>(event))
        }
    }
    print($"loop done, events {events}")
}
```
