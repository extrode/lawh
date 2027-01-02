# Lawh coverage: baseline and roadmap to 100%

Date: 2027-01-02. Updated with measured dynamic coverage from `bayan test --coverage --nightly --jobs 4` on post-audit `dev` (`754091c5`, Bayān `v0.5.8` macOS arm64, `safe` mode). Part A comes from reading the Bayān source at tag `v0.5.8`; Part B comes from a text parser over `git ls-files`.

## Dynamic Baseline (2027-01-02, post-audit `dev` `754091c5`)

Command: `BAYAN_CACHE_MAX_MB=8192 BAYAN_CC_TIMEOUT_S=1800 bayan test --coverage --nightly --jobs 4` (duration `16m21s`, test run `249.06s`, `4334 passed`, `8 failed`, `0 pending`, exit `3`).

> **Run notes:** 6 of the 8 failures were 60s timeouts on heavy `@nightly` fuzz cases under coverage instrumentation (`2x control-fuzz`, `4x ui-fuzz`), and 2 were real `@nightly` fuzz findings logged in `work/todo.md` (`control-fuzz` seed 190 `ax-fault X3`; `view-fuzz` seed 100 step 261). Because 6 fuzz cases timed out, some unhit branches in those fuzz targets were reported as `unknown`, making this a conservative baseline.

### Totals

| Scope | Files | Lines | Branches | Error paths |
|---|---:|---:|---:|---:|
| **All reported** | 669 | 79,717 / 90,963 (**87.64%**) | 56,622 / 72,850 (**77.72%**) | 204 / 1,047 (**19.48%**) |
| **Production (`src/kit/` non-test)** | 280 | 63,403 / 73,900 (**85.80%**) | 49,884 / 64,502 (**77.34%**) | 203 / 1,046 (**19.41%**) |
| **Production hand-written (excl `*-gen.byn`)** | 276 | 54,198 / 64,534 (**83.98%**) | 48,798 / 63,288 (**77.10%**) | 203 / 1,046 (**19.41%**) |
| **Demos (`src/demos/`)** | 12 | 1,239 / 1,429 (**86.70%**) | 511 / 858 (**59.56%**) | 0 / 0 (n/a) |
| **Tests (`tests/` + `*.test.byn`)** | 378 | 15,101 / 15,667 (**96.39%**) | 6,259 / 7,528 (**83.14%**) | 1 / 1 (**100.00%**) |

### Production Breakdown by Subsystem (`src/kit/` non-test)

