# 007 — Plan
Spec: ./007-spec.md

## Approach

Three parts on macOS, connected by two channels:

- **App side (`kit.platform`):** when launched with `--driver`, a Lawh app does three things.
  - It publishes its node tree to the OS accessibility API.
  - It reads input from the normal AppKit queue, as it does today.
  - It talks to the driver over its own stdin and stdout, the **test channel**. The app reports `idle` and
    frame numbers there, and answers frame snapshots and semantic requests.
- **Driver process (`lawh-driver`):** a Bayān executable that launches the app, reads its accessibility tree with
  the AX client API, and posts real OS input to the app's pid. Test clients talk to it in JSON lines (R13).
- **Bayān test library (`kit.driver`):** locators, actions, retrying assertions and traces, written as one client of
  that protocol. A thin client in another language would wrap the same JSON.

Everything is callback-free, because Bayān 0.5.x has no C callbacks. A probe (`tmp/007/probe/`, Swift, 2026-12-11)
measured the parts that design depends on:

| Question | Result |
|---|---|
| Accessibility tree built only with setters: `NSAccessibilityElement elementWithRole:frame:label:parent:`, `setAccessibilityFrameInParentSpace:`, `setAccessibilityValue:`, `setAccessibilityIdentifier:`, the content view's `setAccessibilityChildren:` | From another process, `AXChildren` of the window lists `AXTextField "Name" value "hello" id name-field` and `AXButton "Save"`, with screen frames |
| Hit test with no override | `AXUIElementCopyElementAtPosition` at the button's centre returns `Save` |
| `CGEventPostToPid` key to an app that never activates (policy prohibited, no key window) | The keyDown arrives in the queue and in the view |
| `CGEventPostToPid` click | mouseDown and mouseUp arrive in `nextEventMatchingMask` with click count 1. `window` is nil and the location is in screen points, so the app maps them to its window |
| A sequence number in `kCGEventSourceUserData` | Survives the trip (41 and 42 posted, 41 and 42 read via `[NSEvent CGEvent]`) |
| Trust | This machine's terminal has Accessibility and post-event access (`AXIsProcessTrusted`, `CGPreflightPostEventAccess` are both true) |

**Idle without polling (R5).** The driver stamps every posted event with an increasing number in
`kCGEventSourceUserData`. Each time the app is about to block for input, it writes `idle <frame> <seq>` on the test
channel. At that moment its AppKit queue is empty, no frame is pending, the input view has nothing to collect, and
the tree is published. `seq` is the last stamp it consumed. A wait therefore ends on the first `idle` whose `seq`
covers the last posted event. This closes the race between the OS input path and the test channel. The driver never
sleeps on a timer; it blocks on the channel read, with the timeout as the only clock.

**Deterministic frames (R7).** Lawh draws every frame into its own bitmap, so `snap <path>` on the channel writes
the last presented frame exactly as drawn. A trace takes one at the `idle` before an action and one at the `idle`
after it.

**Rejected alternatives:**
- Subclassing `NSView` or implementing `NSAccessibility` methods needs callbacks.
- XCTest/XCUITest needs Xcode and a test bundle and is not out of process for Bayān.
- Posting to the HID tap (`CGEventPost`) reaches whichever app is in front, which breaks R9.
- Polling the AX tree is what Appium does and what this spec beats.
- `posix_spawn` needs `char**` arrays that Bayān's FFI cases do not cover. `NSTask` with `NSPipe` uses only the
  message sends `appkit.byn` already makes.

## Tech / dependencies

- **Compiler:** Bayān as pinned (0.5.1 now, 0.5.2 when published). No new Bayān feature is needed: `extern c`,
  `@cName("objc_msgSend")`, `@cLayout` structs and `@link(framework:)` cover everything.
