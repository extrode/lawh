# 1. A window with one button

By the end you have a window with a button that counts its presses, and a way to run it without opening a window.

## What you need

A Mac, `git`, and Bayān. Put Lawh beside the folder your app will live in, and let its script fetch the Bayān it is
built with:

```console
$ git clone https://github.com/extrode/lawh
$ cd lawh
$ export BAYAN=$(bash scripts/install-bayan.sh)
$ alias bayan="$BAYAN"
$ cd ..
```

Lawh works with one version of Bayān, so use this one even if you have another. The app API of this guide is that of
0.4: until it is released, use the `dev` branch (`git switch dev`).

## The files

```console
$ bayan new reading-list
$ cd reading-list
```

This makes an app that prints a line. Four files matter here; the last one you make yourself:

```text
reading-list/
  package.byn               what the project is and what it needs
  src/app/main.byn          where the program starts
  src/reading/reading.byn   the window: you make this one
  tests/                    tests
```

A folder under `src/` is a *module*, and every `.byn` file in it belongs to it. The window goes in a module of its own,
`reading`, so that tests can run it too.

Delete `tests/app.test.byn`: it tests the line the new app printed.

Now `package.byn`. Two lines differ from what `bayan new` wrote, `capabilities` and `deps`:

<!-- quote: samples/01-first-window/package.byn -->
```bayan
Package {
    name: "local/reading-list",
    version: "0.1.0",
    edition: 2027,
    kind: .app,
    capabilities: [.fs],
    deps: [Dep { name: "local/lawh", path: "../../../.." }],
    dist: Dist {
        targets: [.host],
        mode: .safe,
    },
}
```

- `path` leads from this folder to Lawh. The samples live inside Lawh, hence `../../../..`; yours is `"../lawh"`.
- `capabilities` says what the program may touch. Lawh reads files, so an app that uses it has to allow `.fs`.

## The window

`src/reading/reading.byn`, whole:

<!-- quote: samples/01-first-window/src/reading/reading.byn -->
```bayan
import lawh.kit.locale
import lawh.kit.platform
import lawh.kit.ui.control
import lawh.kit.ui.render.contract
import lawh.kit.ui.view

/// Everything a user can do.
union Act {
    addBook
}

/// Runs the window on `p` until it closes.
public void run(ref Platform p) uses alloc, console, suspend {
    var v = View<Act>.make(Ui.makeDefault(by: GlyphSource.synthetic()))
    var add = v.button(Text.verbatim("Add a book"), for: .addBook)
    var i64 books = 0
    while true {
        v.controls.ui.frame(to: ref p)
        let e = p.nextEvent()
        break if e.kind == .quit
        let _ = v.controls.ui.handle(e, to: ref p)
        if let a = v.action(from: e) {
            switch a.value {
                case .addBook: books += 1
            }
            v.controls.setText(add, to: Text.verbatim($"Books: {books}"))
        }
    }
    print($"Books: {books}")
}
```

From the top:

- `union Act` lists everything a user can do in this window. It has one case now.
- `View` makes the controls and knows what each of them does. `v.button(words, for: .addBook)` makes a button and says
  what a press means. No function is called when it is pressed: the press comes back to you as the value `.addBook`.
- The loop is yours. Each turn draws the window, waits for an event (a key, a click, a resize), and gives it to the kit
  (`handle`), which moves the focus, presses the button and so on. Nothing runs while it waits.
- `v.action(from: e)` says what the user asked for with that event, or null, which it is for most events. `a.value` is
  your `Act`.
- `Text.verbatim("…")` makes a `Text`, the type of everything the kit shows. Chapter 9 says why it isn't a `string`.

## Where it starts

`src/app/main.byn`, which stays the same in every chapter:

<!-- quote: samples/01-first-window/src/app/main.byn -->
```bayan
import lawh.kit.platform
import lawh.kit.platform.macos
import lawh.kit.ui.testkit
import reading

i32 main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    // `--fake-host tab,text:20` runs without a window, on those keys.
    if args.length == 2 && args[0] == "--fake-host" {
        var p = UiTest.fake(args[1], at: 480.0, by: 320.0)
        reading.run(ref p)
        return 0
    }
    var options = PlatformOptions.parse(args, for: "Reading List", at: 480.0, by: 320.0)
    if options.error != "" || options.rest.length > 0 {
        print(options.error != "" ? options.error : $"unknown argument {options.rest[0]}", to: .stderr)
        return 2
    }
    var p = NativePlatform.open(ref options)
    reading.run(ref p)
    return 0
}
```

`Platform` is where events come from and where frames go. `NativePlatform` is a real window; `UiTest.fake` is one in
memory. `run` can't tell them apart, and that is what makes the app easy to test.

## Run it

```console
$ bayan run
```

The first build compiles all of Lawh and takes a minute or more. It also prints several hundred warnings about Lawh's
own sources. They are not yours: look for lines that start with `error`, or for `src/` paths without `kit/` in them. An
error in your code comes last.

`bayan check` finds the errors without building, in about ten seconds. Use it while you write. `bayan run --mode debug`
builds faster than plain `bayan run`, and the program runs slower.

## Run it without a window

<!-- run: 01-first-window -->
```console
$ bayan run -- --fake-host "tab,text:20,text:20"
Books: 2
```

What follows `--` goes to your program. The list is a script of what a user does: Tab to the button, then Space twice.
Typed text is written as the hexadecimal bytes of its UTF-8, so `text:20` is a space, `text:4869` is “Hi” and `text:0a`
is Return. The other words:

| Word | What it does |
|---|---|
| `tab`, `down`, `escape`, `shift-tab`, `cmd-s` | A key, with modifiers before it |
| `click:100x40`, `click:100x40*2` | A click, or a double click, at that point of the window |
| `resize:800x600` | A new window size |
| `wait:100` | 100 milliseconds pass |

The window closes when the script ends. Chapter 10 has a better way to do this, with names in place of points.

For a picture without a window, on a Mac: `bayan run -- --keys "tab,text:20" --snapshot window.png`.

## Reading Bayān

Enough of the language to read the rest of this guide:

| You see | It means |
|---|---|
| `let x = 1`, `var x = 1` | A value that stays as it is; one that may change |
| `var i64 books = 0` | The type may be written before the name; `i64` is a whole number |
| `v.button(words, for: .add)` | `for:` is a label. A function takes one value without a label, and each other has its own |
| `ref p` | The function may change `p`. You write `ref` where it is called too |
| `move ui` | `ui` is handed over and can't be used here any more |
| `uses alloc, console, suspend` | What the function may do: ask for memory, print, wait |
| `string?` | A string or null; `c.text(f) ?? ""` gives `""` in place of null |
| `let x = f() ?? return` | Leave the function when `f()` is null |
| `break if done` | `if` may come last |
| `$"Books: {books}"` | A string with a value in it |
| `.addBook`, `{}` | The type is known from the place: `Act.addBook`, an empty `Label {}` |
| `let _ = f()` | Drop the result on purpose; dropping it silently is an error |
| `/// …` | A comment that documents what comes after it |

Next: [Controls, handles and actions](02-controls-and-actions.md)