| Subsystem | Files | Lines | Branches | Error paths |
|---|---:|---:|---:|---:|
| `src/kit/io` | 3 | 136 / 307 (44.30%) | 94 / 264 (35.61%) | 0 / 0 (n/a) |
| `src/kit/platform` | 63 | 12,291 / 19,818 (62.02%) | 11,059 / 18,298 (60.44%) | 6 / 12 (50.00%) |
| `src/kit/driver` | 11 | 1,689 / 2,298 (73.50%) | 1,002 / 1,344 (74.55%) | 88 / 294 (29.93%) |
| `src/kit/ui/run` | 7 | 408 / 495 (82.42%) | 238 / 254 (93.70%) | 1 / 1 (100.00%) |
| `src/kit/ui/style` | 9 | 1,378 / 1,617 (85.22%) | 1,282 / 1,688 (75.95%) | 0 / 0 (n/a) |
| `src/kit/l10n-gen.byn` | 1 | 35 / 39 (89.74%) | 0 / 0 (n/a) | 0 / 0 (n/a) |
| `src/kit/ui/testkit` | 28 | 3,543 / 3,850 (92.03%) | 2,148 / 2,760 (77.83%) | 49 / 321 (15.26%) |
| `src/kit/ui/present` | 1 | 245 / 260 (94.23%) | 216 / 268 (80.60%) | 0 / 0 (n/a) |
| `src/kit/ui/view` | 6 | 585 / 615 (95.12%) | 349 / 430 (81.16%) | 0 / 0 (n/a) |
| `src/kit/locale` | 16 | 2,486 / 2,608 (95.32%) | 3,221 / 3,650 (88.25%) | 0 / 0 (n/a) |
| `src/kit/css` | 7 | 2,522 / 2,639 (95.57%) | 2,083 / 2,408 (86.50%) | 0 / 0 (n/a) |
| `src/kit/ui/control` | 85 | 31,802 / 32,987 (96.41%) | 22,306 / 26,872 (83.01%) | 0 / 0 (n/a) |
| `src/kit/ui/render` | 6 | 726 / 750 (96.80%) | 766 / 858 (89.28%) | 4 / 68 (5.88%) |
| `src/kit/ui/raster` | 3 | 485 / 497 (97.59%) | 327 / 358 (91.34%) | 0 / 0 (n/a) |
| `src/kit/live` | 1 | 352 / 360 (97.78%) | 139 / 148 (93.92%) | 6 / 6 (100.00%) |
| `src/kit/ui/edit` | 8 | 892 / 903 (98.78%) | 836 / 890 (93.93%) | 0 / 0 (n/a) |
| `src/kit/ui/text` | 11 | 1,654 / 1,671 (98.98%) | 2,258 / 2,344 (96.33%) | 0 / 0 (n/a) |
| `src/kit/ui/layout` | 7 | 1,079 / 1,087 (99.26%) | 780 / 828 (94.20%) | 1 / 18 (5.56%) |
| `src/kit/ui/shape` | 1 | 280 / 282 (99.29%) | 301 / 316 (95.25%) | 0 / 0 (n/a) |
| `src/kit/ui/node` | 2 | 679 / 681 (99.71%) | 366 / 404 (90.59%) | 48 / 326 (14.72%) |
| `src/kit/ui/access` | 1 | 31 / 31 (100.00%) | 14 / 14 (100.00%) | 0 / 0 (n/a) |
| `src/kit/ui/anim` | 1 | 95 / 95 (100.00%) | 77 / 84 (91.67%) | 0 / 0 (n/a) |
| `src/kit/ui/units` | 1 | 8 / 8 (100.00%) | 18 / 18 (100.00%) | 0 / 0 (n/a) |
| `src/kit/version` | 1 | 2 / 2 (100.00%) | 4 / 4 (100.00%) | 0 / 0 (n/a) |

### Post-Audit Files (`9edde2c7`, `397069fa`, `0c5c6af6`)

| File | Lines | Branches | Error paths |
|---|---:|---:|---:|
| `src/kit/ui/shape/shape.byn` | 280 / 282 (99.29%) | 301 / 316 (95.25%) | 0 / 0 |
| `src/kit/ui/style/accent.byn` | 119 / 120 (99.17%) | 78 / 80 (97.50%) | 0 / 0 |
| `src/kit/live/wire.byn` | 352 / 360 (97.78%) | 139 / 148 (93.92%) | 6 / 6 (100%) |
| `src/kit/ui/control/slider.byn` | 132 / 136 (97.06%) | 162 / 170 (95.29%) | 0 / 0 |
| `src/kit/ui/control/textview-input.byn` | 222 / 229 (96.94%) | 270 / 304 (88.82%) | 0 / 0 |
| `src/kit/ui/render/recorder.byn` | 500 / 518 (96.53%) | 527 / 600 (87.83%) | 3 / 66 |
| `src/kit/ui/control/ui.byn` | 5,951 / 6,209 (95.84%) | 5,535 / 6,638 (83.38%) | 0 / 0 |
| `src/kit/ui/control/grid.byn` | 855 / 892 (95.85%) | 809 / 1,006 (80.42%) | 0 / 0 |
| `src/kit/ui/control/grid-select.byn` | 566 / 604 (93.71%) | 666 / 800 (83.25%) | 0 / 0 |
| `src/kit/css/values.byn` | 722 / 776 (93.04%) | 806 / 944 (85.38%) | 0 / 0 |
| `src/kit/ui/control/grid-input.byn` | 344 / 370 (92.97%) | 524 / 652 (80.37%) | 0 / 0 |
| `src/kit/ui/control/grid-header.byn` | 242 / 269 (89.96%) | 197 / 268 (73.51%) | 0 / 0 |
| `src/kit/ui/control/field.byn` | 234 / 262 (89.31%) | 212 / 302 (70.20%) | 0 / 0 |
| `tests/audit-api-render-text.test.byn` | 25 / 25 (100.00%) | 8 / 10 (80.00%) | 0 / 0 |
| `tests/audit-style-controls.test.byn` | 17 / 17 (100.00%) | 2 / 2 (100.00%) | 0 / 0 |
| `tests/audit-laws-platform.test.byn` | 25 / 25 (100.00%) | 10 / 10 (100.00%) | 0 / 0 |

