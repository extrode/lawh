# Lawh (لوح)

**A native UI kit for [Bayān](https://github.com/ikhbat-org/bayan), built for Arabic as much as English.**

[![version](https://img.shields.io/badge/version-0.1.0-blue)](CHANGELOG.md)
[![Bayān](https://img.shields.io/badge/Bay%C4%81n-v0.5.6-6f42c1)](https://github.com/ikhbat-org/bayan)
[![platform](https://img.shields.io/badge/platform-macOS-lightgrey)](#status)
[![license](https://img.shields.io/badge/license-ISL--NC%201.2-orange)](LICENSE.md)

Lawh draws real AppKit windows from Bayān code. Nothing runs while the app is idle, and only damaged regions redraw.
Right-to-left text, localization and accessibility are built in, not added later. The Midad editor and the Dalil
file browser are built on it.

![The controls gallery in English](docs/assets/screens/gallery-en.png)

## Features

- **Native macOS window**: AppKit and CoreText through Bayān's FFI. No web view, no helper process.
- **Arabic and Hebrew**: Unicode BiDi (UAX #9), shaping, and a caret that moves visually through mixed text.
- **Localization**: Fluent catalogs, CLDR plurals and numbers, XLIFF, mirrored RTL layout, and pseudo-locales that
  catch clipped or untranslated text.
- **Accessibility**: every control is in the accessibility tree; VoiceOver basics work.
- **Responsive UI thread**: handlers run on a time budget with a hang watchdog. Slow work goes to a task.
- **UI testing**: drive your app headless in a unit test, or drive a real window from a script.
- **Controls**: buttons, checkbox, text field and area, a 100k-row list, scroll and split views, progress, canvas,
  overlays, open and save panels, and alerts.
- **Linux and Windows**: the library and its headless tests build and pass. No window opens there yet.

## Status

The version in this tree is 0.2.0-dev, the next release in development; dev builds print it and a build id (`--version`).

> [!WARNING]
> 0.1.0 is a **macOS developer preview**. The API can change in any 0.x release. The UI test kit in particular is
> new, and its names may change in 0.2.

| | |
|---|---|
| Version | 0.1.0 |
| Bayān | v0.5.6 (pinned) |
| Native window | macOS |
| Headless build and tests | macOS, Linux, Windows |

Next: the rest of the UI test kit (0.2); table, tabs, menus, command palette and theming (0.3). Shipped changes are in
[CHANGELOG.md](CHANGELOG.md).

## Quick start

```sh
git clone https://github.com/extrode/lawh && cd lawh
export BAYAN=$(bash scripts/install-bayan.sh)   # downloads Bayān v0.5.6 into tmp/bayan/, checks its hash
bash scripts/gallery-macos.sh                   # every control, with a live language switch
```

In the gallery, <kbd>⌘1</kbd> is English, <kbd>⌘2</kbd> Arabic, <kbd>⌘3</kbd> the long pseudo-locale and
<kbd>⌘4</kbd> the right-to-left one.

> [!TIP]
> `bash scripts/demo-macos.sh` opens the BiDi caret demo. Add `--snapshot out.png --keys right,right` to render it
> to a PNG without a window. `bash scripts/demo-macos.sh --demo editor` opens the bidi editor playground: a wrapped
> text view and a field of mixed English and Arabic, with the caret's byte and paragraph direction below.

## Your first window

Add Lawh to your app's `package.byn`:

```swift
Package {
    name: "local/hello",
    version: "0.1.0",
    edition: 2027,
    kind: .app,
    deps: [Dep { name: "local/lawh", path: "../lawh" }],   // add rev: "v0.1.0" to pin a release
}
```

Build the window in a module of its own, so tests can run it too:

```swift
// src/hello/hello.byn
import lawh.kit.locale
import lawh.kit.platform
import lawh.kit.ui.access
import lawh.kit.ui.control
import lawh.kit.ui.render.contract
import lawh.kit.ui.run

public void run(ref Platform p) uses alloc, console, suspend {
    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
    let page = ui.column(to: ui.root)
    let name = ui.textField(Text.verbatim("Name"), to: page, text: "world")
    let greet = ui.button(Text.verbatim("Greet"), to: page)
    let answer = ui.label(Text.verbatim(""), to: page)

    var loop = UiLoop.make()
    while true {
        loop.endTurn()
        let e = loop.next(ref p, busy: false)
        break if e.kind == .quit
        let _ = ui.handle(e, to: ref p)
        if e.kind == .control && e.key == "press" && e.source == Access.key(greet) {
            ui.setText(answer, to: Text.verbatim($"Hello, {ui.text(name)}!"))
        }
        loop.frame()
        ui.frame(to: ref p)
    }
    loop.flush(ref p)
}
```

```swift
// src/app/main.byn
import lawh.kit.platform
import lawh.kit.platform.macos
import hello

i32 main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    var options = PlatformOptions.parse(args, for: "Hello, Lawh", at: 400.0, by: 200.0)
    var p = NativePlatform.open(ref options)
    hello.run(ref p)
    return 0
}
```

`bayan run` opens it:

![The hello window after pressing Greet](docs/assets/screens/hello.png)

Your app owns the loop: take an event, hand it to `ui.handle`, act on the control events, draw. The same app ships in
this repo as [demo/hello/](demo/hello/).

## A UI test

```swift
// tests/hello.test.byn
import lawh.kit.ui.testkit
import lawh.kit.ui.testkit.el
import hello

test "Greet says hello to the name in the field" {
    UiTest.live(UiStart { width: 400.0, height: 200.0 }, by: (ref p) => hello.run(ref p), for: (ref ui) => {
        ui.expect(el.textField("Name"), to: .value("world"), now: true)
        ui.click(el.button("Greet"))
        ui.expect(el.text("Hello, world!"), to: .count(1))
    })
}
```

`bayan test` runs it headless, with no window, so it runs on Linux too. A failure prints the step, what it
expected, what it found and a `replay:` line you can run against a real window.

## Screenshots

| English | Arabic (RTL) |
|---|---|
| ![Gallery in English](docs/assets/screens/gallery-en.png) | ![Gallery in Arabic, mirrored right to left](docs/assets/screens/gallery-ar.png) |
| **Pseudo-locale** | **BiDi caret** |
| ![Gallery in the long pseudo-locale](docs/assets/screens/gallery-pseudo.png) | ![Caret inside an Arabic run in English text](docs/assets/screens/bidi-caret.png) |

## Documentation

**[lawh.extrode.com](https://lawh.extrode.com)**: getting started, guides, every control, releases. Its source is
[site/](site/); `bash scripts/site-preview.sh` serves it locally.

Design notes, in more depth:

- [Using Lawh from your app](docs/architecture/010-using-lawh.md): dependency, imports, the loop, documents, testing
- [Localization](docs/architecture/008-localization.md)
- [Responsive UI](docs/architecture/009-responsive-ui.md): budgets, watchdog, tasks
- [UI driver](docs/architecture/007-ui-driver.md): drive a real window from a script
- [Changelog](CHANGELOG.md)

## Contributing

Contributions are not accepted yet; issues are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). Design notes and
decisions are under [docs/](docs/).

## License

Lawh is source-available under the [Islamic Software License, NonCommercial (ISL-NC) 1.2](LICENSE.md).

- **Free:** personal use, study, teaching, non-profit research, and the non-commercial work of registered charities.
- **Commercial license from Extrode:** any commercial use, such as inside a for-profit business or in an app that is
  sold or earns money. Extrode is the licensor and sells these licenses on terms rooted in the same Islamic ethics.
  Write to **hello@extrode.com**.
- **Never allowed:** the uses the license forbids for everyone, such as interest-based finance, gambling and weapons
  (sections 4 and 5).

> [!NOTE]
> This is a source-available license with ethical restrictions. It is not OSI-approved open source.
