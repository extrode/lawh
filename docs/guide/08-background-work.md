# 8. Background work

While `act` runs, the window can't draw or answer a key. Reading a file, a search through a big folder, a network call:
such work runs beside the window, and its result comes back as one more action.

## The work

Work is a struct with one function. It is given a value, gives one back, and never sees the window:

<!-- quote: samples/08-jobs/src/reading/work.byn -->
```bayan
/// Reads a file of titles, one on each line, off the window's thread: a path in, titles out. The list comes in an `Arc`,
/// so handing it over copies nothing.
struct ReadWork : ITaskWork<string, Arc<List<string>>> {
    public Arc<List<string>>? run(string path, at TaskProgress progress) uses alloc, fs, process {
        let bytes = Io.readFile(path) catch return null
        let text = Utf8.tryDecode(bytes.span) ?? return null
        var titles = List<string>()
        for line in text.lines {
            return null if progress.isCancelled
            titles.append(line.copy()) if line != ""
            progress.report(titles.length)
        }
        return Arc(move titles)
    }
}
```

- Null means “nothing came of it”, and brings no action. When the user should hear about a failure, make it part of the
  result, as `SaveWork` does with its `bool`.
- Long work asks `progress.isCancelled` now and then, and stops.

## Jobs

A `Jobs` starts one kind of work and brings its results. Name the type once: what goes in, what comes out, your actions.

<!-- quote: samples/08-jobs/src/reading/reading.byn -->
```bayan
type ReadJobs = view.Jobs<string, Arc<List<string>>, Act>
type SaveJobs = view.Jobs<SaveInput, bool, Act>
```

<!-- quote: samples/08-jobs/src/reading/reading.byn -->
```bayan
var reads = ReadJobs.make(.drop, at: ref p)
var saves = SaveJobs.make(.queue, at: ref p)
```

The first value says what happens when a job starts while another runs:

| | The new job |
|---|---|
| `.replace` | cancels the old one: a search while typing |
| `.queue` | waits for it |
| `.drop` | is refused, and `start` gives false: a second click on *Load* |
| `.concurrent` | runs beside it |

This counts jobs with the same `key:`. Without a key all jobs of that `Jobs` count as one kind.

## Starting one

<!-- quote: samples/08-jobs/src/reading/reading.byn -->
```bayan
case .load:
    dialog = v.beginDialog(Text.verbatim("Loading"), for: .cancel)
    let _ = v.spinner(Text.verbatim("Loading"))
    progress = v.label(Text.verbatim(""))
    let _ = v.button(Text.verbatim("Cancel"), for: .cancel)
    v.endDialog(dialog)
    let _ = reads.start("books.txt", for: dialog, by: titles => .loaded(titles.share()))
case .cancel:
    v.controls.close(dialog)
    status = "Loading stopped"
```

`for: dialog` ties the job to the dialog. Close it, and the job is canceled and its result never comes. So *Cancel* only
closes the dialog, and there is no late result to guard against. Without `for:` a job belongs to the window.

`by:` makes the action from the result. It can't use other values of `act`, such as an id: put those in what goes in and
comes out.

## Work that must finish

<!-- quote: samples/08-jobs/src/reading/reading.byn -->
```bayan
let _ = saves.start(move input, by: isDone => .saved(isDone), critical: true)
```

A `critical` job goes on when its control is gone. If it was started for a dialog, say who hears of it then, with
`saves.orElse(by: …)` for the window. Under `.replace` it is not canceled by a newer job: the newer one waits for it.

## The loop

<!-- quote: samples/08-jobs/src/reading/reading.byn -->
```bayan
var loop = background.UiLoop.make()
scope {
    spawn background.serveCompute(reads.server(), by: ReadWork {}, at: p.waker())
    spawn background.serveCompute(saves.server(), by: SaveWork {}, at: p.waker())
    while true {
        loop.endTurn()
        let e = loop.next(ref p, busy: reads.count > 0)
        break if e.kind == .quit
        let _ = v.controls.ui.handle(e, to: ref p)
        if let a = v.action(from: e) {
            r.act(ref v, for: a.value, from: ref reads, to: ref saves)
            r.refresh(ref v.controls, by: ref saves)
        }
        while let a = reads.next(ref v.controls) {
            r.act(ref v, for: a, from: ref reads, to: ref saves)
            r.refresh(ref v.controls, by: ref saves)
        }
        // …
        if let done = reads.task.progress() {
            v.controls.setText(r.progress, to: Text.verbatim($"{done} titles"))
        }
        loop.frame()
        v.controls.ui.frame(to: ref p)
    }
    reads.stop()
    saves.stop()
}
```

- `spawn` starts the workers, once, inside a `scope`. The scope ends when they have, so a save that is running when the
  window closes is written. One still waiting in a queue is not: here *Save* is disabled while one runs.
- `reads.next` gives the result of each finished job as an action. Ask after every event, until null: it is also what
  cancels the jobs of closed dialogs.
- `loop.next` takes the place of `p.nextEvent`. With `busy: true` it comes round often enough to show progress.
- `reads.task.progress()` is the newest number the work reported, or null when that hasn't changed.
- `stop` both when the loop ends, or the scope waits for ever.

The module is imported as `background` because its own name, `run`, is also the name of this app's function:

<!-- quote: samples/08-jobs/src/reading/reading.byn -->
```bayan
import lawh.kit.ui.run as background
```

`UiLoop` does one thing more: it times your handlers, for what comes next.

## How long is too long

A handler gets 12 ms, less than one frame of a 60 Hz screen. When one takes longer the app prints a line on the
terminal, such as `budget click 40ms handler`, and a test fails with “over budget”. Before you reach for a job, check
that the work isn't in the wrong place, such as a sort in `refresh`.

A debug build is slower, so a big window may go over there and not in a normal build. `bayan test` builds the normal
kind.

## Testing it

`ui.settle()` waits until no job is under way:

<!-- quote: samples/08-jobs/tests/reading.test.byn -->
```bayan
ui.click(el.button("Load"))
ui.settle()
ui.expect(el.label("4 books"), to: .count(1), now: true)
```

Next: [Text for people](09-text.md)
