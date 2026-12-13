# P5e: controls gallery demo

## Context

You said yes to a demo you can try by hand once 012 merged, and 012 is now on dev. Today the only UI you can open is
test scenes (`demo-macos.sh --demo window`, `driver-accept-macos.sh`). Every 011 control already exists, and so does a
gallery, `UiGallery` in `src/kit/ui/testkit/gallery.byn`. But that gallery is a test fixture: one 2400 pt column, a
button labelled `unused`, and strings inlined in `UiGallery.source()`. The tests in `ui-pseudo` and `laws-locale`
depend on it as it is, so it stays as it is.

Outcome: `scripts/gallery-macos.sh` opens one window with every 011 control. It has an English / العربية / Pseudo
switch that changes language live without blocking, it resizes live, and all its strings come from a catalog.

## Approach

A new demo module in the same shape as the window and accept demos: the loop lives in `src/demos/gallery/`, and a thin
entry in `demo/gallery/main.byn` with `kit` and `demos` symlinks. The loop is the one from `driver/locale/main.byn`
(T18):
- the window loop runs `ui.handle(e)` then `ui.frame`;
- a loader fiber reads one catalog file per frame, so the UI thread never waits on a file;
- `applyLocale` swaps in the catalogs before the next frame.

The one kit addition: `Ui.changeLocale` plans only from the OS languages (`p.languages()`). A switch inside the app
needs to plan from languages it picks itself.

## Changes

1. **Kit: `Ui.chooseLocale`** in `src/kit/ui/control/ui.byn`, next to `changeLocale`:
   - Signature: `public LocaleLoad chooseLocale(ref this, ref Platform p, as List<string> languages, to string source, for List<string> localizations)`.
   - It bumps `localeGeneration` and returns `LocaleLoad.plan(gen, for: languages, at: p.region(), …)`
     (`src/kit/locale/text.byn:151`).
   - Pseudo needs no extra code: B2 already picks the pseudo-locale from `languages[0]` (`en-XA`, `ar-XB`).
   - Tests in `tests/ui-locale.test.byn`, or the existing locale UI test file, each asserting an exact value:
     - `["ar"]` gives tags `["ar","en"]`.
     - A second `chooseLocale` makes the first plan stale: `applyLocale` with the first returns false.
     - `["en-XA"]` resolves `gallery-title` to the accented text, with the exact string in the assert.
2. **Gallery catalogs**: `src/demos/gallery/locales/en.ftl` and `ar.ftl`.
   - Contents: every gallery string, with a translator comment on each as `src/kit/locales/en.ftl` does. This covers
     section headings, control labels, the switch labels (`English`, `العربية`, `Pseudo`), the list items and the
     status text.
   - Generated accessors: `src/demos/gallery/l10n-gen.byn`, made by
     `tools/l10n/compile.byn --source …/en.ftl --overlay …/ar.ftl --use src/demos/gallery/gallery.byn --out … --localizations src/demos/gallery/localizations.txt`.
     The demo uses `Msg.*` and no literal UI strings.
   - `scripts/l10n-check.sh` gets the second `compile --check` line its comment already expects ("an app package gets
     its own line here").
3. **`src/demos/gallery/gallery.byn`**, `public void run(ref Platform p, from string dir)`:
   - **Layout.** A header row holds the title and the three switch buttons, each bound to a command (`locale.en`,
     `locale.ar`, `locale.pseudo`); Pseudo alternates between `en-XA` and `ar-XB`. Below it, a scroll view holds
     labelled sections:
     - Text: label, field, area.
     - Choices: button, checkbox, a command button bound to Undo (⌘Z).
     - Media: icon, image, canvas.
     - Collections: a list of 20 rows and a split view.
     - Feedback: progress (driven by ticks), spinner, scroll bar.
     - Overlays: a menu button, a tip button and a dialog button.
     - A status bar at the bottom shows the last control event, through a catalog message with an argument.
   - **Events.** `.control command locale.*` runs `chooseLocale`, and the loader fiber gets the plan. Menu, tip and
     dialog open on their buttons and close on Escape or OK/Cancel. Resize goes through `ui.handle`, so live resize
     is the kit's.
   - **Arabic gap.** The kit itself has only `en.ftl`, so the kit strings (menu items, OK/Cancel) stay English under
     `ar`. One todo line covers adding `src/kit/locales/ar.ftl`; it is out of scope here.
4. **`demo/gallery/main.byn`** (with `kit` and `demos` symlinks):
   - Parses `PlatformOptions` (900x640, title from the catalog), then `--locales <dir>`, defaulting to
     `src/demos/gallery/locales`.
   - `--fake-host <script>` runs on `Platform.fake` and prints the calls, as the window demo does.
5. **`scripts/gallery-macos.sh`**: builds into `out/demo/lawh-gallery` and runs it with `--locales`; extra arguments go
   to the app. `demo-macos.sh --demo` stays as it is.
6. **Tests** in `tests/ui-gallery.test.byn`, using `UiTest.fake`, `UiTest.frames` and `p.published`. Each test gets an
   exact input → expected output in the worker brief:
   - The first frame's tree holds one node per control role, and the name of each is the English catalog text.
   - Pressing `locale.ar` makes the next frame's title the Arabic text and the root `rtl`; focus stays where it was.
   - Pressing Pseudo twice: the first press gives the `en-XA` accented title, the second the `ar-XB` one.
   - Two quick switches (ar, then en before the load finishes): the shown language ends as en, and the stale ar plan
     is dropped.
   - A resize from 900x640 to 480x640 relays out with no overlap between section boxes.
   - The menu opens, Escape closes it, and the status bar names the event.
   - One headless golden, `UiFrame.raster`, under `tests/golden/ui/gallery-*.png` for en and ar.
7. **Native check**: a `gallery-switch` case in `scripts/ui-check-macos.sh` (click ar, resize, click en), with a
   golden at `testdata/native/gallery-switch.png`.
8. **Paperwork**:
   - Tick P5e in `work/tasklist.md`.
   - `CHANGELOG` line.
   - `docs/architecture/004-ui-testing.md` gets one line pointing at the gallery.
   - A lessons line, if one is earned.

## Build route (owner's combo trial)

Branch `feat/p5e-gallery` off dev.
- Steps 1–2: inline. They are small and the kit API is in context.
- Steps 3–6: one `codegen-lite` run. The criteria file holds the exact test cases above, no "not X" asserts, no
  asserts of the same value before and after a change, and a revert per fix.
- Neon (`neon-think1`) checks the brief before the run and the diff after it.
- Then the gate and land.
- Step 7 and the paperwork: inline.

## Verification

- `bayan test` on the whole suite; the count goes up by the new tests and nothing fails.
- Break-checks, each changing the file's length:
  - `chooseLocale` skips the generation bump: the stale-plan test fails.
  - The switch ignores `locale.ar`: the ar test fails.
- `bash scripts/l10n-check.sh`, `scripts/build-check.sh`, `laws-check --run`, `structure-audit`.
- `scripts/ui-check-macos.sh` with the new case passes, and a snapshot one key short fails it.
- `scripts/gallery-macos.sh` opens the window. It is checked with `look-check-macos.sh`-style screenshots, not by
  asking you.
- `/code-review` on the branch, then merge `--no-ff` to dev.