- **Frameworks:** AppKit, ApplicationServices (`AXUIElement*`, `AXValue*`, `AXIsProcessTrusted`), CoreGraphics
  (`CGEventCreateKeyboardEvent`, `CGEventCreateMouseEvent`, `CGEventCreateScrollWheelEvent2`, `CGEventPostToPid`,
  `CGEventSetIntegerValueField`, `CGEventKeyboardSetUnicodeString`, `CGWindowListCopyWindowInfo`), Foundation
  (`NSTask`, `NSPipe`, `NSFileHandle`). Every name is checked against the SDK headers before it is declared, as was
  done for P3.
- **JSON:** use Bayān's standard library JSON if the pinned version ships one; check with the compiler's own docs
  before writing code. If it does not, use a small reader and writer in `kit.driver.json`, covering objects,
  arrays, strings with `\u` escapes, numbers (f64 and i64), booleans and null. It is fuzzed like `kit.css`.
- **Trace viewer:** one HTML file with inline CSS and JS and no network. `tools/driver/gen-viewer.byn` turns
  `src/kit/driver/viewer/viewer.html` into a Bayān string, the same way the other `tools/*/gen-*` scripts work. The
  driver writes the trace JSON and the frames (base64 PNG) into a copy of it.

## Changes by area

- **`src/kit/platform/ax.byn` (new) and `appkit.byn` — R2:**
  - Publishes an `AxTree` (flat: id, parent, role, name, value, test id, frame in window points, enabled,
    focused, selected range) as `NSAccessibilityElement`s under the window's content view. It reuses elements by
    node id, so VoiceOver keeps its place.
  - Posts `NSAccessibilityPostNotification` (value changed, focused element changed, layout changed, selected text
    changed). This is a plain C call with no callback.
  - Runs after every layout in `--driver` mode, and always when VoiceOver is on (`NSWorkspace
    isVoiceOverEnabled`).
  - The roles map through the table under Data / interfaces.
- **`src/kit/ui/node/node.byn` — R2, R3:**
  - A `testId` column next to `names`.
  - A `value` and selected range for `textInput`, supplied by the edit field.
  - `Table.axTree(layout)` builds the `AxTree` from the node table and the layout's boxes.
- **`src/kit/ui/edit/field.byn` — R2:** exposes its text, selection and enabled state to `axTree`.
- **`src/demos/caret/caret.byn` — R2, R11:** the caret demo draws without a node table today. It gains a one-node
  table: window, then a `textInput` named "Text", so the field has an accessibility element and spec 006's rows can
  run against it.
- **`src/kit/platform/options.byn` and `platform.byn` — R1, R5, R7, R9:**
  - `--driver` opens the window as `--ui-script` does: shown, never activated, no open animation, so R9 holds on
    the app side.
  - It turns on the test channel on stdin/stdout. Lines in: `snap <png>`, `set-value <id> <hex>`,
    `set-selection <id> <a> <b>`, `press <id>`, `quit`. Lines out: `ready <pid> <window-number>`,
    `idle <frame> <seq>`, `frame <n>`, `ok`, `err <text>`.
  - `nextEvent` writes `idle` where it would block. It reads the stamp of each event it takes from
    `[NSEvent CGEvent]`. A mouse event with no window is mapped from screen points to the window.
- **`src/kit/driver/` (new library) — R3, R4, R5, R6, R7, R8, R13:**
  - `protocol.byn`: the request and response types, and their JSON form. Every message carries `"v": 1`.
  - `json.byn`: only if the standard library has none.
  - `client.byn`: launches `lawh-driver` with `NSTask`, or runs its handler in-process, and speaks the protocol.
    Both paths go through the JSON strings, so the protocol is the only interface.
  - `locator.byn`: role plus name, text, test id, `inside`, and `nth`. A locator resolves fresh at every action. More
    than one match is an error that lists every match.
  - `actions.byn`: `click`, `dblclick`, `type`, `press`, `fill`, `selectText`, `scroll`, `drag`, `hover`, plus the
    semantic `axPress` and `setValue` (R8 names them).
  - `checks.byn`: actionability per action (table below), all evaluated on the same `idle` frame (L-a). `force`
    keeps only attached and visible.
  - `expect.byn`: `toHaveValue`, `toHaveText`, `toBeEnabled`, `toBeFocused`, `toHaveSelection`, `toHaveCount`,
    `toMatchFrame(golden)`. Each retries on every `idle` until the timeout.
  - `trace.byn`: records per action the locator, the resolved element, the checks with their results, the events
    with their stamps, the before and after frames, the AX tree, and t0/t1/t2 timings. `viewer/` holds the template.
