# 008 Localization

Lawh's built-in localization (spec 012): message catalogs per BCP 47 locale, resolved through a fallback chain, with CLDR plural, number and date data. This file records the decisions and, below, what the feature costs.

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
