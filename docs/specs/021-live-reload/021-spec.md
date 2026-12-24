# 021 — Live reload of styles
Status: draft (2026-12-24), for Lawh 0.5. Built so far: the bytes and their reader (`src/kit/live/wire.byn`), used by
nothing yet, and a faster style compiler. Plan `021-plan.md`, tasks `021-tasks.md`.
Created: 2026-12-24

Decided in `docs/decisions/2026-12-24-020-themes-switch-and-live-reload.md` and taken as given: an app never parses CSS
(constitution, "Stack constraints"); a tool beside the app compiles the CSS and hands it finished rules as data;
development builds only; an error keeps the last good look and the tool shows it.

## Problem

A designer who changes one color today regenerates a `.byn` file, rebuilds the app, starts it and finds the same screen
again. They should save the file and see it.

## Outcome

One command builds the app for development, starts it and watches its CSS. Each save shows in the running window, with
typed text, focus and scroll where they were. A mistake is explained in the terminal while the window keeps its last
good look. A release build is compiled from sources that don't hold any of this.

## Words

- **Sheet**: one compiled CSS file with its imports. A window has the kit's look or a theme (`Ui.make`, `Ui.setSheet`),
  then the app's own (`Ui.addSheet`), in order; a later one wins a tie.
- **Tool**: `tools/style/live.byn`, a program of its own. It has the CSS compiler; the app doesn't.
- **Save**: one good compile of every watched sheet, numbered from 1.
- **Run folder**: a folder made for one run, through which saves travel.
- **Development build**: an app built by `scripts/style-live.sh`. No other build can take a save, a debug one included.

## Requirements