- **`driver/main.byn` (new executable, beside `demo/`) — R1, R8, R9, R13:**
  - The JSON-lines server: `launch`, `tree`, `resolve`, `act`, `wait`, `snap`, `close`.
  - macOS side in `src/kit/driver/mac.byn`:
    - Launches with `NSTask` and `NSPipe`.
    - Reads the tree with `AXUIElementCreateApplication(pid)`, `AXUIElementCopyAttributeValue` and
      `AXUIElementCopyElementAtPosition`.
    - Posts input with `CGEventPostToPid`: keys, `CGEventKeyboardSetUnicodeString` text, mouse with click state and
      window number, and scroll.
  - At start it checks `AXIsProcessTrusted` and `CGPreflightPostEventAccess`. When either is false it fails with
    the System Settings pane to open. It never prompts.
- **`scripts/driver-check-macos.sh` (new) — R10, R11, R12:**
  - Runs every `scripts/ui-check-macos.sh` script through the driver. The event log (`--log-events`) and the final
    frame must equal those of the in-process run (R10).
  - Runs the generated spec 006 mac cases (R11).
  - Prints median and p95 per action, from the action's start to its settled `idle` (R12).
  - Saves the run's pasteboard name and clipboard checksum before and after the run, as ui-check does.
- **`tests/driver-*.test.byn` — unit level, headless:** protocol round-trip and fuzz; locator resolution over
  recorded AX trees (unique, multiple, none, nested); actionability over scripted `idle` sequences (moving frame
  then still, disabled then enabled); expect retry and timeout messages; trace JSON shape. A fake AX/OS layer stands
  in for `mac.byn`, the same way `Platform.fake` stands in for AppKit.
- **`tools/edit/gen-catalogue.byn` — R11:** also writes `tests/driver/edit-mac-cases.json` from the spec 006 rows
  that are reachable in a window.
- **Docs:**
  - `docs/architecture/007-ui-driver.md`: the protocol, the channel, the role table, actionability, and how to
    write a driver test.
  - `004-ui-testing.md` gains a layer 4 row.
  - The comparison table, with the measured R12 numbers, goes in the architecture doc (R12 "published beside").
  - The CHANGELOG gets a line.

## Data / interfaces

**Protocol (v1), one JSON object per line.**

Requests carry `id` and `op`. Responses carry `id`, plus `ok` with a result or `error` with `{code, message}`.

```json
{"v":1,"id":1,"op":"launch","program":"out/demo/lawh-bidi-caret","args":[],"trace":"out/trace/t1.html"}
{"v":1,"id":2,"op":"act","action":"click","locator":{"role":"button","name":"Save"},"options":{"clicks":1,"timeout":5000}}
{"v":1,"id":3,"op":"expect","locator":{"testId":"name"},"assert":"value","equals":"abc","timeout":5000}
{"v":1,"id":2,"ok":{"element":{"role":"button","name":"Save","frame":[20,40,80,30]},"settled":{"frame":12,"seq":7},"ms":{"checks":3.1,"input":0.4,"settle":11.2}}}
{"v":1,"id":2,"error":{"code":"ambiguous","message":"2 matches: button \"Save\" at (20,40), button \"Save\" at (20,90)"}}
```

**Error codes:** `ambiguous`, `notFound`, `notActionable` (names the failed check), `timeout` (names the unmet
condition), `untrusted`, `appExited`, `protocol`.

**Actionability per action (R4).**

| Action | attached | visible | stable | enabled | receives events | editable |
|---|---|---|---|---|---|---|
| click, dblclick, hover, drag | x | x | x | x | x | |
| type, fill | x | x | x | x | x | x |
| press | x | x | x | x | x | |
| scroll | x | x | | | x | |
| axPress, setValue (semantic) | x | | | x | | (setValue) |
| any, with `force` | x | x | | | | |

