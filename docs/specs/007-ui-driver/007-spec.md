# 007 — Out-of-process UI driver
Status: draft
Created: 2026-12-11

## Problem

A Lawh app developer cannot test their app the way a user uses it without third-party software. Lawh's own UI
tests (`docs/architecture/004-ui-testing.md`) drive a demo from inside its process or post events to its own
queue: they prove the kit, not an app as shipped. The OS accessibility tree, which screen readers and test drivers
read, does not see Lawh windows at all yet. Existing drivers each fall short for this:

| Tool | What it does best | Where it falls short for Lawh |
|---|---|---|
| Playwright (the one to beat) | Locators by role/text, actionability checks before every action, retrying assertions, trace viewer | Browser only |
| Appium mac2 / XCUITest | Native macOS through XCTest's accessibility layer | Misses elements Accessibility Inspector shows (appium-mac2-driver #325); one session at a time; waits are polling |
| WinAppDriver / Appium windows | Windows UI Automation over WebDriver | Unmaintained, deprecated, Windows 10 only |
| FlaUI, pywinauto, dogtail | One OS's accessibility API as a library | One OS each; no actionability model; dogtail cannot inject input on Wayland |
| Detox, Espresso, Compose test | Gray-box: wait for the app to be idle | In-process or app-framework specific; Detox misses native timers and animations |
| Maestro | Readable flows, built-in waits | Mobile only, companion-app failures |

Source: `tmp/007/landscape.out` (survey, 2026-12-11); several rows rest on search summaries.

The gap: no tool combines Playwright's model (find by meaning, act only when actionable, assert with retries,
trace every step) with native accessibility on desktop and the gray-box knowledge of when the app is idle.

## Goals

- A test drives a running Lawh app from another process, through the OS accessibility API and real OS input
  events, as a user and a screen reader would reach it.
- It matches Playwright on locators, actionability, retrying assertions and traces, and beats it on three
  measured axes: no waiting by polling (the app says when it is idle), deterministic frames (every action's
  before/after frame is the exact frame the app drew), and one script running headless and native unchanged.
- Lawh windows become visible to screen readers as a side effect, with roles, names, values and frames.

## Non-goals

- Web content, browsers, mobile.
- Driving apps other than Lawh beyond what plain accessibility gives (they get locators and actions, no idle
  signal or frame trace).
- A visual record of user sessions for analytics.
- Native Windows and Linux in this spec's first delivery; their accessibility mappings are specified so the
  model does not change when they land.
- A recorder (codegen).

## User stories

- As a Lawh app developer, I want to write `click(role: button, name: "Save")` and have it wait until the button
  can be clicked, so that my test does not sleep or poll.
- As a developer whose test failed in CI, I want a trace of every step with the frame before and after and the
  accessibility tree at that moment, so that I can see why without rerunning.
- As a VoiceOver user, I want a Lawh app's controls announced with their role, name and value.
- As a Lawh maintainer, I want spec 006's editing behaviours re-checked through the real OS path, out of process.

## Requirements

- R1 The test runs in a process separate from the app. It reaches the app only through the OS accessibility API
  and OS input events (plus the idle and frame channel of R5 and R7, which the app offers only when launched for
  testing).
- R2 A Lawh window exposes its node tree to the OS accessibility API: each node's role, name, value, enabled and
  focused states, selected text range for text fields, and its frame in screen coordinates. The tree updates when
  the node tree changes.
- R3 Locators find elements by role and accessible name, by text, by test id, and by nesting inside another
  locator. A locator is resolved again at every action; when it matches more than one element the action fails
  and names the matches.
- R4 Before an action the element must be: attached, visible, stable (same frame on two consecutive frames),
  enabled, receiving events (a hit test at the action point returns it), and for typing, editable. Each action has
  a documented check set; a `force` option skips the non-essential checks.
- R5 Waiting ends on the app's report that it is idle (input queue empty, no animation or pending frame), not on a
  poll interval. Every wait has a timeout whose failure message names the unmet condition.
- R6 Assertions retry until they hold or time out, re-reading the tree after each idle report.
- R7 A trace records, per action: the locator, the element it resolved to, the checks run, the input events
  posted, the frame before and after, the accessibility tree, and timings. Traces open in a local viewer; nothing
  is uploaded.
- R8 Input goes through the OS input path (keys, text, clicks with click counts, drags, scroll, modifiers), so
  the app's key tables, input methods and click counting are exercised. A semantic action (accessibility press,
  set value) exists but is named as such.
- R9 Driver input never reaches another app, and the user's own typing never reaches the app under test.
- R13 The driver speaks a documented, versioned JSON protocol; the Bayān library is one client of it.
- R10 A script in the format the headless UI tests use runs through the driver with the same results.
- R11 Every spec 006 macOS row reachable in a window has a driver test.
- R12 Per-action overhead is measured and reported (median and p95 from action start to settled frame) on the
  demo apps, and published beside the comparison table.

## Acceptance criteria

- Given the caret demo running, when a driver test locates the text field by role and types "abc", then the
  field's accessible value ends in "abc" and the trace holds the before and after frames of each key.
- Given a button that becomes enabled after an animation, when the test clicks it, then the click is posted on
  the first frame after the animation ends, with no sleep in the test.
- Given a locator that matches two buttons, when the test clicks it, then the action fails naming both.
- Given VoiceOver on, when focus moves to a Lawh text field, then VoiceOver announces its role and value.
- Given the user typing in another app during a driver run, then no key reaches the app under test and no driver
  input reaches the other app.

## Law candidates

- L-a: For every action, the input events are posted only after every check of its set has held on the same frame.
- L-b: For every node in a Lawh window's tree, the accessibility element's role, name, value and frame equal the
  node's (after coordinate conversion), after any sequence of tree changes.

## Decisions (user, 2026-12-11)

- Test API: a Bayān library, plus a language-neutral protocol (JSON over stdio or a socket) that thin clients in
  other languages can wrap.
- The recorder (record a session, emit a test) is a later spec.
- macOS is built now; the Windows UI Automation and AT-SPI mappings are specified, built when those native
  backends exist.
- The trace viewer is one self-contained static HTML file per trace, opened offline.

## Open questions
