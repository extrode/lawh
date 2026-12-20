# 010 — Display scale, resize and redraw
Status: draft
Created: 2026-12-11

## Problem

A Lawh window must look right on whatever display it is on, and stay right while the user drags its edge, moves it to
another screen, or changes the screen's settings. Today it does so only in the simple cases. The macOS back end reads
the display scale and tracks a change of it, but only by polling. During a live resize it shows a stretched copy of
the last frame until the drag ends. The demo presenter starts at scale 1.0. The native checks run at 2x only. There
is no Windows or Linux back end, so nothing is decided there for fractional scales (125 %, 150 %, 175 %, Wayland
fractional-scale-v1, X11 Xft.dpi). This spec states what must hold on every OS, and the tests that prove it.

### Today

All lines are on branch `feat/007-ui-driver`.

- `src/kit/platform/appkit.byn`, header comment (line 5): "Until Bayān has callbacks there is no redraw during a
  live resize and no IME composition." Frames are drawn into a CGBitmapContext and set as the layer contents (lines
  3-5); events come from a polling `nextEventMatchingMask:` loop. While a drag is in progress the program is not
  called, so the layer shows the last frame stretched to the new window size until the drag ends. I read the comment
  and the loop; I did not run a drag to see the stretch.
- Scale is read from `backingScaleFactor` of the window at open (line 572) and of the main screen for a hidden host
  (line 587). `backingScale()` (line 967) reads it again from the window.
- `resize` (line 595) takes a size in points and makes a bitmap of `size * scale` pixels, at least 1 x 1, with the
  context scaled so that user space is points, origin top left, y down.
- `step()` (lines 797-810) runs once per `next` call. First it compares `backingScale()` with the stored scale. If it
  differs it stores the new scale, rebuilds the bitmap and returns a `resize` event with the size last told to the
  program. Then it compares the content size with the size last told and, if it differs, rebuilds the bitmap and
  returns a `resize` event. A scale change is thus noticed only when `next` runs, and the program gets a `resize`,
  not a distinct scale event.
- `poll()` (line 983) waits for an event up to 0.1 s (line 989). A scale or size change during an idle wait is seen
  after at most that interval, plus the time of the current frame.
- `src/kit/ui/present/present.byn` (line 24): `HostPresenter.make(f64 scale = 1.0)`. Its `scale` is "device pixels per
  point: the display list is in device pixels, the platform in points" (line 12). `src/demos/window/window.byn`
  (line 38) calls `HostPresenter.make()` with no argument, so the demo presenter is at 1.0 until something sets it.
  The renderer's display list is therefore in device pixels while the platform is in points; layout and
  `PlatformMeasurer.make(f64 scale = 1.0)` (`shape.byn` line 72) each carry their own scale, default 1.0. I did not
  trace where the demo sets them from the platform scale.
- `scripts/ui-check-macos.sh` (lines 12-14): the goldens are "at the main display's backing scale (2x when
  written)". On a display of another scale the sizes differ and the check fails with a size message. There is no 1x
  run and no scripted scale change. It has a `resize:` script step (script lines 45 and 58; the step is parsed at `appkit.byn` line 865) that sets a size, not a drag.

## Goals

- A window keeps correct size, sharpness and content when it moves between displays of different scale, when the
  scale or resolution changes, and when a display is connected or removed.
- Fractional scales work on every OS, and the policy for snapping to device pixels is written down and tested.
- A resize by drag redraws each frame at the new size. No stretched frame is shown.
- A hidden, minimized or covered window does no drawing work. An exposed one redraws what it needs.
- The app learns of a scale change through an event and can lay out again.
- Layout is in logical units, rasterising is in device pixels, and rects, carets, underlines and glyph origins snap
  to device pixels, so that text at 1x is crisp.

## Non-goals

- Windows and Linux back ends. They do not exist; their rules and checks are specified here and run when those
  back ends land (as in specs 007 and 008).
- Per-display colour profiles, HDR and refresh-rate matching.
- Animated transitions between scales or sizes.
- Zoom of content (pinch, browser-style zoom). This is a different feature from display scale.

## User stories

- As a person with a laptop and an external monitor, I want to drag a window from one to the other and see it sharp
  on both, so that I do not need to restart the app.
- As a person resizing a window, I want the content to follow my drag, so that I can judge the layout as I go.
- As an app author (Midad), I want an event when the scale changes and the layout in logical units, so that I write
  no per-display code.
- As a Lawh maintainer, I want the checks to run at 1x and 2x and to script a scale change and a live resize, so that
  these cases cannot regress.

## Requirements

Terms. A logical unit is a point on macOS and a device-independent pixel elsewhere. Scale is device pixels per
logical unit. Device pixel size of a window is logical size times scale, rounded by the policy of R9.