## Part A: tooling

### A1. What exists

Lawh's pinned Bayan 0.5.8 has built-in coverage of `.byn` source: `bayan test --coverage`. The flag is missing from `bayan help test`; it is documented in Bayan's `site/content/ref-cli.page` and SPEC.md section 20.

| Need | Support in 0.5.8 |
|---|---|
| Lines | Yes, one counter per statement start |
| Branches | Yes, true and false outcomes of `if`, `while`, `do`, `?:`, `&&`, `\|\|` and switch guards. Plain `switch` arms have only line counters |
| Error paths | Yes, per function and `fails` variant |
| Methods | **No metric.** Derive it: a function is covered if any line in its span is covered |
| Minimums | `package.byn`: `test: Tests { lines, branches, errorPaths, mutation }`, integers 0-100. Below a minimum, exit 3. `diffCoverage` is accepted but not enforced. Lawh has no `test:` block today |
| Test strength | `bayan test --mutate [--changed --base <ref>]`; cannot be combined with `--coverage`. It is a check on assertions, not a coverage figure |
| Real programs | `bayan build --coverage -o <exe> <main>`, run with `BAYAN_COVERAGE=<prefix>`, then `bayan build --coverage --counters <prefix> <main>` writes the report |

Outputs in `out/test/`:
- `bayan-quality.json`: per-file totals, missed lines, missed branch outcomes and error paths.
- `<path>.cov.txt`: each line marked `+`, `-` or `~`. Covered line numbers exist only here, so merging hosts needs these files as well as the JSON.

**C-level coverage (clang, llvm-cov): not recommended.** It would measure generated C, not `.byn` lines. I found no documented hook for passing compiler flags, and did not check whether the generated C carries `#line` mapping.

### A2. Four traps that would make the baseline wrong

1. **Without `--nightly` the gate is silently off.** Skipped nightly tests make the run "partial" (`src/driver/test.byn:473`). Unhit counters then become `unknown`, no percentages print, and the manifest minimums are not enforced. Lawh has about 25 nightly tests. `--only` and `--changed` have the same effect; tests for other targets do not. A timed-out test also turns unhit counters into `unknown`.
2. **The Windows module is not in the test build.** Following imports from every `tests/*.test.byn` never reaches `kit.platform.windows` or `kit.platform.native`. That is 19,784 LOC and 214 tests. The last full macOS run contains none of those tests, and a coverage report would omit the code instead of showing 0%. They have been run separately (`tmp/bayan-win-tests.log`: 309 passed in 7 modules), but I found no gate that does so.
3. **`=>` functions have no line counter.** Lawh has 1,558 of them (20% of functions). About 1,274 contain no branch either, so the report cannot see them at all.
4. **Test helpers count as code.** About 2,255 helper functions in `tests/` enter the totals and the manifest gate. Filter to `src/kit/`.

Also invisible: generic templates never instantiated (36 generic functions exist), `comptime if` branches for another OS, and the 807 `extern` declarations, which have no body.

