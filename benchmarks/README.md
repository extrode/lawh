# Benchmarks

Every bench and comparison run keeps its numbers here, so a later run can be compared to an earlier one: to see how
much Lawh and its apps improved, and to catch a test that is biased (a rival's number that moves when nothing of
theirs changed).

| Path | Holds |
|---|---|
| `runs/YYYY-MM-DD-<suite>.jsonl` | Raw results, one JSON object per line. Append-only: a re-run the same day appends rows with a new `run` id |
| `reports/YYYY-MM-DD-<suite>.md` | The human report for that run: setup, table, rival settings, hands-on notes, what changed since last time |

Suites: `parity` (spec 016), `editor` (docs/architecture/014), `grid` (docs/architecture/015), `perf` (perf-check),
and more as they come.

## Row format

```json
{"run":"2026-12-18T15:10-a","date":"2026-12-18","suite":"editor","case":"open-200mb","app":"zed","app_version":"0.80 (Zed Mini, local build)",
 "metric":"open_ms","value":10700,"unit":"ms","stat":"median","n":1,"commit":"a461bb3","host":"m1max-64g","load1":40.2,
 "settings":"default settings, no extensions","notes":""}
```

- `app` is the product (`lawh-gallery`, `midad`, `appkit-twin`, `zed`, ...). `commit` is Lawh's commit, `app_version`
  the rival's.
- `stat` is `median`, `p95`, `max`, `mean` or `single`. Give `n`.
- `load1` is `uptime`'s 1-minute load when the run started. A row taken with `load1` over 8 is marked noisy by the
  compare script.
- `settings` says how the app was set up, for fairness (see AGENTS.md, "Fair rivals").

## Compare

`node scripts/bench-compare.mjs <suite> [run-a] [run-b]`: per app and metric, the two values and the change. Without
run ids it compares the two latest runs.

## Known contamination

- **2026-12-18, about 17:00–22:00:** the owner was using the machine while screen benchmarks ran. Their apps took the
  front and their keys reached test editors. This affects runs `2026-12-18-r2` (editor) and the parity and resize runs
  of that evening. Medians stand. Treat p95 and max as upper bounds, and re-run on an idle machine before quoting.
  Details: `docs/handoffs/2026-12-18-session-report.md`, section 2.
- **2026-12-27, about 12:41–13:40:** the spec 020 screen runs. The owner's input was seconds old at some checks (14 s
  before the 12:47 key probe), and by 13:25 the screen was locked. No parity numbers were taken. The key probe posts to
  its own process and checks before each key that its window is key; its readings stand.
- **2026-12-27, 14:01–14:15:** spec 020 T35. The last input was 0–7 s old at most checks between scripts; the
  scripts' own posted events may count, so whether the owner was typing isn't known. Don't compare these parity times. The AX lines and frames don't depend on it.