- **stable:** the same frame at two consecutive `idle`s.
- **receives events:** `AXUIElementCopyElementAtPosition` at the action point returns the element.

**Role mapping.** macOS is built; Windows and Linux are specified only.

| node Role | macOS NSAccessibilityRole | Windows UIA ControlType | AT-SPI role |
|---|---|---|---|
| window | (the NSWindow itself) | Window | frame |
| text | StaticText | Text | label |
| button | Button | Button | push button |
| checkbox | CheckBox | CheckBox | check box |
| radio | RadioButton | RadioButton | radio button |
| toggle | CheckBox (subrole Switch) | Button (Toggle pattern) | toggle button |
| list / listItem | List / Group (subrole) | List / ListItem | list / list item |
| tree / treeItem | Outline / Row | Tree / TreeItem | tree / tree item |
| table / row / cell | Table / Row / Cell | Table / DataItem / Custom | table / table row / table cell |
| textInput | TextField (TextArea when multi-line) | Edit | text (entry) |
| scrollView / scrollBar | ScrollArea / ScrollBar | Pane / ScrollBar | scroll pane / scroll bar |
| menu / menuItem | Menu / MenuItem | Menu / MenuItem | menu / menu item |
| tabList / tab / tabPanel | TabGroup / RadioButton (subrole Tab) / Group | Tab / TabItem / Pane | page tab list / page tab / panel |
| dialog | Group (subrole Dialog) | Window (dialog) | dialog |
| toolbar / statusBar | Toolbar / Group | ToolBar / StatusBar | tool bar / status bar |
| progress / slider | ProgressIndicator / Slider | ProgressBar / Slider | progress bar / slider |
| image / link / separator | Image / Link / Splitter | Image / Hyperlink / Separator | image / link / separator |
| generic | Group | Group | panel |

The Windows and Linux columns are written from those APIs' public role lists. They are checked against the SDK
headers when each backend is built, and are not used by any code in this spec.

## Risks & mitigations

- **Input handling, from outside the process.** The test channel accepts commands only on the stdin of an app
  launched with `--driver`. A normal launch never reads it. `set-value` and `press` are semantic and named as such.
  The driver posts only to the pid it launched (`CGEventPostToPid`), so nothing reaches another app (R9).
- **Permissions.** AX reads and event posting need the Accessibility and post-event grants for the process that
  runs the driver. This terminal has both. Another machine or a CI runner needs them granted by a person. The
  driver says which one is missing and never changes settings itself.
- **Pointer side effects.** The probe did not check whether `CGEventPostToPid` mouse events move the visible cursor
  or change hover in other apps. The first build task measures it. If they do, mouse actions carry the window
  number field and the app ignores real pointer moves in `--driver` mode, as ui-check already does.
- **VoiceOver focus with setter-only elements (acceptance 4).** It is unproven whether VoiceOver follows
  `setAccessibilityFocused:` without an `accessibilityFocusedUIElement` override. The task checks `AXFocusedUIElement`
  of the app element automatically. VoiceOver speech is checked by hand once and recorded. If focus does not follow,
  that criterion waits for Bayān callbacks and is listed as unmet, not dropped.
- **Text input methods.** Keys posted to the pid reach the app's input view the same way the ui-check `press:`
  path does. IME composition through the driver is tested for dead keys only. Full IME driving waits on Midad's
  IME ask.
- **Coordinate flips.** The AX space is top-left on the main screen, and AppKit is bottom-left. One function
  converts between them, tested on two-screen layouts with recorded `NSScreen` frames.
- **Cost of publishing.** Rebuilding the AX elements on every layout could be slow on big trees. The publisher
  diffs by node id and touches only changed attributes. R12's numbers include it.

## Coverage check