### A3. Commands for the dynamic baseline

Run only when `ps ax | grep '[b]ayan'` shows no other compile.

```sh
cd /Users/sy/Developer/extrode.com/lawh
export BAYAN_CACHE_MAX_MB=8192 LAWH_NO_STAMP=1
B="$(bash scripts/install-bayan.sh)"
mkdir -p tmp/coverage/macos tmp/coverage/macos-winmod

# 1. Main suite
"$B" test --coverage --nightly --jobs 4 > tmp/coverage/macos.log 2>&1
rsync -am --include='*/' --include='bayan-quality.json' --include='results.json' \
  --include='*.cov.txt' --exclude='*' out/test/ tmp/coverage/macos/

# 2. Windows module's OS-neutral tests. UNVERIFIED form, taken from Bayan's own coverage.sh
"$B" test --coverage --nightly --package src src/kit/platform/windows \
  > tmp/coverage/macos-winmod.log 2>&1
# Check where this run wrote its report before copying it to tmp/coverage/macos-winmod/

# 3. Other hosts, one at a time
scripts/linux-check.sh --coverage --nightly
scripts/windows-check.sh --coverage --nightly
# Neither script copies reports back. Fetch:
#   ~/lawh-linux/out/test    and    %USERPROFILE%\lawh-windows\src\out\test
```

Copy each report before the next run, which overwrites `out/test/`. Counters slow the code, so time-budget tests may fail; record those separately and do not relax the budgets. For scale, the last uninstrumented full runs took 248 s (macOS, 4,011 passed), 464 s (Linux, 3,882) and 301 s (Windows, 3,880).

### A4. Requests for Bayan

Moving the pin to 0.5.9 does not help: its coverage code is effectively the same. In order of value to Lawh:
1. Count `=>` bodies.
2. Fail, or at least warn, when a minimum is skipped because the run is partial.
3. Add a path filter for totals and minimums, and leave out test-file helpers.
4. Add a per-function metric, and covered line numbers in the JSON.
5. Report project modules that the test build never reached.
6. Enforce `diffCoverage`, and list `--coverage` in `help test`.

## Part B: static inventory

### B1. Totals

| | |
|---|--:|
| Non-test files (`src/kit`, `src/lawh`) | 303 |
| Hand-written LOC, non-blank and non-comment | 108,733 |
| Generated LOC | 25,961 |
| Functions with bodies | 7,867 (3,881 public, 3,986 private) |
| Test files | 450 (71 in `src`, 379 in `tests/`) |
| Test blocks | 4,289 |
| LOC inside macOS / Windows gates | 7,517 / 7,304 |

### B2. By subsystem

Test files in `tests/` are assigned by file-name prefix, so those counts are approximate. "Ext" is extern declarations.

