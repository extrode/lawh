# 008 Localization

Lawh's built-in localization (spec 012): message catalogs per BCP 47 locale, resolved through a fallback chain, with CLDR plural, number and date data. This file records the decisions and, below, what the feature costs.

## Adding a message

The kit's own catalog is `src/kit/locales/en.ftl`. An app has its own `en.ftl` and its own generated file. The steps below use the kit's paths.

1. Add the message to `src/kit/locales/en.ftl`, with a comment line above it that says where it appears and any length limit, as the existing entries do. Group it under a `##` heading.
2. Write the id in lowercase words joined by `-`, for example `dialog-ok`. The generated accessor is the id in camel case, `Msg.dialogOk`. Two ids that give one accessor name are an error. An id with a `-` is also a possible override of a kit message (see "Overriding a kit message").
3. For an argument, write `{ $name }` in the message. An argument is a number when it is the selector of a plural select or the variable of `NUMBER(...)`, and text otherwise. A `# @arg name: number` (or `text`) line in the comment sets it. One argument gives `Msg.<name>(value)`. Two or more give a generated struct `Msg<Name>Args`, which has no defaults, so a missing argument does not compile.
4. Regenerate: `bayan run tools/l10n/compile.byn -- --source src/kit/locales/en.ftl --out src/kit/l10n-gen.byn --space kit --localizations src/kit/localizations.txt --overlay <each other .ftl in src/kit/locales>`. `tools/l10n/watch.byn` regenerates on every save, but it takes only `--source`, `--out`, `--overlay`, `--use`, `--library` and `--prefix`. It has no `--space` or `--localizations`, so it cannot write the kit's generated file or `localizations.txt`: use `compile.byn` for the kit.
5. Check: `bash scripts/l10n-check.sh`. It fails on a catalog error and on a stale `src/kit/l10n-gen.byn` or `src/kit/localizations.txt`. Never edit `l10n-gen.byn` by hand.
6. In code, pass the result of `Msg.dialogOk()` wherever a control takes a `Text`. Do not pass a string. For user data or an identifier, use `Text.verbatim(s)`. Law L027 fails any shown or announced text that is neither.

A message that a locale lacks is reported (`report:`), not an error, and shows the next catalog in the chain. A message found in no catalog shows `⟦id⟧` in development. In release it shows the source text compiled in, or the bare id if that has no such message either.

## Adding a language

1. Copy `src/kit/locales/en.ftl` to `src/kit/locales/<tag>.ftl`. The file name without `.ftl` is the locale: a BCP 47 tag such as `de`, `fr` or `zh-Hant`. `_` is read as `-`. A name that is not a tag, or two names that are the same tag once normalized, is an error.
2. Translate the messages. Keep the ids. Leave out a message to fall back to the source text, or the chain (the compiler reports it). A translation must not use an argument the source does not declare, nor declare it as text (law L029), and must not have an id the source lacks.
3. Regenerate with the command in "Adding a message", adding `--overlay src/kit/locales/<tag>.ftl`. `src/kit/localizations.txt` is rewritten: it lists the source and every catalog tag, sorted, one per line. A bundler reads it for the app's languages.
4. Run `bash scripts/l10n-check.sh`. `scripts/l10n-check.sh` passes every file in `src/kit/locales/` except `en.ftl` as an overlay, so a new file needs no edit to the script.
5. An app loads the catalog files at run time with `Catalogs.addSource(file, as: text, for: tag, at: space)` and gives the window `Ui.setCatalogs`. A file that is missing, truncated or not UTF-8 falls back through the chain and is reported once (`Catalogs.takeReports`). `bash scripts/catalog-load-check.sh` tests that.

Today `src/kit/locales/` holds only `en.ftl` and `src/kit/localizations.txt` holds only `en`: no other language is shipped yet.

## Adding a regional overlay

A regional overlay is an ordinary catalog file named for a region, for example `src/kit/locales/de-AT.ftl` over `de`. Add it as in "Adding a language", but put in it only the messages that differ. There is no other mechanism.

