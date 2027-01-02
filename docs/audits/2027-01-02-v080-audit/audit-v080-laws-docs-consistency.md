# Audit v0.8.0: laws, specs, lessons and docs consistency

Scope: `docs/laws/`, `docs/lessons/for-ai.md`, `CHANGELOG.md`, `work/todo.md`, `tests/laws-*.test.byn`, and the features merged after 0.7.0. Tree: `dev` at 3ee06e83.
Method: reading and grep only. No build, test or law check was run, so every "would fail" below is derived from the code.
Sibling reports in this folder are cross-referenced as SCL-*, LTB-*, CW-*.

| Severity | Count | IDs |
|---|---|---|
| P0 | 0 | |
| P1 | 3 | LAW-01 to LAW-03 |
| P2 | 9 | LAW-04 to LAW-12 |
| P3 | 8 | LAW-13 to LAW-20 |

Law status: 38 enacted, 24 proposed, 2 retired (L004, L006). Every enacted law names a proof file that exists.

## P1

### LAW-01: The check of L063 runs one test that only reads the rule list
- Severity: P1
- File: `tests/platform-ax-rules.test.byn:26`; `docs/laws/063-every-tree-keeps-the-rules.md`
- Category: Test-Gap
- Description: L063 (enacted) says each published tree passes X1 to X12 after any run of input. Its check, `scripts/check-law.sh L063`, selects only tests named `L063:`. There is one, and it asserts that `AxRules.all()` has 12 ids with non-empty text. It builds no tree, sends no input and runs no rule. The real evidence exists under other names: `023 X1:` and on in the same file, and `ui-fuzz: a few seeds of the gallery hold every rule` (`tests/ui-fuzz.test.byn:183`). Deleting or emptying those leaves L063 green. The 200 seeds x 100 steps in the proof notes are the `--nightly` run (`tests/ui-fuzz.test.byn:4-5`), which `release-check.sh` does not pass.
- Proposed Fix: Prefix the seeded gallery test and the per-rule tests with `L063: `. Say in the proof notes that 200 x 100 is nightly only.
- Proposed Regression/Mutation Test + Lesson: Mutation: make `AxRules.check` return an empty list; `check-law.sh L063` must fail, and today it would pass. Lesson: a law's id goes on the test that would fail if the law were broken, not on a test of its data table.

### LAW-02: The check of L043 cannot pass when run alone
- Severity: P1
- File: `tests/effects.test.byn:196`; `scripts/check-law.sh` (`declared=` line and the final count check)
- Category: Bug
- Description: The script counts names matching `^test "([0-9]{3} )?L043:` (13), then runs `--only "L043:"`, a substring match (14). The extra test is `R10 L043: a change of one corner is damage...`, added by 6c8b011a with the per-corner radius. The script then exits with "a different number ran". The release gate hides this: after the suite passes it sets `LAWH_TEST_PASSED=1` (`scripts/release-check.sh:108`), and the script returns before the comparison. L043 is the only enacted law with a mismatch.
- Proposed Fix: Rename the test to `L043: R10 a change of one corner is damage...`.
- Proposed Regression/Mutation Test + Lesson: In `check-law.sh`, before the `LAWH_TEST_PASSED` return, fail when the count of test names containing `<id>:` differs from `declared`. Mutation: put the `R10 ` prefix back; the release gate must fail. Lesson: a law test is named `L0NN: ...` or `NNN L0NN: ...`, nothing else before the id.