| Subsystem | Files | LOC | Gen | Public | Private | `=>` | Ext | Test files | Tests | Tests/100 LOC |
|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| css | 7 | 3,913 | 0 | 36 | 170 | 29 | 0 | 10 | 144 | 3.7 |
| driver | 12 | 4,161 | 3 | 154 | 117 | 48 | 68 | 14 | 180 | 4.3 |
| io | 3 | 596 | 0 | 9 | 37 | 19 | 32 | 2 | 24 | 4.0 |
| live | 2 | 570 | 174 | 1 | 46 | 5 | 0 | 3 | 11 | 1.9 |
| locale | 19 | 3,592 | 3,289 | 96 | 222 | 36 | 0 | 24 | 334 | 9.3 |
| platform, common | 17 | 8,230 | 0 | 373 | 210 | 101 | 69 | 27 | 232 | 2.8 |
| platform/macos | 22 | 10,254 | 0 | 170 | 436 | 49 | 332 | 16 | 119 | **1.2** |
| platform/windows | 26 | 19,784 | 0 | 1,054 | 429 | 430 | 285 | 24 | 214 | **1.1** |
| control: ui.byn | 1 | 8,741 | 0 | 296 | 282 | 35 | 0 | 0 direct | 0 | indirect |
| control: grid | 14 | 9,588 | 0 | 177 | 353 | 95 | 12 | 36 | 341 | 3.6 |
| control: textview | 22 | 10,175 | 0 | 203 | 469 | 102 | 0 | 42 | 428 | 4.2 |
| control: rest | 49 | 7,795 | 0 | 99 | 477 | 79 | 0 | 100 | 749 | 9.6 |
| control/look (generated) | 1 | 0 | 8,827 | 1 | 79 | 0 | 0 | 2 | 22 | - |
| ui/access | 1 | 69 | 0 | 6 | 0 | 1 | 0 | 5 | 51 | 73.9 |
| ui/anim | 1 | 196 | 0 | 11 | 3 | 3 | 0 | 2 | 16 | 8.2 |
| ui/edit | 8 | 1,682 | 0 | 66 | 60 | 23 | 0 | 16 | 332 | 19.7 |
| ui/layout | 8 | 1,740 | 0 | 45 | 57 | 27 | 0 | 14 | 85 | 4.9 |
| ui/node | 2 | 1,274 | 0 | 84 | 33 | 25 | 1 | 4 | 64 | 5.0 |
| ui/present | 1 | 387 | 0 | 5 | 15 | 5 | 0 | 2 | 16 | 4.1 |
| ui/raster | 3 | 743 | 0 | 14 | 29 | 5 | 0 | 2 | 20 | 2.7 |
| ui/render | 7 | 1,296 | 0 | 41 | 52 | 24 | 0 | 8 | 82 | 6.3 |
| ui/run | 8 | 938 | 0 | 75 | 12 | 24 | 1 | 10 | 119 | 12.7 |
| ui/shape | 1 | 474 | 0 | 15 | 8 | 4 | 0 | 1 | 8 | **1.7** |
| ui/style | 10 | 2,330 | 760 | 143 | 102 | 109 | 0 | 12 | 86 | 3.7 |
| ui/testkit | 29 | 6,243 | 33 | 373 | 183 | 120 | 7 | 9 | 58 | **0.9** |
| ui/text | 18 | 2,599 | 12,743 | 72 | 81 | 28 | 0 | 46 | 409 | 15.7 |
| ui/units | 1 | 14 | 0 | 3 | 0 | 2 | 0 | 1 | 5 | 35.7 |
| ui/view | 6 | 1,335 | 0 | 182 | 23 | 66 | 0 | 11 | 78 | 5.8 |
| version | 2 | 14 | 1 | 9 | 1 | 9 | 0 | 1 | 6 | 42.9 |
| l10n-gen (generated) | 1 | 0 | 131 | 68 | 0 | 55 | 0 | 0 | 0 | - |
| src/lawh (entry) | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | - |
| cross-cutting tests | | | | | | | | 6 | 56 | |

### B3. Files with no direct test

No unique function or type name from these files appears in any test. Many are exercised indirectly through `Ui`, so this is a list of where to look first, not a list of uncovered code. Format: LOC/functions.

- **Textview:** textview-scroll 704/41, textview-preedit 177/9, textview-look 162/6.
- **Grid:** grid-input 502/27, grid-drag 424/22, grid-access 357/8, grid-header 351/20.
- **Controls:** number 363/27, tab-bar 360/22, slider 232/19, submenu 179/13, toggle 166/10, tooltip 140/9, menu-scroll 110/7, search 90/9, disclosure 60/7, level 53/5. Under 50 LOC: list-drag, menu-button, default, progress, image, blink, swipe, chevron, press, announce, checkbox, button, area.
- **Other:** layout/flex 419/8, layout/output 195/14, testkit/walk 157/8, macos/waker 135/6, render/strips 126/10, platform/native 95/8, text/width 71/3, platform-shaper (23 LOC), text/text (3 LOC).

### B4. Thin direct tests