The fallback chain (`LocaleChain.build`, `src/kit/locale/chain.byn`) lists the preferred locale first, then its CLDR parent or, when CLDR lists none, the tag with its last subtag dropped, and ends with the source language. For `de-AT` it is `de-AT`, `de`, `en`. A message is taken from the first catalog in the chain that has it, so `de-AT.ftl` wins where it has the message and `de.ftl` answers for the rest. The chain stops where the likely script changes, so `zh-Hant-HK` never reaches `zh`.

## Running under pseudo-locales

Two pseudo-locales exist (`src/kit/locale/pseudo.byn`):

- `en-XA`, accent: each ASCII letter that has an accented look-alike is replaced, the text is put in brackets and filler is added before the closing bracket: about +100% under 10 characters, +35% up to 50, +20% above.
- `ar-XB`, right to left: the text starts with RLM and each run is wrapped in RLO..PDF, so it shows mirrored and the layout runs right to left. No letter changes.

Argument values, which sit between FSI and PDI, are not changed under either, and `Text.verbatim` text is not changed.

To run a UI test under one:

1. Import `kit.ui.testkit` and call `UiPseudoAudit.start(ref ui, as: .accent)` (or `.rightToLeft`). It sets the locale of the `Ui` to `en-XA` (or `ar-XB`) and keeps its catalogs. `.none` is plain `en` and checks only overflow.
2. After each frame, call `audit.after(ref ui, through: ref platform)`.
3. Read `audit.findings`. A finding is `untransformed` (a shown or announced text that is neither a transformed message nor verbatim, so a plain string got through) or `overflow` (a label wider or taller than its box by more than 0.5 points). `tests/ui-pseudo.test.byn` is an example.

An app can also pass `Locale.of(["en-XA"], to: "en", as: "en-US")` to `Ui.setLocale` to look at it by hand. There is no command-line flag for a pseudo-locale.

## Overriding a kit message

An app can change the wording of a kit message without editing the kit.

1. Add an entry `<space>-<id>` to the app's own `en.ftl` (or another app catalog), where `<space>` is the kit's namespace, `kit`, and `<id>` is the kit message id: `kit-dialog-ok = Okay`. Fluent ids cannot hold a dot, so it is not `kit.dialog-ok`.
2. Pass the kit's catalog to the app's compile step with `--library src/kit/locales/en.ftl --prefix kit`. The compiler then errors on an override of an unknown message or with an incompatible argument.
3. Run `bash scripts/l10n-check.sh`. It has one compile line, for the kit; an app package adds its own line (the script says so).

At each tag of the chain the app's overrides are tried first, then the kit's catalogs at that tag. An `en-GB` override therefore does not hide the kit's `en` for `en-US`. Namespaces keep two packages' ids apart: a text is found only in catalogs of its own namespace.

## Live locale change

When the system languages change while the app runs, `Ui.changeLocale` plans a load under a new generation, a loader fiber owned by the run loop reads the chain's catalogs and yields between files, and `Ui.applyLocale` swaps locale and catalogs with one relocalize at the start of the next frame, dropping any load whose generation is stale. Fibers in Bayān 0.5.3 do not yield inside a file read, so until spec 013 a single slow read can still stall a frame.

## Cost (R12)

Measured with `scripts/budget-macos.sh --compare <before-dir>`, where `<before-dir>` is a checkout of 06328c5 (dev before any spec 012 code). Results: `budget/2026-12-13-27d63b2-l10n.json` (`uncommitted_changes: false`), on MacBookPro18,2 (Apple M1 Max), macOS 26.6.2 (25G83), Bayān 0.5.3. Before and after runs were interleaved, with one untimed warm-up run of each binary. An earlier run, `budget/2026-12-13-8f6c9ae-l10n.json`, was taken with uncommitted changes and without the look row; it is kept as history.

The window and bidi-caret demos do not import `kit.locale`, so their size delta does not include the catalog or the CLDR tables. `driver/look` links `kit.ui.control` and `kit.locale`, so its row is the size cost of the feature. Its source differs between the two trees: the before tree's look passes strings, the after tree's passes `Text`.

