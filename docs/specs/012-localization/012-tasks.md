# 012 — Tasks
Plan: ./012-plan.md

Laws: the spec's L-a..L-d are L027-L030 here (L023-L026 are spec 011's).

- [x] T1 Locale tags — files: `src/kit/locale/tag.byn`, `tests/locale-tag.test.byn` — covers: R2 — done when: BCP 47
  parse, case normalization and maximize/minimize pass tests against a hand-written likely-subtags fixture
  (`testdata/cldr/fixture/`); malformed tags rejected with a reason.
- [x] T2 CLDR data: fetch and generate — files: `scripts/fetch-cldr.sh`, `tools/l10n/gen-cldr.byn`,
  `src/kit/locale/cldr-gen.byn`, `scripts/l10n-check.sh` (freshness part) — covers: R2, R3, R4, R12 — done when: the
  owner OKs the download (file, source, size); vendored files match `SHA256SUMS`; generated plural rules, parents and
  likely subtags are byte-identical on a fresh run; generated size recorded. Until the OK, T1/T3/T4 use the fixture.
  Record: owner OK'd the download in chat on 2026-12-12 (four files, about 325 KB, `raw.githubusercontent.com/unicode-org/cldr-json/49.0.0/cldr-json/cldr-core/supplemental/`: plurals, ordinals, parentLocales, likelySubtags); generated `src/kit/locale/cldr-gen.byn` is 298,614 bytes.
- [x] T3 Fallback chain — files: `src/kit/locale/chain.byn`, `tests/locale-chain.test.byn` — covers: R3 — done when:
  R3's acceptance (en-AU → en-001 → en; en-GB without en-001; zh-Hant-HK never uses zh-Hans) passes, plus a property
  test over every preference list drawn from the tag table.
- [x] T4 Plural categories — files: `src/kit/locale/plural.byn`, `tests/locale-plural.test.byn` — covers: R4 — done
  when: cardinal and ordinal categories for en, ar, ru, pl, fr, ja match CLDR's sample numbers (Arabic 0, 1, 2, 3, 11,
  100 each pick their form).
- [x] T5 Fluent subset parser — files: `tools/l10n/fluent.byn` (shared as `src/kit/locale/fluent.byn`),
  `tests/locale-fluent.test.byn` — covers: R5, R6 — done when: messages, attributes, terms, comments, select
  expressions, placeables and span tags parse; every syntax error gives file, line and column; nesting depth and file
  size are bounded; bidi control characters in a translation are reported.
- [x] T6 Run-time catalog and resolution — files: `src/kit/locale/catalog.byn`, `src/kit/locale/text.byn`,
  `tests/locale-catalog.test.byn` — covers: R1, R3, R4, R9, R11, R12 — done when: `Text` (message | verbatim) and
  `Locale` exist; lookup is id-indexed; select on plural and on any string argument works; arguments are
  FSI/PDI-isolated; spans come out as named runs; a missing message shows the marked name (dev) or source text
  (release); a no-argument message allocates nothing: shown by the compiler (the lookup is declared without
  `uses alloc`), and a test times lookups on a small and a 10,000-message catalog and fails if the large one costs
  more than 2x the small one per lookup.
  Record: owner decided 2026-12-12 (chat, "use the recommendations"): Bayān 0.5.3 has no allocation counter, so the
  compiler's effect check is the proof for "allocates nothing"; a measured test is added when Bayān gets a counter
  (todo line).
- [x] T7 Formats interface — files: `src/kit/locale/formats.byn`, `src/kit/platform/platform.byn` (fake table),
  `tests/locale-formats.test.byn` — covers: R2, R4 — done when: number, currency, date, time, list, relative time
  through `Formats`; the fake gives exact `en`, `de-DE`, `ar` output; R2's acceptance ("1.234 files" with format
  locale de-DE) passes.
  Record: owner decided 2026-12-12 (chat): T7 is judged on the plain-string checks; the "1.234 files" acceptance
  moved to T6b.
  Record: owner OK'd a second download in chat on 2026-12-12 (18 files, 1,031,461 bytes,
  `raw.githubusercontent.com/unicode-org/cldr-json/49.0.0/cldr-json/{cldr-dates-full,cldr-numbers-full,cldr-units-full,cldr-misc-full}/main/{en,de,ar}/`:
  ca-gregorian, dateFields, numbers, currencies, units, listPatterns), vendored in `testdata/cldr/49.0.0/main/`;
  the fake's `en`, `de`, `ar` strings must trace to these files.