- R1 Move between displays. When a window moves so that its backing scale changes (2x Retina to 1x external and
  back, and any mixed setup of three or more displays), the back end rebuilds its bitmap or surface at the new
  pixel size, the app is told, and the next frame is drawn at the new scale. The window keeps its logical size. No
  frame is drawn at the old scale after the app has been told of the new one.
- R2 Settings change. A change of the scale or resolution of the display holding the window, made in system settings
  while the window is open, is handled as R1. The window is not left larger than the screen or off it.
- R3 Connect and disconnect. When a display is connected or removed, and a window is rehomed to another display, the
  window follows R1 if the scale differs and keeps a visible position. No crash on the last display being removed
  and added again (sleep and wake included).
- R4 Fractional scales. Scales that are not whole numbers are supported: Windows 125, 150 and 175 % (and 100, 200,
  300 %); Wayland fractional-scale-v1 (scale in 1/120 units) and the integer preferred buffer scale where the
  protocol is absent; X11 from Xft.dpi (dpi / 96) or GDK_SCALE, with the order of preference stated in the back end.
  The scale is kept as a float in the app and never rounded to an integer.
- R5 Live resize. While the user drags a window edge, the app receives a size change for each step the OS delivers,
  draws a frame at the new size, and presents it before the next step. The frame shown is never the last frame
  stretched. If the app cannot finish a frame in time, the OS may show the last complete frame at its own size,
  clipped or padded, but never scaled. A brief clipped frame (top-left gravity, no stretch) is acceptable; the back
  end never blocks the drag to finish a frame.
- R6 Other size changes. Programmatic resize, zoom or maximize, fullscreen enter and exit, and tiling (macOS tiling,
  Windows snap, Wayland and X11 tiled or maximized states) each give a size change and a redraw at the new size.
  A fullscreen exit returns to the logical size before entry unless the OS decides otherwise.
- R6a Animated size changes (added 2026-12-20, asked by Dalil). When the OS animates a frame change (zoom, macOS
  Window ▸ Fill and Center, tiling), the program lays out and presents at each animation step, the content moving
  with the frame, never shown at the old size and then jumping. The window frame can be read and set in top-left
  screen points (`Platform.windowFrame`, `setWindowFrame`, `PlatformOptions.origin`), kept on a visible screen.
- R7 Minimize, restore, occlusion and expose. A minimized or fully covered window draws nothing and runs no
  per-frame work (no timers that redraw, no animation steps); a window that is shown again, or exposed in part,
  redraws once, and only the exposed part if the OS reports it. Zero frames are presented while hidden.
- R8 Scale-changed event. The platform boundary gives the app a distinct event with the new scale and the logical
  size, separate from `resize`, never a fake resize: moving a window between displays changes the scale with no
  size change. The platform also passes the scale on automatically, on the event and into the presenter and the
  measurer, so an app that ignores the event still gets a correct frame, since the back end redraws. Tests may set
  the scale by hand. No demo hard-codes a scale.
- R9 Units and snapping. Layout is computed in logical units. The display list is in device pixels. Before
  rasterising, rect edges, border and underline strokes, caret rects and glyph origins are converted to device
  pixels by one stated rule, so that at 1x a one-unit stroke is one device pixel wide and sharp text stems are not
  smeared over two pixels. At whole scales the conversion is exact. At fractional scales edges are snapped, not
  sizes, so adjacent items still touch, and a stroke is at least one device pixel. The same policy holds for rects,
  strokes, carets and underlines. A glyph baseline (y) is always snapped to a device pixel; glyph x is snapped at 1x
  only. This changes the goldens.
- R10 macOS. Scale change is detected by `NSWindowDidChangeBackingPropertiesNotification` and by the view's
  `viewDidChangeBackingProperties`, not by polling alone. Live resize is drawn from the view's `drawRect:` callback
  (or the layer delegate equivalent) during the drag. Both need Bayān callbacks (see Dependencies). Until then the
  polling path in `step()` stays as the fallback.
- R11 Windows. The process is per-monitor DPI aware v2. `WM_DPICHANGED` is handled by moving the window to the
  suggested rect it supplies, then rebuilding the surface. `WM_SIZE` gives the size change, and `WM_PAINT` the
  redraw, including during the modal size loop.
- R12 Linux. On Wayland the back end uses the `wl_surface` preferred buffer scale, or `fractional-scale-v1` with
  `wp_viewporter` where offered, and `xdg_surface` and `xdg_toplevel` configure events for size and state (maximized,
  fullscreen, tiled, activated), acknowledging each configure before the frame it describes. On X11 it uses
  `ConfigureNotify` for size and `Expose` for redraw, and reads the scale as in R4.

## Acceptance criteria

- R1, R2, R3: on macOS with one display, a scripted scale change (the test changes the back end's scale as the OS
  would, through the same code path) produces exactly one scale event, a bitmap whose pixel size is logical size
  times the new scale, and a frame at that size, before the next input event is handled. A manual check on a Retina
  plus external setup is recorded for the first run and after any change to this path.
