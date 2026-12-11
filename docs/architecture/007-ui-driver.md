# 007 — The UI driver's macOS host

## Posted mouse events and the cursor

Measured 2026-12-11 on macOS 26 (Darwin 25.6.0) by `tmp/007/t6-native` (007 T6): `MacHost` launched the window demo
with `--ui-script wait:4000 --log-events` (never activated), read the cursor with `CGEventGetLocation(CGEventCreate(NULL))`,
then posted through `CGEventPostToPid` to the demo's pid only, from a `kCGEventSourceStatePrivate` source:

| Moment | Cursor (screen points) |
| --- | --- |
| Before any post | 2125.47, 550.39 |
| After a mouse move posted at 1680, 562 (window centre) | 2125.47, 550.39 |
| After a left down and up posted at 1680, 562, and a 3-line scroll there | 2125.47, 550.39 |

A mouse event posted to a pid does not move the visible cursor: the user's pointer stays where it was, so a driver
run does not take the pointer away from the person at the machine. The event still carries its own location; a
posted scroll reached the demo as `event scroll 0 -30 at 200 134`, the content point under 1680, 562.

The posted press and release did not reach the demo's log. An event posted to a pid arrives as an NSEvent with no
window, and `kit.platform`'s `mouseEvent` (appkit.byn) drops a windowless press; only a driven scroll is converted
from screen points. Taking posted presses into the window is a change on the app side, not in the driver.

## Posted text length

CGEvent.h reports a limit of 20 UTF-16 units for `CGEventKeyboardSetUnicodeString`. Measured 2026-12-11 on macOS 26
(Darwin 25.6.0) by `tmp/007-driver-fixes/probe`: `MacHost.postText` posted 40 ASCII units (`a…zA…`, one key-down and one
key-up event) and 20 emoji (40 units) to the window demo, which logged one `event text <hex>` carrying all 40 units
(40 and 80 bytes of UTF-8) each time. Nothing was truncated, so `postText` posts the whole text in one event and does not
chunk. Text longer than 40 units was not measured.

## Protocol v1 input additions (007 T12)

Added to protocol v1 without a version change: a request that leaves out the new fields means what it meant before.
`hello` lists `resize` as a ninth capability.

`act` options (`src/kit/driver/protocol.byn`):

| Field | Value | Absent |
| --- | --- | --- |
| `at` | `[x, y]`, two numbers, points from the top left of the located element's frame (of the window when the locator is the window) | the element's centre |
| `button` | `left`, `right` or `middle` | `left` |
| `clicks` | the click count a `click` posts, as one down and one up carrying it (2 double, 3 triple) | 1 |
| `modifiers` | any of `shift`, `ctrl`, `alt`, `cmd`, on key, click, drag and scroll posts | none |
| `key` | a virtual key code (number), or a name (string) as `Keys.chord` reads it | 0 |

A key name is `[ctrl-][alt-][shift-][cmd-]` prefixes in any order, each at most once, then one key: `left`, `right`,
`up`, `down`, `home`, `end`, `pageup`, `pagedown`, `return`, `tab`, `escape`, `space`, `backspace` (code 51),
`delete` or `forwarddelete` (code 117), or one character of the US/ABC layout (`cmd-z`, `cmd--`). The names are
kit.platform's (`Native.keyName`), so `delete` is forward delete, as in the headless `--keys` scripts. A name's
modifiers are added to `modifiers`. What a character key types follows the layout the user has.

A wrong shape is `badField` naming the field: `at` that is not two numbers, a `button` outside the three, a `key` that is
neither a number nor a name `Keys.chord` reads.

A `drag` posts the down and a dragged move to the halfway point (whole points), then waits for an idle covering it.
Without the wait AppKit merges the queued moves into one and the app sees a single move. On that newest idle the driver
runs the drag's check set again for the resolved element (L018: the tree and the hit test are read on that frame, and
`stable` compares it with the reading before). Only when every check holds does it post the move to the end and the up.
If a check fails, the drag fails as an unmet check before the first post does (`notActionable`, naming the checks) and
posts nothing more. The app has seen the down and no up, so its button stays pressed until the next press or release
it gets. A posted event does not move the user's cursor, so only the app under test is affected.

An `act` answer's `ms` holds the timings: `checks` (locate and actionability), `input` (the posts) and `settle` (to the
idle covering the last post).

`resize` (`width`, `height`, whole points, both required and above 0, else `badField`) sets the app's first window to
that size through AX `AXSize` and answers the next idle. The size is the window's frame, title bar included (32 points on
the demo windows, macOS 26), not the content size: content 640x320 is `resize` 640x352.

`close` asks a launched app to `quit` on its channel, reads its lines until its stdout closes (at most 5 s), then ends
it. With the app started `--driver --log-events`, its `event` lines share stdout with the channel; the driver keeps them
apart and the `close` answer carries them, in order, as `events` (absent when none). The app prints `event` lines
through a buffer that it flushes on `quit`, so the lines come out at the end, and a killed app loses them.
`--driver --log-events` also logs `event tick` and one `event focus in`, which a headless `--keys` run does not log.
`scripts/driver-check-macos.sh` drops those lines before it compares the two logs.