"Named" is how many of the file's unique names any test mentions.

| File | LOC | Named | | File | LOC | Named |
|---|--:|--:|---|---|--:|--:|
| windows/host | 2,068 | 8/42 | | locale/fluent | 779 | 3/34 |
| css/values | 1,094 | 6/48 | | date | 716 | 1/51 |
| macos/ax | 1,074 | 6/59 | | css/selectors | 666 | 3/24 |
| platform/ax-rules | 878 | 4/35 | | textview-marks | 633 | 2/34 |
| locale/xliff | 849 | 2/31 | | macos/ax-mirror | 602 | 6/35 |
| grid-select | 829 | 6/38 | | grid-edit | 582 | 1/33 |
| | | | | live/wire | 570 | 4/44 |

Also thin: combo 1/26, textview-blocks 1/21, calendar 2/39, choice 1/18, textview-input 1/14, style/dump 1/13, io/save-windows 1/8, testkit/pseudo 1/8, field 4/28, popup 3/21, list 2/18, css/tokens 2/11, present 2/11, command 3/16, act 1/6, testkit target 4/21.

Known behaviour gaps from `tmp/audit-tests-scripts-report.md`: RTL split-view input; RTL grid row drag and sweep; Windows UI cases for menus, IME, grid edit, clipboard, close and dialogs; an automated end-to-end UIA run.

### B5. Unused symbols

The `bayan` MCP `unused` tool was denied for lack of approval, so this is a name cross-reference: 60 functions (403 lines) whose name occurs once in tracked `.byn` files. Confirm with `unused` before deleting.

- **Private, 10, lowest risk:** css/emit:677 `emitSubset`; windows/drag:663 `dataObjectHasFormat`, 726 `dataObjectReadFiles`, 732 `dataObjectReadText`, 738 `dataObjectReadPayload`, 813 `createDropSource`; focus:50 `uiTabTarget`, 77 `uiTabFrom`; number:373 `uiNumberPart`; text/bidi:554 `isStrong`.
- **Public, Windows, 30:**
  - ax-actions: `partExpanded`; ax: `invalidArgument`, `structureChildrenReordered`, `currentRevision`, `parentOf`, `setKind`
  - driven: `sentinelMessage`, `sentinelMark`, `remainingSteps`, `drivenCloseWindow`
  - files: `appDataPath`, `openWatchDirectory`, `readWatchChanges`, `closeWatchDirectory`
  - pointer: `deltaUnit`, `isActive`; pump: `borderDown`, `enterMenuLoop`, `exitMenuLoop`, `tickPeriod`
  - session: `cancelAlert`, `claimInstance`, `releaseInstance`, `sendOpenFiles`
  - shell: `openUrl`, `openFile`, `revealInExplorer`, `trashFile`; title-bar: `barHeightPoints`; window: `systemValue`
- **Public, elsewhere:** platform/ax `tableOf`, native `nativeWaker`, platform `setAxExcuses`, grid-keys `coalesce`, grid-order `groupCount`, string-source `fromField`/`hasChanges`/`takeAfter`, ui `setRowLook`, style/forced `pack`, words `nextCost`, testkit/grid-data eight `*Count` functions and `notesCount`.
- **Unused externs, 11:** driver/mac `taskSendStr`; appkit `CTLineGetStringRange`; and nine others: `axAddBool`, `winDoDragDrop`, `hostGetWindowRect`, `hostPostMessage`, `hostGetMenu`, `winGetLong`, win32 `postMessage`, `winGetWindowRect`, `winMonitorFromWindow`.

Public names need a check in dalil, midad and dalil-kits. `trashFile`, `setRowLook` and `groupCount` already have textual hits there. Some Windows names look like features not wired up yet (single instance, folder watching, trash), so each needs a wire-up-or-delete choice.

Another 300 functions are called only from tests (Windows 110, ui.byn 72). Many are public app API, so they are not candidates by themselves.