- [x] T6b Message and format wiring — files: `src/kit/locale/catalog.byn`, `tests/locale-catalog.test.byn` — covers:
  R2 — done when: with messages in `de` and format locale `de-DE`, "{ $count } files" gives "1.234 Dateien"; with
  messages in `en` and format locale `de-DE` it gives "1.234 files"; with `en`/`en-US`, "1,234 files".
- [x] T8 Message compiler and generated accessors — files: `tools/l10n/compile.byn`, `src/kit/l10n-gen.byn`,
  `tests/l10n-compile.test.byn` — covers: R1, R5, R6, R8 — done when: `Msg.<name>(args)` generated per source message
  with argument types; every R6 hard error and report has a fixture test; R6's acceptance (unknown name fails with
  name, file, line; Russian translation without `{count}` passes).
  Record (2026-12-12): a translation that uses an undeclared or text-as-number argument is a compile error, per enacted L029, over R6's "report" wording. Messages with 2+ arguments take a generated `Msg<Name>Args` struct with no defaults, so a missing argument fails the build (BYN2109).
- [x] T9 Watch and check scripts — files: `tools/l10n/watch.byn`, `scripts/l10n-check.sh` — covers: R5, R6 — done
  when: saving a catalog regenerates within a second; `l10n-check.sh` fails a stale generated file and any R6 error;
  wired into the checks listed in `AGENTS.md`'s finishing steps via `docs/conventions.md`.
- [x] T10 Kit catalog — files: `src/kit/locales/en.ftl`, `src/kit/l10n-gen.byn` — covers: R1 — done when: every
  user-visible kit word (status bar name, edit-menu titles, accessibility names, dialog buttons) is a message with a
  translator note.
- [x] T11a Compiled source catalog — files: `src/kit/locale/compile.byn`, `src/kit/l10n-gen.byn` — covers: R1, R3 —
  done when: the generated `Msg.sourceCatalog()` embeds the source `.ftl`; a release `Catalogs` with it resolves kit
  messages to source text. Record: added 2026-12-12 while preparing T11 (nothing fed `addCompiled`).
- [x] T11 Controls take `Text`: labels, buttons, checkbox, status — files: `src/kit/ui/control/ui.byn`,
  `status.byn`, demos and tests that call them — covers: R1 — done when: `label`, `button`, `checkbox`, `setText`,
  `statusBar`, `setStatus` take `Text`; a plain string there fails to compile (negative compile test); all tests pass.
  Record: `statusBar` takes `as Text text` (Bayān needs a particle label there); check: `scripts/check-text-params.sh`.
- [x] T12 Controls take `Text`: names and commands — files: `ui.byn` (`icon`, `image`, `canvas`, `textField`,
  `textArea` names), `command.byn` — covers: R1 — done when: accessible names and command titles are `Text`; all
  tests pass.
- [x] T13 Late resolution in the node table — files: `src/kit/ui/node/`, `src/kit/ui/control/ui.byn` — covers: R7 —
  done when: nodes store `Text`; a resolve step before layout fills strings; `Table.relocalize()` marks every text node
  and the direction root dirty; a test swaps en → fake ar and sees every text change with focus on the same node.
- [x] T14 Direction — files: `src/kit/ui/layout/`, `src/kit/ui/control/icon.byn`, `focus.byn`, list and scroll key
  handlers — covers: R9 — done when: rtl locale flips the root; per-node `direction: ltr|rtl|auto`; icons declare
  `mirrors`; left/right navigation mirrors in rtl; tests for each.
