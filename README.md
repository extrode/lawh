# Lawh (لوح)

A cross-platform UI library written in Bayān: rhun-class speed (nothing runs when idle, only damaged regions
redraw), File Pilot-class size (2–3 MB apps), low memory, CSS-like styling compiled at build time, and correct
Arabic and Hebrew text. Bayān code imports it as `kit.ui`. Its first app is Midad, the editor
(`~/Developer/ikhbat.org/midad`).

Code so far: `kit.ui.node` (`src/kit/ui/node/`, spec 001) and `kit.ui.text` (`src/kit/ui/text/`, spec 002).
Plan: `docs/handoffs/2026-12-09-lawh-start.md`. Background: `docs/design/2026-12-09-kit-ui-decisions-so-far.md`
(decisions), `docs/design/2026-12-09-kit-ui-what-it-takes.md` (sizing, memory, order),
`docs/design/2026-12-09-loom-what-to-borrow.md` (the earlier Rust attempt).

## Run it

The BiDi caret demo (macOS, Xcode's `swiftc`): one line mixing English and Arabic, arrows move the caret.

```
bash scripts/demo-macos.sh                     # opens the window
bash scripts/demo-check.sh                     # the same program on a fake platform, any OS, against a golden
bash scripts/host-check.sh                     # the macOS host's CoreText shaping replies, no window
```

**The Swift host in `demo/bidi-caret/macos/` is a temporary stand-in** until Bayān FFI can emit calls. It only
opens the window, shapes and draws glyphs with CoreText and sends input events; Lawh decides the layout and reaches
it through `kit.platform` alone. The contract FFI must cover: `docs/architecture/001-platform-boundary.md`.

## Build and test

```
bayan=$(bash scripts/install-bayan.sh)   # pinned Bayān 0.5.5 into tmp/bayan/, prints its path
"$bayan" test                            # runs the test suite (1844 tests, all pass, on 0.5.5)
bash scripts/check-unicode-tables.sh     # generated tables and test data match a fresh run
bash scripts/check-panics.sh             # caller errors in tools/panics/ panic with their message
```

## Use it from your app

Add `deps: [Dep { name: "local/lawh", path: "../lawh" }]` to your `package.byn` and import `lawh.kit.…`. The
smallest app is `demo/hello/`; the guide is `docs/architecture/010-using-lawh.md`.

## Layout

| Path | What |
|---|---|
| `src/` | The library: `src/kit/ui/<name>/`, imported as `kit.ui.<name>` (`lawh.kit.ui.<name>` from another package) |
| `demo/` | Apps built on Lawh through a path dependency, each with its own `package.byn` |
| `tests/` | `<name>.test.byn` tests and golden cases (golden images not created yet) |
| `testdata/` | Vendored Unicode files, node and width golden data the generated tests come from |
| `tools/` | Bayān generators for the Unicode tables and node goldens |
| `work/` | Current work: tasklist, status window, backlog, milestones |
| `docs/` | Specs, plans, architecture, decisions, conventions, lessons |
| `scripts/` | Operational scripts. `scripts/cleanup/` is written but never run |

Agent instructions are in `AGENTS.md`. `CLAUDE.md` is a one-line shim that imports it.

## Status

See `work/status/current.md` for what is being worked on right now, and `CHANGELOG.md` for what has shipped.