### B6. Platform-gated and FFI code

| Area | LOC | Gated LOC | How it can be covered |
|---|--:|--:|---|
| platform/windows | 19,784 | 6,450 | About 13,300 LOC is OS-neutral and runs on any host. Seams: `IWindowsHostProc`, `IEventQueue`, `IUiaTextStore`. The rest needs the Windows host |
| platform/macos | 10,254 | 6,338 | `FakeFormats` and mirror tests for logic; driver and real-window runs with `BAYAN_COVERAGE` for AppKit |
| platform, common | 8,230 | 1,134 | `IPlatformHost`, `IWaker`, `IAxSink`, `Platform.fake` |
| driver | 4,161 | 600 | `FakeHost : IDriverHost`; a real driver run for driver/mac |
| io | 596 | 271 | Save tests on each OS |
| control grid, edit, testkit | 17,513 | 28 | Both hosts |

- Largest FFI files by extern count: appkit 166, driver/mac 68, windows/pump 26, macos/ax 25, platform/image 24.
- 636 `panic(` sites, 365 of them in platform/macos. Counters flush on panic, so an instrumented child process (the `scripts/check-panics.sh` pattern) can cover the reachable ones. They do not flush on SIGTERM, so driver runs must exit cleanly.

## Part C: roadmap

### C1. Ratchet: how progress is kept

One script and one committed file (proposed, not created): `scripts/coverage-check.sh` and `work/coverage-floors.json`. Bayan's `scripts/quality/coverage.sh` with `tests/quality-baseline.json` is a working model.

1. Read one or more saved reports. Refuse any with an `unknown` entry.
2. Keep `src/kit/` and `src/lawh/` non-test files.
3. Merge hosts and programs: a line or branch outcome is covered if any report covers it. Record which host did.
4. Store **missed counts** per file (lines, branches, error paths, functions), not percentages, so adding covered code cannot hide a regression.
5. Fail when:
   - a missed count rises
   - a tracked source file is in no report and is not listed as having no counters (this catches the Windows hole)
   - a new file misses anything
6. `--update` lowers floors and refuses to raise them. Each chunk commits tests and lowered floors together.

Each host is compared with its own floors, and the merged figure is the headline. That way a macOS-only check does not fail because Windows lines are absent.

In `scripts/release-check.sh`, run the coverage command in place of the plain full test so the suite does not run twice. This holds only if budget tests pass with counters on; otherwise run those separately without counters. Fast mode cannot gate coverage, because `--changed` is partial. A `package.byn` minimum is a weaker second check: whole percentages, mixed with test helpers, and skipped without `--nightly`.

### C2. What "100%" means

Report raw and adjusted figures side by side. Nothing is excluded by path.

| Category | Rule |
|---|---|
| Other-OS code | Must be covered by that OS's report; not exempt |
| `extern` declarations | No body to measure. List each with the test or real-host run that calls it |
| `=>` functions | Shown as "unmeasured", never as covered, until Bayan counts them. Interim evidence: a test that fails when the body is mutated |
| Uninstantiated generics | Instantiate in a test or delete |
| Unreachable branches, OS failures that cannot be forced | In-source marker with a reason, listed in the floors file. A marker on covered code is an error. The `bayan` CLI knows no such marker, so the script reads it |
| Generated tables | Counted. Fix gaps through the generator or its tests |
| Dead code | Deleted, never exempted |

### C3. Chunks

Size is code in scope, not time; missed lines are unknown until chunk 1. Re-sort chunks 3-10 by real missed counts after the baseline. Chunks 3-12 add up to all 108,733 hand-written LOC.