### LAW-03: The release gate does not run the Windows UI suite
- Severity: P1 (rated so by the owner's list, `work/todo.md:467`; still open)
- File: `scripts/release-check.sh:95-97,111-130`
- Category: Test-Gap
- Description: `headless_gates` runs `remote windows`, which is `scripts/windows-check.sh`. `native_gates` is macOS only. Neither calls `scripts/windows-ui-check.sh`, so a release can pass with the Windows UI cases, UIA tree check and shell spike broken or not run. The skip message at `release-check.sh:144` lists only macOS gates, so nothing says the Windows UI suite was skipped. `work/todo.md:15` records UIA and shell-spike failures at 0.7.0. Commit 267777df addresses both; I found no recorded rerun.
- Proposed Fix: Add a gate for `scripts/windows-ui-check.sh`. When no host is set, print an explicit `skip windows-ui` line and exit as an incomplete run, as headless mode does.
- Proposed Regression/Mutation Test + Lesson: Mutation: make one Windows UI case fail; `release-check.sh` must exit non-zero. Lesson: a platform suite outside the release gate is not coverage; name every skipped suite in the output.

## P2

### LAW-04: A saved stylesheet starts transitions, against spec 021 R23
- Severity: P2
- File: `src/kit/ui/style/resolver.byn:703-712,882-884`; `docs/specs/021-live-reload/021-spec.md:99-101`
- Category: Bug
- Description: R23 says a new look applies at once, never blended, and that a save ends transitions under way at their end values. `Styler.setSheet` keeps `known` and `gens`, so the next run appends a `StyleMove` for every node with a transition, and `uiTransitionSync` blends old to new. `Ui.setSheet` (`src/kit/ui/control/ui.byn:674-676`) does not touch `transitions`. R23 also still says "Lawh has no CSS transitions". No kit look uses `transition` (SCL-023), so only app CSS shows this today.
- Proposed Fix: Clear `transitions` in `Ui.setSheet` and record no moves in the first styler run after a sheet swap. Update the R23 wording.
- Proposed Regression/Mutation Test + Lesson: In `tests/ui-set-sheet.test.byn`, swap between two sheets that differ in a transitioned background, once at rest and once mid-transition. Assert `activeAnimations() == 0` and the final colour in the first frame. Mutation: remove the clear. Lesson: a new feature checks the specs that say "if a later spec adds this".

### LAW-05: An open CommandPalette breaks enacted law L030
- Severity: P2
- File: `src/kit/ui/control/palette.byn:187-202,247-263`; `docs/laws/030-locale-change-equals-fresh-start.md`
- Category: Inconsistency
- Description: L030 says every visible text after a locale change equals a fresh start. The palette stores resolved titles and shows them as `Text.verbatim`, and its doc comment leaves `refresh` to the app. Until the app calls it, an open palette shows the old language. The L030 tests in `tests/laws-locale.test.byn` hold no palette. Calling `refresh` can also move the highlight (CW-22).
- Proposed Fix: Remember the locale the items were read in and refresh when it differs, keeping the highlighted command by id. Otherwise state the exception in L030.
- Proposed Regression/Mutation Test + Lesson: Open the palette over catalog-backed commands, change en to ar, run one frame, and compare the row texts with a palette opened in ar. Mutation: remove the automatic refresh. Lesson: a control that caches resolved text joins the L030 scene in the same change.

### LAW-06: L015, L016 and L021 never exercise the BiDi edits
- Severity: P2
- File: `tests/laws-edit.test.byn:92,136`; `tests/laws-text.test.byn:348`; `src/kit/ui/edit/field.byn:552-577`
- Category: Test-Gap
- Description: All three laws draw chords from `Bindings.all`. `insertControl`, `wrapIsolate` and the writing-direction commands have no binding (their keys are deferred in `docs/architecture/005-text-editing-defaults.md:76-86`), so no random sequence reaches them. `replaceMarks` rewrites `afterCaret` and `afterAnchor` of the last undo entry, which is the state L016 protects. Only the examples in `tests/bidi-input.test.byn` cover it.
- Proposed Fix: Add these commands to the L016 and L021 steps as direct calls beside the chords.
- Proposed Regression/Mutation Test + Lesson: Mutation: delete the two `undos[undos.length - 1]` assignments; a seeded undo-then-redo check must fail on caret or anchor. Lesson: an edit command with no key must be added to the edit laws by hand.

### LAW-07: Transition frames have no damage, idle or removal check
- Severity: P2
- File: `tests/transition.test.byn:99-188`; `src/kit/ui/control/transition.byn:157-196`
- Category: Test-Gap
- Description: The tests check values, wakes and active counts. None compares a mid-transition frame drawn by damage with a whole frame (L043), removes a node on its way (the `!ui.table.contains` branch), or turns reduced motion on midway.
- Proposed Fix: Add one seeded test over class toggles, ticks, node removals and a reduced-motion flip.
- Proposed Regression/Mutation Test + Lesson: `L043: transition frames drawn by damage equal whole frames`, plus `activeAnimations() == 0` and no further wakes once settled. Mutations: drop `movedIds.append(k.id)` in `uiTransitionSync`; drop the removed-node branch. Lesson: anything that changes paint without input needs a damage test and an idle test.

### LAW-08: L012 and L013 are enacted, but their statements are false
- Severity: P2
- File: `tests/laws-css.test.byn:25-28,99-125`; `docs/laws/012-no-silent-css.md`; `docs/laws/013-logical-only.md`
- Category: Test-Gap
- Description: SCL-006 and SCL-007 show declarations dropped with no diagnostic, and SCL-011 shows physical properties with no logical replacement named. The laws stay green because of their inputs. L012's seeded names omit `transition`, `box-shadow`, `backdrop-filter`, `border` and `text-overflow`, and its values have no three- or four-part radius. L013 uses a fixed table of 28 cases with no corner property such as `border-top-left-radius`, which `src/kit/css/properties.byn` does not list either.
- Proposed Fix: Build L012's names from the property and shorthand tables. Add the physical corner properties to L013 with a fix text pointing at `border-radius`. Fix the SCL findings.
- Proposed Regression/Mutation Test + Lesson: Assert that every entry of the property table was drawn at least once. Mutation: add a property whose parser returns nothing and reports nothing; L012 must fail. Lesson: a law over "every X" reads X from the code's table, not from a list typed in the test.

### LAW-09: 24 laws are proposed, so nothing gates them
- Severity: P2
- File: `docs/laws/` L023-L026, L034, L035, L038, L040, L042, L044, L046-L053, L057-L062
- Category: Test-Gap
- Description: `laws-check.js --run` gates enacted laws only. L023, L024, L025 and L057 have no test carrying their id. L058 to L062 have a proof, a check and named tests but are still proposed.
- Proposed Fix: Enact L058 to L062 if the owner agrees. For the four with no test, write one or record why the law waits.
- Proposed Regression/Mutation Test + Lesson: A static check listing proposed laws that already have tests, and proposed laws with none. Lesson: when a law's tests land, decide its status in the same change.

### LAW-10: Ten proposed laws would be miscounted when enacted
- Severity: P2
- File: `scripts/check-law.sh` (`declared=` line); for example `tests/control-grid-edit.test.byn:183`, `tests/control-textview-access.test.byn:175`, `src/kit/platform/windows/ime.test.byn`
- Category: Inconsistency
- Description: Declared count against substring count: L026 1/2, L040 1/2, L042 0/1, L044 4/5, L047 1/6, L048 0/3, L049 3/6, L050 3/6, L052 0/1, L053 1/2. Causes are prefixes such as `law L042:`, and for L047 tests under `src/`, which the script does not search.
- Proposed Fix: Rename to the accepted form and search `src` as well as `tests`.
- Proposed Regression/Mutation Test + Lesson: The comparison from LAW-02, applied to every law whatever its status. Lesson: same as LAW-02.

### LAW-11: Spec 015 contradicts decision 010, the code and itself
- Severity: P2
- File: `docs/specs/015-bidi-input/015-spec.md:2,49,82,91,148`; `docs/decisions/2026-12-19-010-logical-bidi-caret.md`
- Category: Inconsistency
- Description: The status is still "draft ... not yet reviewed or approved" though Phase 1 is merged (2e360072). R1 and A1 want neutral paragraphs to follow the field's default direction; decision 010 and the code use left-to-right. R3, R4, A3 and A4 want a split caret and visual movement, which decision 010 replaced. R10 items 1 and 6 test that older design. R10 also names `tests/bidi-ui-live.test.byn`, which does not exist. LTB-09 covers the missing R10 cases.
- Proposed Fix: Set the status to Phase 1 merged. Mark R3, R4, A3, A4 and the R1/A1 default-direction clauses as superseded by decision 010. Name the real test file.
- Proposed Regression/Mutation Test + Lesson: Test that `"123 !?."` resolves left-to-right in an Arabic window, citing decision 010. Mutation: pass the locale's direction as the default. Lesson: a decision that overrides a spec edits that spec in the same change.

### LAW-12: The design language says shipped CSS does not exist
- Severity: P2
- File: `docs/specs/011-standard-controls/011-design-language.md:39-40,660`; `work/todo.md:222`
- Category: Inconsistency
- Description: The table lists `box-shadow` and `transition` as not available, and the todo line says both are `notSupportedYet`. Both compile and draw (`tests/effects.test.byn`, `tests/transition.test.byn`). `border-radius` in the same table was updated. A reader writing a look would avoid working features.
- Proposed Fix: Move both to Available, with the limits of `transition`: opacity, background-color, border-color, color or all. Close the todo line except `animation`.
- Proposed Regression/Mutation Test + Lesson: A test that compiles one declaration for each name in the table's two columns and checks that it is accepted or refused to match. Lesson: adding a CSS property updates the design language table in the same change.

## P3

### LAW-13: Law id L059 means two different laws
- Severity: P3
- File: `docs/specs/021-live-reload/021-spec.md:87,146`; `021-plan.md:219`; `021-tasks.md:22`; `docs/laws/059-one-change-one-event.md`
- Category: Inconsistency
- Description: Spec 021 uses L059 for "a live look is the built look". The law file, from spec 020, is "one change, one event". The live-reload law has no file, so its claim is tracked nowhere.
- Proposed Fix: Give the live-reload law the next free number and a file, and correct the four references.
- Proposed Regression/Mutation Test + Lesson: A static check that a "proposed law L0NN" in a spec matches the title of that law file. Lesson: create the law file when the spec takes the number.

### LAW-14: New features have no changelog, doc or lesson entry
- Severity: P3
- File: `CHANGELOG.md:12`; `work/status/previous.md`; `docs/lessons/for-ai.md`
- Category: Inconsistency
- Description: I found no mention of `CommandPalette`, `SpellChecker` or `headerInset` in the docs (research excluded), work, changelog, README or AGENTS. An empty `[Unreleased]` follows the changelog's own rule (lines 6-7), but that rule sends merged work to `status/previous.md`, which still describes the macOS look integration.
- Proposed Fix: List the merged features in `previous.md` now and in the changelog at the 0.8.0 cut. Add `headerInset` to spec 017.
- Proposed Regression/Mutation Test + Lesson: At the cut, compare `feat(` commits since the last tag with the changelog section. Lesson candidates: LAW-04, LAW-05 and LAW-06. Section 6 of `for-ai.md` is at its cap of 10, so one must replace another or go in `for-ai-kit.md`.

### LAW-15: The pseudo-locale law cannot see untranslated palette groups
- Severity: P3
- File: `src/kit/ui/control/palette.byn:247-263`
- Category: Test-Gap
- Description: Every palette row text is `Text.verbatim`, including `item.group`, a raw app string. L027 accepts verbatim text by design, so an untranslated group name passes.
- Proposed Fix: Carry title and group as `Text` and resolve them in the label.
- Proposed Regression/Mutation Test + Lesson: Open a palette under a pseudo-locale with a literal group name and expect an L027 report. Mutation: wrap the group in `verbatim`. Lesson: `Text.verbatim` is for user data, not for text already resolved.

### LAW-16: Random laws guard against vacuity only with `ran > 0`
- Severity: P3
- File: `tests/laws-edit.test.byn:127,256`; `tests/laws-text.test.byn:405`; `tests/laws-ax.test.byn:376`
- Category: Test-Gap
- Description: `ran` counts steps taken, not steps that changed anything, so sequences that degrade to no-ops still pass. L011 already does better with `busy > 300`.
- Proposed Fix: Count the steps that changed text, caret or tree, and assert a floor.
- Proposed Regression/Mutation Test + Lesson: Mutation: make `TextField.handle` return at once; L021's random part must fail on the floor. Lesson: a fuzz law counts effects, not iterations.

### LAW-17: Seeded edits for L001 and L002 never draw uneven corners
- Severity: P3
- File: `src/kit/ui/testkit/edits.byn:68`; `src/kit/ui/testkit/scenes.byn:14,125`
- Category: Test-Gap
- Description: The random scene sets one `radius` and has no `corners` field. Per-corner drawing is covered by one fixed box and a four-step damage test in `tests/effects.test.byn`, without clipping, overlap or movement.
- Proposed Fix: Add `corners` to `Look` and draw it at random in the insert and paint edits.
- Proposed Regression/Mutation Test + Lesson: L001 and L002 over the extended scene. Mutation: leave `corners` out of the paint comparison, so a corner change records no damage. Lesson: a new paint field joins `Look` in the same change.

### LAW-18: L035 and L036 never vary `headerInset`
- Severity: P3
- File: `tests/control-grid-setters.test.byn:316`; `tests/control-grid-geometry.test.byn:83`; `tests/control-grid-paint.test.byn:408`
- Category: Test-Gap
- Description: The feature's own tests are sound: paint in both directions (`control-grid-paint.test.byn:333`), fitted width (`control-grid-header.test.byn:178`) and the default. No test changes the inset through `setColumns` on a live grid and compares it with a fresh one.
- Proposed Fix: Draw random insets in the L035 and L036 columns.
- Proposed Regression/Mutation Test + Lesson: Mutation: skip `state.insets` when columns are set again; L035 must fail. Lesson: a new `GridColumn` field joins the L035 generator.

### LAW-19: The `SpellChecker` range rule has no law
- Severity: P3
- File: `src/kit/platform/spell.byn` (`SpellRange.fromUnits`, `spellCheck`); `tests/platform-spell.test.byn:25-45,152`
- Category: Test-Gap
- Description: Examples cover emoji, harakat, a byte order mark, NSNotFound, ignoring and the real macOS checker. The general rule, that ranges are ascending, non-empty and on character boundaries, is not tested over random text. The macOS test also skips its English or Arabic part silently when that dictionary is missing, so it can pass having checked neither.
- Proposed Fix: Add a seeded range test over the torture corpus, and print a line when a dictionary is missing.
- Proposed Regression/Mutation Test + Lesson: For random text, each scalar's UTF-16 range must map to exactly that scalar's bytes. Mutation: use `offsets[start] + length` as the end. Lesson: a test that may skip says so in its output.

### LAW-20: Small stale references
- Severity: P3
- File: `docs/laws/064-focus-is-never-lost.md:24,28`; `docs/specs/009-text-field-engine/009-spec.md:36`; `work/todo.md:15`
- Category: Inconsistency
- Description: L064's proof notes quote titles that start `023 LB:`; the tests now start `L064: 023 LB`. Spec 009 calls the writing-direction commands deferred; only their keys are. The todo line on Windows follow-ups predates 267777df.
- Proposed Fix: Correct the titles and the spec line. Rerun the Windows UI suite, then close or update the todo line.
- Proposed Regression/Mutation Test + Lesson: A static check that each test title quoted in a law file exists. Lesson: renaming a law test updates its proof notes.

## Coverage of the 0.8.0 features

| Feature | Tests | Law coverage | Gap |
|---|---|---|---|
| Per-corner `border-radius` | `effects.test.byn` | L043, one fixed box | LAW-02, LAW-08, LAW-17 |
| CSS `transition` | `transition.test.byn` | none | LAW-04, LAW-07, LAW-12 |
| BiDi input Phase 1 | `bidi-input.test.byn` | not reached by L015, L016, L021 | LAW-06, LAW-11 |
| macOS spell checker | `platform-spell.test.byn` | none | LAW-19 |
| CommandPalette | `palette.test.byn` | conflicts with L030 | LAW-05, LAW-15 |
| `GridColumn.headerInset` | grid header, paint and types tests | not varied in L035, L036 | LAW-18 |
| Windows UI | `windows-ui-check.sh` | not in the release gate | LAW-03 |

## Limits
- The bodies of the L019, L022, L027, L028, L029, L032 and L033 tests were not read in full; only their names and proof notes were checked.
- Enacted laws proved in grid, text view and sort tests (L036, L037, L041, L045, L054 to L056) were checked for existence and naming, not for strength. Their law files record no run mutation.
