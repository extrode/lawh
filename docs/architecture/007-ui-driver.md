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