| # | Chunk | Main targets | Size in scope |
|--:|---|---|---|
| 1 | **Baseline and gate** | Run A3; write the script and floors; put the Windows module in the gated run; make the Linux and Windows scripts fetch reports | S: 1 script, 1 data file, 3 script edits |
| 2 | **Dead code** | 10 private functions, 11 externs, then the public names after the downstream check | S: 60 functions, 403 lines |
| 3 | **Parsers and codecs** | css values, selectors, tokens, emit; live/wire; locale xliff, fluent | M: 8,075 LOC, 571 fn |
| 4 | **Small UI modules** | layout flex and output, render strips, shape, raster, present, style dump, node, anim, access, units, version | M: 8,537 LOC, 676 fn |
| 5 | **Windows logic on any OS** | ax, ax-text, host, frame, pump, drag, menu, clipboard, IME, keys, files | L: about 13,300 LOC |
| 6 | **Simple controls** | date, calendar, combo, choice, number, slider, tab-bar, toggle, submenu, tooltip, menu-scroll, field, popup, list | M: 7,795 LOC, 576 fn |
| 7 | **Grid** | grid-input, drag, edit, header, access, select; RTL drag and sweep | L: 9,588 LOC, 530 fn |
| 8 | **Textview** | scroll, marks, blocks, input, preedit, look | L: 10,175 LOC, 672 fn |
| 9 | **ui.byn** | Whatever chunks 6-8 leave; the 72 test-only public functions | L: 8,741 LOC, 578 fn |
| 10 | **Shared remainder** | 10a: platform common and ax-rules, io, driver except mac. 10b: testkit, edit, text, run, view | XL: 24,529 LOC, 1,960 fn |
| 11 | **macOS native** | appkit, ax, ax-mirror, formats, waker, driver/mac; reachable panics | L: 11,509 LOC, 673 fn, 400 externs |
| 12 | **Windows native** | window, host, pump, shell, drag, clipboard and UIA on the Windows host | L: 6,450 gated LOC, 285 externs |

**How to test each**
- 3, 4: table-driven cases, including malformed input and every `fails` variant.
- 5: existing fakes; no Windows machine needed.
- 6-9: drive through `UiTest`, so tests check behaviour rather than private helpers. Include RTL, keyboard and accessibility paths.
- 10: fakes on each seam, plus save failures on each OS.
- 11, 12: instrumented driver and real-window runs, merged through `--counters`. Add child-process runs for panics, and the missing Windows menu, IME, clipboard, close and dialog cases.

**Exit criteria**
- Chunk 1: no `unknown` entries in any host report; every source file is in a report or listed as having no counters; the gate fails on a deliberately removed test.
- Chunk 2: `unused` confirms each deletion; the full suite passes on all three hosts; downstream apps have no use of a removed name.
- Chunks 3-12:
  - Target files have 0 missed lines, branches, error paths and functions in the merged report, or an audited marker for each miss.
  - Every `=>` function in scope has the interim evidence from C2.
  - Floors are lowered in the same commit.
  - Survivors of `bayan test --mutate --changed --base <ref>` are killed or explained.
  - For 5, lines only Windows can reach move to chunk 12. For 6-9, lines only a native run can reach move to 11 or 12. Each is listed by file and line.

### C4. Open decisions

1. **How to bring in the Windows module.** Recommended: a second `bayan test` invocation in the gate if the A3 form works, since it needs no source change. Alternative: one test in `tests/` that imports the module.
2. **`=>` functions.** Recommended: ask Bayan to count them. Converting 1,558 functions to block bodies only for measurement would be churn.

### C5. Immediate next step

When no `bayan` process is running, run step 1 of A3 and save the report. It gives the first real figures and shows whether budget tests survive instrumentation. Then try step 2, which settles decision 1, and build the gate from those saved reports.

## Confidence and gaps

- **Not run:** every command in A3. The Windows-module command is the least certain.
- **Inferred:** the missing import as the cause of the absent Windows tests. The import check and the macOS run's contents agree, but I did not read Bayan's module-discovery code.
- **Approximate:** B3-B5 match names, not resolved symbols, so shared names can hide a gap or an unused function.
- **Not read in full:** `scripts/release-check.sh` (first 90 lines and search hits).
