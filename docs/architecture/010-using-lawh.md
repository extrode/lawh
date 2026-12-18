# 010 — Using Lawh from another package

How an app outside this repo (Midad first) builds on Lawh. The worked example is `demo/hello/`, which is built the
same way an outside app is; `scripts/demo-check.sh` builds it and diffs its fake-host run with
`testdata/demo/hello.txt`, so this page cannot drift from what compiles.

## The dependency

Lawh is a `.lib` package named `local/lawh`. An app names it in `deps` with a path relative to its own `package.byn`
(Bayān 0.5.5 or later, spec §19.2):

```csharp
deps: [Dep { name: "local/lawh", path: "../lawh" }],
```

`rev: "<tag or full sha>"` pins the checkout; the build then refuses a Lawh tree at another commit. Pin a release
tag (`rev: "v0.1.0"`) unless you need a dev commit. Lawh's `tests/` and `*.test.byn` are never compiled into the app.

Lawh builds against one Bayān (see `scripts/install-bayan.sh`, currently 0.5.6). An app on an older Bayān cannot use
it: 0.5.5 refuses the name-before-type local forms (BYN1043), so run `bayan format --input-forms <dir>` over `src` and
`tests` once when moving up.

## Imports

Every Lawh module is imported under the prefix `lawh`: inside Lawh the module is `kit.ui.control`, outside it is
`lawh.kit.ui.control`. `public` is the only barrier. The modules an app uses:

| Import | Gives |
|---|---|
| `lawh.kit.platform` | `Platform`, `PlatformEvent`, `PlatformOptions` (the `--size`, `--title`, `--ui-script`, `--snapshot` flags) |
| `lawh.kit.platform.macos` | `NativePlatform.open(ref options)`: the AppKit window |
| `lawh.kit.ui.control` | `Ui`: controls (`button`, `textField`, `textArea`, `list`, `scrollView`, `splitView`, `overlay`, …), `handle`, `frame` |
| `lawh.kit.ui.node` | `NodeId`, the handle every control call returns |
| `lawh.kit.ui.access` | `Access.key(node)`: the `source` a control event carries |
| `lawh.kit.ui.render.contract` | `GlyphSource.synthetic()` for `Ui.makeDefault` |
| `lawh.kit.locale` | `Text` (`Text.verbatim(s)` or a catalog message), `Catalogs`, locale switching |
| `lawh.kit.ui.run` | `UiLoop` (budget and hang watchdog, 009), tasks off the UI thread |
| `lawh.kit.ui.testkit` | `UiTest.fake(script, at: w, by: h)`: a scripted fake platform for tests |
| `lawh.kit.ui.text`, `lawh.kit.ui.edit` | Text shaping, BiDi and editing commands without the control layer (what Midad uses today) |

## The loop

An app owns its loop. One turn: take an event, give it to `ui.handle`, act on the `control` events it posts, draw.

```csharp
var ui = Ui.makeDefault(by: GlyphSource.synthetic())
let field = ui.textField(Text.verbatim("Name"), to: ui.root, text: "world")
var loop = UiLoop.make()
while true {
    loop.endTurn()
    let e = loop.next(ref p, busy: false)
    break if e.kind == .quit
    let _ = ui.handle(e, to: ref p)
    if e.kind == .control && e.key == "submit" && e.source == Access.key(field) {
        // ui.text(field) is what the field holds
    }
    loop.frame()
    ui.frame(to: ref p)
}
loop.flush(ref p)
```

Control events (`press`, `change`, `submit`, …) are posted to the same queue as OS events, so they come back through
`next` on a later turn. Work that waits on the OS or grows with the data goes to a task (`kit.ui.run`), never into the
loop (009, laws L031 to L033).

## Documents: title, edited mark, unsaved changes, files

A document app (Midad) uses five `Platform` calls. Each one is recorded as a call. Each answer arrives later as an
event, so the loop never waits on the user:

| Call | Shows | Answer |
|---|---|---|
| `p.setTitle("notes.txt — Midad")` | The window's title | — |
| `p.setEdited(on: true)` | The dot in the close button (unsaved changes) | — |
| `p.wantCloseRequests(on: true)` | Close and quit ask first | `closeRequest`, `quitRequest` events |
| `p.alert(message, as: detail, for: [save, dontSave, cancel])` | An alert with those buttons (first is the default; "Cancel" also takes Escape) | One `alertReply`, `x` the button index |
| `p.chooseFile(save: false)` / `p.chooseFile(save: true, as: "Untitled.txt")` | The system open or save panel | One `fileChosen`, `text` the path, "" when cancelled |

The close flow: on `closeRequest` with unsaved changes, call `alert`. On `alertReply` 0 save, then `closeWindow`; on 1
call `closeWindow` at once; on 2 do nothing. The button words come from the app's catalog, in the user's language.

On macOS the alert and the panels run app-modal (`runModal`; a sheet needs an Objective-C block, which Bayān cannot
make yet). While one is open the window does not redraw, and the hang watchdog waits. A driven window
(`--ui-script`) shows neither. A fake, scripted or driven run gives the answers from its script: `alert:<n>`,
`file:<hex path>` and `file:cancel`, or the event lines `alert-reply <n>`, `file-chosen <hex>` and `file-chosen`.

## Drawing once per batch

An app that draws after every event falls behind on a drag or a fast scroll, because the OS queues many moves between
two frames. Handle the event, mark the view dirty, and draw only when `p.hasQueued()` is false. Fake and scripted runs
report their script lines as not queued, so per-event frames and goldens stay as they were.

## Lists

`ui.list(to:, by:)` rows come from `IRows` through `uiFrame`. A list posts control events from its node: `select`
(`x` the focused row, `y` the anchor) and `open` (`x` the row): Return on the focused row, or a double click
(`clicks` 2, no Shift) on a row. Return no longer reaches the app as a key while a row is focused; with none focused it
still does. The app drives a list with `ui.focusRow(list, at:)` (focuses the list, selects the row, scrolls the least
that shows it; the focused row's node is the focused one in the accessibility tree), `ui.scrollRows(list, to:)` and
the getters `activeRow(list)`, `topRow(list)`, `scrollOffset(list)`. The setters post nothing and hold the scroll to
the range of the last layout, so call them after the frame that sized the list.

## Testing an app

Write `run(ref Platform p)` once and give it either `NativePlatform.open` or `UiTest.fake("tab,end,text:21,…", …)`.
The fake prints every platform call (`shape`, `rrect`, glyph runs, `present`), so a test diffs those against a golden.
Script words are listed in the panic of a bad one; plain Return is `text:0a`, not a key chord.
`closeRequest` and `quitRequest` have no script word; give `Platform.fake(["close-request", …])` the event lines.

## Known gaps

- `Conventions.running()` is `.mac` on every OS (no `comptime if Target.os` in Lawh yet).
- The only native backend is macOS; elsewhere use the fake platform.
- A build of an app shows Lawh's BYN5014 grammar warnings (words such as `overlay`, `ring`, `dialog`); they are
  warnings in Lawh's own files and do not fail the build.

## Moving Midad from the vendored copy

Midad copies five Lawh modules into `src/kit/` with `scripts/vendor-lawh.sh`. To use the path dependency instead,
tried on a scratch copy of Midad dev on 2026-12-16 with Bayān 0.5.5:

1. `bayan format --input-forms src` and `… tests` (BYN1043 on 0.5.5).
2. Delete `src/kit/` and `scripts/vendor-lawh.sh`.
3. Rewrite `import kit.` to `import lawh.kit.` in `src/` and `tests/`.
4. Add the `deps` line above.

`src/app/main.byn` then builds and 363 of 364 tests pass. The one failure, "window fuzz: 200 seeds of 300 events",
goes over 0.5.5's default 4 GB test memory limit. It fails the same way with the vendored copy, so the cause is the
new limit, not the dependency. It needs `memoryLimit` in Midad's `package.byn` or a smaller test.