- R2: a scripted resolution change of the display holding the window (the test changes the screen size the back end
  reads, through the same code path) leaves the window frame inside the visible screen frame, with a frame drawn at
  the new size.
- R3: a scripted display removal and re-add (the test replaces the back end's screen list) rehomes the window to a
  screen that contains at least part of its title bar, draws one frame at that screen's scale, and does not crash
  when the last screen is removed and added again. A sleep and wake cycle is a recorded manual check on the first
  run and after any change to this path.
- R4: a headless test feeds scales 1.0, 1.25, 1.5, 1.75, 2.0 and 3.0 and checks the pixel size, the snapped rects,
  and that no scale is rounded to an integer.
- R5: a scripted live resize of N steps (for example 20 from 900 x 560 to 500 x 560) yields N size events, N
  presented frames, and for each frame the bitmap size equals the step size times the scale. A comparison of each
  frame to a fresh frame at that size shows no difference, which also shows that no frame is a stretched earlier
  one. This test fails today (no frames during a drag) and is marked as expected to fail until the callback backend
  lands.
- R6: scripted programmatic resize, maximize, and fullscreen enter and exit each give one size event and a frame at
  the new size; fullscreen exit restores the earlier logical size. Tiling is scripted by setting the window to the
  half-screen and quarter-screen frames the OS tiler would give (and the tiled state on Wayland), and gives one size
  event and a frame at that size; a recorded manual check with the real tiler runs on the first run.
- R7: while the window is minimized or covered, a counter of presented frames and of timer wakes stays at zero over
  a 2 s idle. After restore it rises by exactly one frame. For a partial expose, a scripted expose of one rect
  redraws a frame whose damage equals that rect (after snapping), and a scripted expose of an empty rect presents
  no frame.
- R8: the event carries the new scale and the logical size; a test with a program that ignores the event still
  compares equal to a golden at the new scale.
- R9: headless tests with no window check that at 1.0 a 1-unit rect and a 1-unit stroke are one device pixel and land
  on a pixel boundary; that carets and underlines do the same; that glyph origins follow the policy of R9 (baseline always snapped, x snapped at 1x only); and that the same layout at 1.0 and 2.0 gives rects whose device values at 2.0 are exactly twice those at 1.0
  for whole-unit input.
- Native runs: `scripts/ui-check-macos.sh` runs each case at 1x and 2x. The goldens are made with the scale forced
  to 1.0 (a flag that sets the scale on the hidden host), so that a 1x display no longer fails with a size message.
  One run on a real 1x display is recorded when one is available.
- R10, R11, R12: not run until those back ends land. For R10 after callbacks, the live resize test above passes
  without the expected-fail mark. For R11 and R12 the same scripted tests (scale change, live resize, hidden window)
  run on Windows and Linux, with the same counts.

## Law candidates

- For every window, logical size times scale equals the pixel size of the bitmap or surface of the frame that is
  presented, within the rounding of R9 (from R1, R5).
- No frame is presented after the app has been told of a scale change that was drawn at the old scale (from R1).
- Layout output does not depend on the scale: the same input gives the same logical rects at every scale (from R9).
- A hidden window presents zero frames (from R7).

## Dependencies

- Live resize redraw (R5) and the notifications of R10 need Bayān callbacks: the callback backend of docs/plans P6.
  The bayan dev probe at 18105cdc84 passed. I did not find P6 in `docs/plans` on this branch; the reference is as
  given in the task and needs confirming.
- The Windows and Linux back ends do not exist. R11 and R12 are specification only.
- The macOS back end and its UI driver are on branch `feat/007-ui-driver`. This spec assumes that branch is merged.

## Decisions (owner, 2026-12-11)

The owner went with where Claude and Neon agree.

1. **Snapping at fractional scales.** Snap edges, not sizes, so adjacent items still touch; the minimum stroke is
   1 device pixel. The first draft's options (a) and (b) described the same thing; (c), fractional geometry blended
   by the rasteriser, is rejected. Applies to rects, strokes, carets and underlines (R9).
2. **Glyph positions.** The baseline (y) is always snapped to a device pixel; x is snapped at 1x only. This changes
   the goldens (R9).
3. **Scale event.** A separate scale-changed event, not a fake `resize`, because moving a window between displays
   changes the scale with no size change (R8).
4. **Who owns the scale.** The platform passes it on automatically, on the event and into the presenter and the
   measurer, because the spec promises that an app that ignores scale still draws correctly. Tests can set it by
   hand. The demo window hard-codes 1.0 today and must stop (R8).
5. **Goldens at 1x.** Goldens with the scale forced to 1.0, plus one recorded run on a real 1x display when one is
   available (native runs).
6. **Resize while the frame is late.** A brief clipped frame during resize (top-left gravity, no stretch) is
   acceptable; the drag is never blocked (R5).