| Req | Covered by |
|---|---|
| R1 | driver process, NSTask launch, AX and CGEventPostToPid only, test channel limited to `--driver` |
| R2 | `ax.byn`, `node.byn` `axTree`, field values, caret demo node |
| R3 | `locator.byn`, `ambiguous` error |
| R4 | `checks.byn`, actionability table, `force` |
| R5 | `idle <frame> <seq>` with event stamps, timeouts naming the condition |
| R6 | `expect.byn` retrying per `idle` |
| R7 | `trace.byn`, `snap`, viewer template, local file only |
| R8 | `mac.byn` posting through the OS path; semantic actions named |
| R9 | `CGEventPostToPid` to the launched pid; app never activates |
| R10 | `driver-check-macos.sh` against ui-check scripts, same event log and frame |
| R11 | generated `edit-mac-cases.json` run against the caret demo |
| R12 | timings in every response; median and p95 in driver-check and the architecture doc |
| R13 | `protocol.byn` v1, Bayān client goes through the JSON |

Law candidates L-a and L-b: L-a is proven on `checks.byn` with scripted `idle` sequences, and L-b on `axTree`
against the node table after random edits (the `laws-edit` pattern). Both need enactment by the user first.

No requirement is uncovered. Acceptance 4 (VoiceOver) is conditional on the focus risk above.

## Review amendments (neon-think2, 2026-12-11)

An outside design review (`tmp/007/neon-plan-review.out`). Each point was checked; the outcome is below.

| Point | Outcome | Change |
|---|---|---|
| AX focus ignores `setAccessibilityFocused:` on child elements | **Confirmed** by probe: `AXFocusedUIElement` returned the window. `NSAccessibilityElement` is not an `NSResponder` | The window's input view (a real `NSTextView` and first responder, `004-ui-testing.md`) stands in for the focused node: `setAccessibilityRole:`, label, value, frame and selected range copied from it. Probe: `AXFocusedUIElement` then returned that view, label "Text", value "typed here". The node's own element is left out of the children while focused, so it is not listed twice. Acceptance 4 no longer waits on callbacks |
| AX hit test uses child order, not Lawh's paint order | Plausible | Children are published front to back in hit-test order, and nodes that take no pointer events are left out. `receives events` also asks the app (`hit <x> <y>` on the channel, Lawh's own `Layout.hitTest`) and requires both to name the element |
| Element moves between the last check and the post | Plausible | Right before posting, the driver re-reads the element's AX frame. If it differs from the checked frame, the action restarts its checks on the next `idle` (L018) |
| Idle reported before a scheduled timer runs | Partly: Lawh registers no NSTimers or run-loop sources, since it has no callbacks | `idle` also requires that Lawh has no scheduled wake of its own (caret blink, animation deadline) earlier than the next `idle` would be reported. A blink-only wake is reported as `idle` with `blink` so the driver does not wait on it |
| AX reads may lag the `idle` line | Not adopted: AX requests are answered on the app's main thread while it waits in `nextEventMatchingMask`, which happens after the setters run, so a read after `idle` sees the published tree. The T3 tests check this by reading right after each `idle` over 1000 edits |
| Modifier state and key repeat | Plausible | Every posted key and mouse event carries its modifier flags (already true of `drive()` since the scroll work). Repeats set `kCGKeyboardEventAutorepeat`. No action relies on `flagsChanged` state |
| Scroll phases and momentum | Plausible | `scroll` gains optional `phase` and `momentum` fields, set through the scroll-phase CGEvent fields (names checked against the SDK in T6) |
| Window move makes frames stale | Refuted: frames are set in parent space (`setAccessibilityFrameInParentSpace:`), and AppKit converts them to screen space at read time | none |
| IME through a non-activated app | Partly: dead keys and ⌥ letters already compose through the input view in a never-activated window (ui-check `press:`) | T6 repeats the dead-key cases through `CGEventPostToPid`. Text that needs a candidate window goes through `set-value`, named as semantic |
| Protocol needs a v2 too soon | Plausible | v1 gains: `hello` with `backend` and `capabilities`; `expect` takes a tagged `matcher` `{type, expected, mode}`; a locator is resolved as filter (role, name, text, testId), then `inside`, then `nth`, in that order, written in the protocol doc; `snap` and the trace can return base64 inline (`"inline": true`), so a client needs no shared disk |
