# Lawh (لوح)

A UI library written in Bayān. It aims at low idle cost (nothing runs when idle, only damaged regions redraw), small
apps, CSS-like styling compiled at build time, and correct Arabic and Hebrew text. The version in this tree is 0.1.0,
a macOS developer preview: the API can still change in 0.x. Midad (the editor) and Dalil (the file browser) are built
on it. Plan and scope: `docs/plans/2026-12-18-010-release-0-1-0.md`.

## Platforms

- **macOS:** native back end. Window, text and input go through Bayān FFI over AppKit and CoreText
  (`src/kit/platform/macos/`), with accessibility (AX tree, VoiceOver basics).
- **Linux, Windows:** the headless library builds and the headless tests pass. No window opens.

## Use it from your app

Lawh is a `.lib` package named `local/lawh`. Add a path dependency to your `package.byn` and import `lawh.kit.…`:

```
deps: [Dep { name: "local/lawh", path: "../lawh" }],
```

The smallest app is `demo/hello/`. The guide is `docs/architecture/010-using-lawh.md`.

## Build and test

Lawh builds against Bayān v0.5.6, pinned in `scripts/install-bayan.sh`.

```
bayan=$(bash scripts/install-bayan.sh)   # downloads the pinned Bayān into tmp/bayan/, prints its path
"$bayan" test                            # the test suite
bash scripts/check-unicode-tables.sh     # generated Unicode tables and test data match a fresh run
bash scripts/check-panics.sh             # caller errors in tools/panics/ panic with their message
bash scripts/l10n-check.sh               # generated localization data and catalogs are current
bash scripts/build-check.sh              # builds every main.byn (demos, drivers, tools)
bash scripts/linux-check.sh              # the full suite on a Linux x64 host over ssh (LAWH_LINUX_HOST)
bash scripts/demo-check.sh               # the BiDi caret demo on a fake platform, against a golden (any OS)
```

macOS only, each opens windows or drives them:

```
bash scripts/ui-check-macos.sh           # driven window vs. snapshot, against goldens
bash scripts/driver-accept-macos.sh      # UI driver acceptance
bash scripts/look-check-macos.sh         # look checks
```

## Run the demos (macOS)

```
bash scripts/gallery-macos.sh            # controls gallery (demo/gallery/), live English / Arabic / Pseudo switch
bash scripts/demo-macos.sh               # BiDi caret demo (demo/bidi-caret/); arrows move the caret
bash scripts/demo-macos.sh --demo window # the styled first window (demo/window/)
```

`demo/hello/` is the minimal app built through a path dependency. `scripts/demo-macos.sh --snapshot <png> --keys …`
renders off-screen to a PNG. Each script's header lists its flags.

The Swift host in `demo/bidi-caret/macos/` is the old stand-in from before FFI could emit calls. It is not used by
default. It remains only for `scripts/demo-macos.sh --stdio-host`, `scripts/host-check.sh` and
`scripts/native-check.sh`, which compare the native back end against it.

## In 0.1.0

- Headless core: node table, damage-tracking renderer, flex layout, style compiler, golden images.
- Text: BiDi (UAX #9), CoreText shaping, caret, editing defaults, text field engine.
- Controls: buttons, checkbox, text field and area, list (100k rows), scroll view, split, icon, image, progress,
  canvas, status bar, commands, overlays.
- Window calls: title, edited dot, alert, open/save panels, close requests (app-modal, no sheets).
- Localization: BCP 47, CLDR plurals and numbers, Fluent catalogs, XLIFF, RTL, pseudo-locales.
- Responsive UI: handler budgets, hang watchdog, `run.Task`, atomic `io.save`.
- UI driver: drive a real window from a script (`--ui-script`).
- UI test kit (`UiSession`, finders, actions, checks): preview; names may change in 0.2.

## Not in 0.1.0

- Rest of the UI test kit (steps, replay, fuzz), callback back end: 0.2.0.
- Table, tabs, menus, command palette, tree, drag and drop, theming: 0.3.0.
- Sheets, GPU back end, Windows UIA, native Linux and Windows windows: later.

## Layout

| Path | What |
|---|---|
| `src/` | The library: `src/kit/…`, imported as `lawh.kit.…` from another package |
| `demo/` | Apps built on Lawh through a path dependency, each with its own `package.byn` |
| `tests/` | `<name>.test.byn` tests |
| `testdata/` | Vendored Unicode and CLDR files, golden data |
| `tools/` | Bayān generators and checkers |
| `docs/` | Specs, plans, architecture, decisions, conventions, lessons |
| `work/` | Current work: tasklist, status, backlog |
| `scripts/` | Operational scripts; `scripts/INDEX.md` lists them |

Agent instructions are in `AGENTS.md`. Current work is in `work/status/current.md`. Shipped changes are in
`CHANGELOG.md`.

## License

Lawh is under the Islamic Software License, NonCommercial (ISL-NC) 1.2. Personal use, study, teaching, non-profit
research and registered charities' non-commercial work are free. Any commercial use, including use inside a
for-profit business and shipping an app built on Lawh that is sold or monetized, needs a separate commercial license
from Extrode. This is a source-available license with ethical restrictions, not OSI-approved open source. See
[LICENSE.md](LICENSE.md).