- [x] T15 Pseudo-locales — files: `src/kit/locale/pseudo.byn`, `tests/locale-pseudo.test.byn` — covers: R10 — done
  when: accent pseudo lengthens per R10's bands, keeps arguments and verbatim text; rtl pseudo wraps in RLM/RLO
  markers; both selectable as locales.
- [x] T16 Pseudo-locale UI runs — files: `src/kit/ui/testkit/`, `tests/ui-pseudo.test.byn` — covers: R1, R10 — done
  when: `UiTest` runs a suite under a pseudo-locale and reports untransformed unmarked text (frames and accessibility
  tree) and text overflowing its box; R10's acceptance (fixed-width label overflow reported) and R1's (gallery under
  accent pseudo) pass.
- [x] T17 Packages and overrides — files: `src/kit/locale/catalog.byn`, `tools/l10n/compile.byn` — covers: R8 — done
  when: kit and app catalogs live in separate namespaces; an app `kit.<id>` override at en-GB is used for en-GB and does
  not hide the kit's en for en-US; override with mismatched arguments fails compile.
- [ ] T18 macOS preferences and live change — files: `src/kit/platform/macos/`, `src/kit/locale/text.byn` — covers:
  R2, R7 — done when: language list and region read from CFLocale; a locale-change notification posts an event; the
  new catalogs load in a spec 013 task (or, before 013's task API exists, on a fiber) and swap in one frame; the
  change is announced to VoiceOver; a real-window driver script switches en → ar and checks text, direction and focus.
- [ ] T19 Hot reload of catalogs — files: `src/kit/locale/catalog.byn`, the T3p watch hook of spec 011 — covers: R7,
  R11 — done when: saving an `.ftl` updates the running app; a broken file keeps the last good catalog and shows a
  development diagnostic with file and line. Depends on 011 T3p; if T3p is not merged, this task waits.
- [x] T20 Corrupt and missing catalogs at run time — files: `src/kit/locale/catalog.byn` — covers: R11 — done when: a
  truncated catalog file falls back and is reported once; the app starts (R11 acceptance).
- [x] T21 XLIFF 2.0 exchange — files: `tools/l10n/xliff.byn`, `tests/l10n-xliff.test.byn` — covers: R13 — done
  when: export and import keep notes, comments, placeholders and select branches; a six-branch plural round-trips
  losslessly; entities and DTDs rejected on import.
- [ ] T22 Bundle localizations list — files: `tools/l10n/compile.byn` (emit `localizations.txt`), test — covers: R14 —
  done when: the list of catalog tags is emitted for a bundler; `work/todo.md` has a line to attach it to
  `CFBundleLocalizations` when Lawh gets an app bundler.
- [ ] T23 Cost measurement — files: `tools/budget/`, `docs/architecture/<next>-localization.md` — covers: R12 —
  done when: startup, frame and binary size are measured before and after (kit catalog + CLDR tables), budgets set from
  the measurement and recorded.
- [ ] T24 Docs and rule — files: `docs/architecture/<next>-localization.md`, `docs/constitution.md` — covers: R1,
  R5 — done when: how to add a message, a language and a regional overlay, and how to run under pseudo-locales, are
  written; the constitution says interface text is `Text`, never `string`.
- [x] T25 enact L027 Every shown or announced text is a catalog message or marked verbatim (L-a) — done when: owner
  sets `status: enacted`
- [x] T26 prove L027 via /prove (after T16) — done when: `laws-check.js --run` holds
- [x] T27 enact L028 Lookup never returns empty for any chain and source message (L-b) — done when: owner sets
  `status: enacted`
- [x] T28 prove L028 via /prove (after T6) — done when: `laws-check.js --run` holds
- [x] T29 enact L029 Every argument a translation uses is declared by its source with a compatible type (L-c) — done
  when: owner sets `status: enacted`
- [x] T30 prove L029 via /prove (after T8) — done when: `laws-check.js --run` holds
- [x] T31 enact L030 After any sequence of locale changes the UI equals a fresh start in the final locale (L-d) —
  done when: owner sets `status: enacted`
- [x] T32 prove L030 via /prove (after T13) — done when: `laws-check.js --run` holds
