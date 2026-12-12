# 008 Localization

Lawh's built-in localization (spec 012): message catalogs per BCP 47 locale, resolved through a fallback chain, with CLDR plural, number and date data. This file records the decisions and, below, what the feature costs.

## Cost (R12)

Measured with `scripts/budget-macos.sh --compare <before-dir>`, where `<before-dir>` is a checkout of 06328c5 (dev before any spec 012 code). Results: `budget/2026-12-13-8f6c9ae-l10n.json`, on MacBookPro18,2 (Apple M1 Max), macOS 26.6.2 (25G83), Bayān 0.5.3. The run's `uncommitted_changes` is `true`: the script and tool changes were not yet committed when it ran; re-run after committing to refresh it. Before and after runs were interleaved, with one untimed warm-up run of each binary.

The window first frame is the wall time of `window --snapshot` (10 runs, median and p95). It is a coarse end-to-end number: launch, PNG encoding and disk are included, so it is not an attribution of catalog cost. Pipeline.frame is `budget frame <nodes> 30`, whole invocations alternated 5 times, the median of the 5 medians and of the 5 p95s.
| Metric | Before | After | Delta |
| --- | --- | --- | --- |
| Binary size, window demo | 467,688 B | 467,816 B | +128 B (0.0%) |
| Binary size, bidi-caret demo | 425,496 B | 425,640 B | +144 B (0.0%) |
| Window first frame, median | 83.796 ms | 78.871 ms | -4.925 ms (-5.9%) |
| Window first frame, p95 | 89.654 ms | 92.944 ms | +3.290 ms (+3.7%) |
| Window peak resident size | 51,068,928 B | 51,085,312 B | +16,384 B (0.0%) |
| Pipeline.frame 100 nodes, median | 0.103 ms | 0.104 ms | +0.001 ms (+1.0%) |
| Pipeline.frame 100 nodes, p95 | 0.133 ms | 0.128 ms | -0.005 ms (-3.8%) |
| Pipeline.frame 1000 nodes, median | 0.908 ms | 0.927 ms | +0.019 ms (+2.1%) |
| Pipeline.frame 1000 nodes, p95 | 0.986 ms | 0.979 ms | -0.007 ms (-0.7%) |

Message lookup (after tree only; `budget lookup <messages> 30`: an app catalog of N plain and N one-argument messages, 30 samples of 10,000 lookups each, ids cycling through the catalog, median ns per lookup):

| Messages of each kind | `resolve`, plain | `resolve`, one argument | `shown`, plain |
| --- | --- | --- | --- |
| 10 | 44.823 ns | 307.619 ns | 38.200 ns |
| 1,000 | 53.669 ns | 394.125 ns | 46.829 ns |
| 10,000 | 90.200 ns | 520.183 ns | 80.196 ns |
| Ratio 10,000 / 10 | 2.012 | 1.691 | 2.099 |

Lookup did grow with catalog size here: plain and `shown` lookups at 10,000 messages took about 2.0 and 2.1 times as long as at 10, the one-argument lookup 1.7 times. The cause was not investigated.

### Budgets

Recorded, not yet enforced. Each budget is the after value rounded up with a margin: +20% for timings, which vary run to run; +5% for binary size and resident size, which are stable between runs.

| Metric | Budget |
| --- | --- |
| Binary size, window demo | 491,207 B (+5%) |
| Binary size, bidi-caret demo | 446,922 B (+5%) |
| Window first frame, median | 95 ms (+20%) |
| Window first frame, p95 | 112 ms (+20%) |
| Window peak resident size | 53,639,578 B (+5%) |
| Pipeline.frame 100 nodes, median / p95 | 0.125 ms / 0.154 ms (+20%) |
| Pipeline.frame 1000 nodes, median / p95 | 1.113 ms / 1.175 ms (+20%) |
| Lookup at 10,000 messages | within 2x of 10 messages |

The lookup budget is not met by the measurement above for plain `resolve` (2.012x) and `shown` (2.099x); the one-argument lookup meets it (1.691x).

To measure against these: `BAYAN="$(bash scripts/install-bayan.sh)" bash scripts/budget-macos.sh --compare <before-dir>`.

R12's "catalogs outside the chain are not loaded" is not measured here, and no test in `tests/` asserts it (searched `tests/locale-*`, `tests/l10n-*`); it is noted in `work/todo.md`.