The window first frame is the wall time of `window --snapshot` (10 runs, median and p95). It is a coarse end-to-end number: launch, PNG encoding and disk are included, so it is not an attribution of catalog cost. Pipeline.frame is `budget frame <nodes> 30`, whole invocations alternated 5 times, the median of the 5 medians and of the 5 p95s.

| Metric | Before | After | Delta |
| --- | --- | --- | --- |
| Binary size, window demo | 467,688 B | 467,816 B | +128 B (0.0%) |
| Binary size, bidi-caret demo | 425,496 B | 425,640 B | +144 B (0.0%) |
| Binary size, driver/look | 1,502,056 B | 1,993,064 B | +491,008 B (+32.7%) |
| Window first frame, median | 90.995 ms | 91.371 ms | +0.376 ms (+0.4%) |
| Window first frame, p95 | 93.214 ms | 97.670 ms | +4.456 ms (+4.8%) |
| Window peak resident size | 51,036,160 B | 51,200,000 B | +163,840 B (+0.3%) |
| Pipeline.frame 100 nodes, median | 0.101 ms | 0.103 ms | +0.002 ms (+2.0%) |
| Pipeline.frame 100 nodes, p95 | 0.112 ms | 0.116 ms | +0.004 ms (+3.6%) |
| Pipeline.frame 1000 nodes, median | 0.838 ms | 0.846 ms | +0.008 ms (+1.0%) |
| Pipeline.frame 1000 nodes, p95 | 0.931 ms | 0.940 ms | +0.009 ms (+1.0%) |

Message lookup (after tree only; `budget lookup <messages> 30 [<distinct>]`: an app catalog of N plain and N one-argument messages, 30 samples of 10,000 lookups each, ids cycling through the catalog or through its first `<distinct>` ids, median ns per lookup):

| Catalog, ids cycled | `resolve`, plain | `resolve`, one argument | `shown`, plain |
| --- | --- | --- | --- |
| 10 messages, all 10 | 37.006 ns | 302.977 ns | 29.765 ns |
| 1,000 messages, all 1,000 | 51.258 ns | 380.106 ns | 41.967 ns |
| 10,000 messages, all 10,000 | 89.035 ns | 474.790 ns | 64.910 ns |
| 10,000 messages, first 10 | 37.910 ns | 299.219 ns | 30.706 ns |
| Ratio, 10,000 all / 10 | 2.406 | 1.567 | 2.181 |
| Ratio, 10,000 first 10 / 10 | 1.024 | 0.988 | 1.032 |

Catalog size does not change the cost of a lookup: the same 10 ids cost the same in a 10,000-message catalog as in a 10-message one (ratio 0.99 to 1.03). The slower lookups when all 10,000 ids are cycled come from the working set, 10,000 distinct messages and their index entries, not from the catalog's size.

### Budgets

Recorded, not yet enforced. Each budget is the after value rounded up with a margin: +20% for timings, which vary run to run; +5% for binary size and resident size, which are stable between runs.

| Metric | Budget |
| --- | --- |
| Binary size, window demo | 491,207 B (+5%) |
| Binary size, bidi-caret demo | 446,922 B (+5%) |
| Binary size, driver/look | 2,092,718 B (+5%) |
| Window first frame, median | 110 ms (+20%) |
| Window first frame, p95 | 118 ms (+20%) |
| Window peak resident size | 53,760,000 B (+5%) |
| Pipeline.frame 100 nodes, median / p95 | 0.124 ms / 0.140 ms (+20%) |
| Pipeline.frame 1000 nodes, median / p95 | 1.016 ms / 1.128 ms (+20%) |
| Lookup, 10,000 messages first 10 / 10 messages | 1.24 (+20% on the largest measured ratio, 1.032) |
| Lookup, 10,000 messages all / 10 messages | 2.89 (+20% on the largest measured ratio, 2.406) |

To measure against these: `BAYAN="$(bash scripts/install-bayan.sh)" bash scripts/budget-macos.sh --compare <before-dir>`.

R12's "catalogs outside the chain are not loaded" is not measured here, and no test in `tests/` asserts it (searched `tests/locale-*`, `tests/l10n-*`); it is noted in `work/todo.md`.