### Starting it
- R1 One command, run in the app's folder: `bash .deps/lawh/scripts/style-live.sh [--out <file>] <program>
  [<sheet.css>…] [-- <app arguments>]`. `<program>` is what `bayan build` takes (`.` or `main.byn`). It builds the tool
  and the app, starts both, and ends with the app's exit status when the app quits; Ctrl-C ends both. The run folder is
  removed either way. The binary is made in the run folder, or at `--out` for an app that looks for files beside itself.
  An app bundle isn't made.
- R2 An app opts in with one line, that command in a script of its own (`scripts/live.sh`). Its source doesn't change.
  The sheets named are the CSS files it compiles for `addSheet` and `setSheet`, themes included, as it named them to
  `scripts/style-compile.sh`. The kit's look is always watched.
- R3 macOS first. On another OS the command says so and exits 2. The bytes, the tool's compile and the merging are the
  same code everywhere; only the wake (R13) and the file checks (R11) are per OS.

### The bytes
- R4 A save is one file holding every watched sheet, whole, never a difference: the app reads only the newest and may
  miss some. The layout is in the plan.
- R5 **Equal.** What `LiveWire.read` gives is, field by field and bit by bit, the sheet `LiveWire.write` was given, for
  the kit's whole look and for one of everything a sheet can hold.
- R6 **Versioned.** The header has the format's version and a *vocabulary*: a sum over the names and order of the
  properties, keywords, roles, states, accents and kinds the bytes refer to by number. If either differs, the save is
  refused.
- R7 **Checked.** The header has the length and a checksum of the rest. A cut or changed file is refused.
- R8 **Never a crash.** Past a right checksum, `read` still refuses every sheet the styler would trap on: a place out of
  range, a value its property doesn't take, an unknown role or state, a number that is not finite or over the compiler's
  bound, rules out of cascade order, bytes left over. No input traps, in any build mode. `LiveWire.refusal` says why in
  words.
- R9 **Bounded.** 4 MiB a file, 64 sheets, 4,096 bytes a name, 32 ancestor steps a selector, 62 breakpoints a sheet.
  Every count is compared with the bytes left before memory is asked for, so memory is at most a fixed multiple of the
  file.
- R10 The tool reads its own bytes back before it hands them over. A save the reader refuses is a bug in the tool,
  reported as one, and isn't sent.

### How a save travels
- R11 **A file, not a socket.** A socket needs the `net` capability, which every app using Lawh would then have to
  grant. The run folder is made by `mktemp -d` (mode 0700, a new name each run). The tool writes `<run>/next` and
  renames it over `<run>/styles/now`, so a reader sees a whole save or the one before. The app opens the folder and the
  file without following links and refuses either unless it belongs to the app's own user and no one else can write it;
  the file must be a regular one within R9's size.
- R12 The app learns the folder from `LAWH_LIVE`, set by the script on the app alone. Without it a development build
  behaves as any other. Only styles come this way: nothing in a save can run code, name a file or open an address.
- R13 **No polling.** The app asks the OS to tell it when `<run>/styles` changes and is woken by an event, as by any
  input. Between saves there is no timer, no thread and no read of the file by itself. On any event it handles, the app
  compares the file's identity with the last one read (one `stat`), so a wake an app's own loop throws away is made good
  at the next event. The tool does look at its files 20 times a second: it is a program at work, not an idle window, and
  it ends with the app.

### Which rules it covers
- R14 Every sheet has the name of the CSS file it was compiled from (`Sheet.source`, written by the style compiler). A
  save replaces the window's sheets by name, in the window's own order; the order on the command line doesn't matter.
- R15 A sheet with no name was made by the app in code (Dalil's fonts do this). It stays as it was made, in its place.
- R16 `addSheet` and `setSheet` called later work as in a release: after a switch to another theme, that theme is shown
  in its newest saved form if it is watched.
- R17 When a watched name is in no window yet, or a named sheet of the window isn't watched, the app says so once, with
  the command to use. When the built sheet isn't what its CSS compiles to, it says the generated file is old, and shows
  the new.
- R18 **The same as a build.** After a save, a window draws the same pixels as a window built with that CSS from the
  start (proposed law L059). The tool rounds numbers as the generated source does, to six decimals, so the two agree to
  the bit.
- R19 Custom properties are gone by the time the rules are data. The tool knows which files each sheet imports: a change
  in `tokens.css` compiles every sheet that imports it.
- R20 All variants travel with each sheet: light, dark, increased contrast, reduced motion, accents, window widths. The
  window shows the ones that hold now and follows the system as always. A save may add or remove a width.
- R21 **Fonts and icons.** CSS can't name a file here: `url()` and `@font-face` are errors, live or not. `font-family`
  names installed fonts, and a family that isn't installed gives way to the next, live as in a build. Icons are drawn
  from code; their size and color come from CSS and change live. The files behind them don't reload.

### The window
- R22 Typed text, selection, focus, scroll, open menus and running jobs stay, as with `Ui.setSheet`.
- R23 The new look applies at once, never blended. Lawh has no CSS transitions (`transition` and `animation` are
  errors). Motion the kit runs itself (a spinner, a fling, a caret's blink) keeps its clock and place and is drawn in
  the new style. If a later spec adds transitions, a save ends those under way at their end values.
- R24 Several saves between two frames cost one restyle: the app reads what is there now.

### What the designer sees
- R25 The tool prints each good save as `save 5: 2 sheets, 1432 rules` and the app answers `save 5: on screen 214 ms
  after you saved` (R28). A save that changes no rule prints `no change in the look` and isn't sent.
- R26 A mistake prints every error as the compiler gives it, `<file>:<line>:<column>: error: <what>` with its `fix:`
  line, then `kept the last good look (save 4)`. Nothing is sent. Warnings print and don't stop a save.
- R27 A missing import, or a file deleted for a moment as some editors do, is an error like another; the path stays
  watched, so its return is a save. A file is read only once it has been the same at two looks in a row, so a
  half-written one isn't compiled. When the first compile fails, the app starts with the look it was built with.
- R27a What the app refuses (R6 to R9, R11) it prints on its own stderr, the same terminal, as `live styles: <why>; kept
  the look`, once for each file refused. When the tool stops before the app, the script says styles no longer update.

### Speed
- R28 Measured from the CSS file's modification time to the return of the call that hands the window its frame, by the
  app, both on the system clock. Display time isn't in it.
- R29 On an Apple silicon Mac, both in Bayān's default (`safe`) build: the kit's whole look (1,416 rules) 300 ms median
  and 400 ms worst of 30 saves; an app's sheet of up to 200 rules 150 and 250. These are targets; the plan has what is
  measured.
- R30 The app's part, from event to frame, is at most 50 ms for the whole look. It is on the UI thread, since names are
  interned there only. If it passes the handler budget, the development report names it; a release has no such turn.

### Release builds
- R31 The kit's source has only a stand-in for the link (`src/kit/ui/control/live.byn`: an empty struct whose calls do
  nothing) and nothing imports `kit.live`. The script builds the app against a copy of Lawh, inside the run folder, in
  which that one file is the real link. So a release build can't switch this on: no flag, setting or environment
  variable exists to do it.
- R32 **Proof.** `scripts/live-check.sh [<binary>]` fails when a binary has a symbol starting `byn_kit_live__`, or the
  text `LAWH_LIVE` or `LAWHLIVE`. With no argument it builds `examples/api-l1` both ways and checks that the release one
  is clean **and** the development one is caught, so a renamed symbol can't make the check pass. It also fails if the
  development one has a symbol of `kit.css` (the app never parses CSS, here either), and on a stripped binary, one with
  no `byn_` symbol at all, where a clean answer would mean nothing. Lawh's release check runs it, and an app runs it on
  what it ships, before stripping symbols (proposed law L058).
- R33 `bayan dist` refuses the copy for an app that pins Lawh's `rev` (Dalil and Midad do): it is in no git tree
  (BYN2870), and `dist` refuses to skip the pin.

## Laws touched

L003, L008, L011 (idle does nothing: R13 adds no wake), L012 (no silent CSS: the same compiler), L023 (restyling keeps
behavior), L031 (handler budget: R30), L033 (the tree changes on the UI thread).

Proposed, for the owner to enact:
- **L058 A release build has no live reload.** For every binary built from Lawh's own source, no symbol of `kit.live` is
  in it.
- **L059 A live look is the built look.** For every sequence of sheets a window has and every save, the window draws the
  same pixels as one built with that CSS.

## Out of scope

- Reload of code, layout, texts (`CatalogWatch` regenerates the catalog source; it is not loaded live), images and
  fonts.
- Editing styles inside the app, an inspector, or changing one node's style.
- CSS loaded by a released app, or a user's theme file: decision 020 says no.
- Linux and Windows, until their windows exist (R3).
- Styles an app writes in Bayān. Dalil's look is mostly such (`src/window/look.byn` there), so live reload gives it the
  kit's look only until it moves to CSS.
- A second device or user: the tool and the app run on one machine as one person.

## Done when

1. R4 to R24 have tests that run in `bayan test` with no window.
2. `scripts/live-check.sh` passes and runs in Lawh's release check.
3. The example runs the whole path with `--fake-host`: a save, an error, a save again (task T8).
4. On a real window, off-screen, 30 saves meet R29, and the numbers are in `benchmarks/runs/`. An idle minute after a
   save uses no more CPU than one in a release build.
5. A person who isn't its author changes three things in the gallery's look with only this page's command to go by.
