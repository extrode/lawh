# Responsiveness and tasks

One rule keeps a Lawh window answering: **the UI thread never waits, and never runs work that grows with the data.** Handling an event, changing state, laying out and drawing stay on it. Reading a file, a network call, sorting 100,000 items or anything else slow goes to a task.

## Idle means idle

While nothing happens, `loop.next` waits for the OS and your app uses no CPU. When something changes, only the damaged part of the window is laid out and drawn again. The gallery, with a 100,000-row list and a 1 MB text area, commits a frame in a few milliseconds.

## The time budget

`UiLoop` times every turn: your handler, Lawh's input handling, layout, drawing and the commit. In a development build, a span that uses 12 ms or more of the UI thread's CPU time is reported:

```text
budget mouseDown 18ms handler
```

A UI test that triggers one fails with that line, so a slow handler is caught where it was written, not by a user.

A watchdog thread reports a hang when the loop has been away for 2 seconds, naming the event and the phase it was stuck in. It only reports: it never kills the thread. It stays quiet while a native menu or panel is open, and while a debugger is attached.

## Tasks

A `run.Task<I, O>` is one kind of background work. Its UI side lives on the UI thread; the work runs elsewhere, and its result arrives as a `wake` event:

```swift
import lawh.kit.ui.run

type Search = run.Task<string, string>

// inside run(ref Platform p), after building the window:
var search = Search.make(.replace)
scope {
    spawn run.serve(search.server(), by: findMatches, at: p.waker())
    var loop = UiLoop.make()
    while true {
        loop.endTurn()
        let e = loop.next(ref p, busy: false)
        break if e.kind == .quit
        let _ = ui.handle(e, to: ref p)
        if e.kind == .control && e.key == "change" && e.source == Access.key(query) {
            let _ = search.start(ui.text(query))
        }
        for done in search.take() {
            if let found = done.value { ui.setText(results, to: Text.verbatim(found)) }
        }
        loop.frame()
        ui.frame(to: ref p)
    }
    search.stop()
}
```

`findMatches` is a function `(string, TaskProgress) -> string?` that may suspend; it runs as a fiber, which suits I/O. For CPU-heavy work use `run.serveCompute`, which runs on the compute pool. A null result is a failure.

`take()` never waits, so call it every turn. `progress()` gives the newest progress value the work reported, if it moved.

### Policies

What `start` does while a job is already running:

| Policy | Does | For |
|---|---|---|
| `.replace` | Cancels the running job and starts the new one | A search box |
| `.drop` | Refuses the new one; `start` returns false | A submit button |
| `.queue` | Runs them one after another, in order | Ordered changes |
| `.concurrent` | Runs them side by side | Independent jobs |

Each job gets a generation number. A result from a job that was cancelled or replaced is dropped by `take`, so a slow old search can never overwrite a newer one's results.

### Scopes and closing

A `TaskScope` ties jobs to the life of the app, a window or a view: `TaskScope.make()` for the app, `child()` for a window or view inside it. Closing a scope cancels its jobs, except **critical** ones, such as a save, which run to the end.

`CloseGuard` handles the window closing while a save runs: give it each `closeRequest` and `quitRequest` event, and call `check` after every `take`. The window shows a progress sheet and closes when the save is done.

## The busy indicator

A task that takes long should say so. `ui.bindBusy(node, by: ref look, for: task.status, at: nowMs, to: ref p)` shows a spinner on `node` once the work has run for 300 ms, and hides it when the task stops; quick work never flickers. A busy control still takes presses, so a Cancel button stays reachable.

## Drawing once per batch

During a drag or a fast scroll the OS can queue many events between two frames. Draw only when `p.hasQueued()` is false: handle every queued event, then draw once.

## Saving files

`io.save(to: path, from: bytes, for: cancel)` saves atomically: it writes beside the target, flushes to disk and renames, so a crash never leaves half a file. Run it in a critical task.
