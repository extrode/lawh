# 009 buffer spike: benchmark results

Ported 2026-12-18 without its code: the piece table, rope, bench and tests are kept as tag
`archive/feat/009-buffer-spike` (Midad owns its buffer). Paths below name files on that tag. The "frees no heap
storage" finding is Bayān 0.5.1's; 0.5.5 frees plain locals (`docs/lessons/for-ai.md`).

Tool: `tools/edit/buffer-bench.byn`, run from the repo root as `"${BAYAN}" run tools/edit/buffer-bench.byn -- [--size MB] [--edits N] [--buffer piece|rope|string|all] [--seed S] [--out file]`.

## Machine

- CPU: Apple M1 Max
- hw.memsize: 68719476736
- Compiler: `/Users/sy/Developer/extrode.com/lawh/tmp/bayan-land-bin/bayan-stage1`
- Other sessions were running on the machine, so the 10 MB run was done twice and both are shown.

## Method and choices where the brief was silent

- Text: seeded xorshift64 (seed 1), 16 ASCII words, a space after each, "\n" once a line passes 80 bytes, and one word in 40 replaced by a 2-4 byte scalar (é, €, 中, U+1F600). 10 MB gives 10,485,764 bytes and 125,895 newlines.
- Times are from `clock_gettime_nsec_np(CLOCK_UPTIME_RAW)`, in microseconds with one decimal. Offset picking, the scalar-boundary bookkeeping and the random draws are outside the timers. "total" is the sum of the timed operations. W1's read pass includes counting "\n" in each 64 KB window.
- Scalar boundaries: Rope and StringBuffer panic on a read that splits a scalar, so the bench keeps a sorted list of the continuation-byte positions and updates it after every edit, instead of probing with reads. Inserted text is ASCII ("x"); deletes and replaces start and end on boundaries.
- W3 edit kind is drawn 1 in 3 each: insert 1-20 bytes, delete 1-20 bytes, replace (delete 1-20 and insert 1-20).
- W2: caret starts at the middle boundary and advances one byte per insert of "a".
- W4: 1,000 reads of about 80 bytes (start and end snapped to boundaries) after W3, on the buffer W3 left.
- "after" is `pieceCount()` for PieceTable and `nodeCount()` for Rope (live nodes, free list excluded).
- Memory: the buffers' stores and node lists are private fields, so their own byte count is not computable from outside. Not measured. Process peak RSS (`getrusage`, `ru_maxrss`, bytes) compiles and is reported; it is a high-water mark, so each row includes the rows before it, and it includes the generated text and the bench's own lists. Measured afterwards (2026-12-11, one buffer per process, `tmp/009-rss/`): Bayān v0.5.1 frees no heap storage on scope exit or field reassignment; only `clear()` and refill reuses it (probe: 800 KB list x 2000 rounds = 1.615 GB as a local or via `move`, 2.3 MB with `clear()`). PieceTable alone reaches 3.28 GB after 10,000 edits at 10 MB (and 3.17 GB at 1 MB): growth is quadratic, about 40 bytes x current piece count per edit, from the `head`/`tail` lists made per `replace` (`piece-table.byn:90-91`) and the old `pieces` dropped at `:120`. Rope alone: 273 MB after load at 10 MB, 345 MB after 10,000 edits, linear at about 3-3.6 KB per edit (rebuilt leaf strings and row lists). The fix for PieceTable is reusable `clear()`ed scratch lists; asked Bayān about freeing on the coordination board.
- StringBuffer: each edit leaves a full copy of the text allocated until exit (1 MB, 500 edits ends at 1.7 GB RSS). At 10 MB and 10,000 edits that is about 100 GB, so `all` skips it when size x edits > 20,000 and says so. It is shown at 1 MB / 500 edits, and at 10 MB with 100 edits as a separate run. The 60 s budget (10 min for the others) is enforced per workload but never triggered.

## Smoke run: --size 1 --edits 500

## W1 load (1 MB, 1048580 bytes)

| buffer | make µs | read pass µs | newlines counted |
| --- | ---: | ---: | ---: |
| PieceTable | 2395.3 | 3515.3 | 12588 |
| Rope | 647.3 | 2475.5 | 12588 |
| StringBuffer | 0.0 | 481.7 | 12588 |

## W2 sequential typing (500 inserts)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 0.0 | 1.3 | 3.6 | 28.7 | 3 pieces |
| Rope | 1.5 | 3.7 | 28.4 | 886.1 | 1182 nodes |
| StringBuffer | 142.5 | 185.8 | 225.6 | 72412.1 |  |

## W3 scattered edits (500 replaces)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 4.0 | 10.5 | 60.4 | 2289.3 | 840 pieces |
| Rope | 2.0 | 4.0 | 5.5 | 1109.1 | 1507 nodes |
| StringBuffer | 158.3 | 235.7 | 262.7 | 77911.7 |  |

## W4 paragraph reads (1000 reads of ~80 bytes after W3)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 0.7 | 1.6 | 3.8 | 695.6 |  |
| Rope | 0.3 | 1.5 | 4.6 | 317.3 |  |
| StringBuffer | 0.0 | 0.1 | 0.1 | 35.6 |  |

## Memory

| buffer | process peak RSS bytes after the run (cumulative over the buffers run before) |
| --- | ---: |
| PieceTable | 26804224 |
| Rope | 52674560 |
| StringBuffer | 1716322304 |

## Full run, 10 MB, 10,000 edits: run 1

## W1 load (10 MB, 10485764 bytes)

| buffer | make µs | read pass µs | newlines counted |
| --- | ---: | ---: | ---: |
| PieceTable | 23835.2 | 34282.6 | 125895 |
| Rope | 6469.6 | 27212.0 | 125895 |

## W2 sequential typing (10000 inserts)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 0.0 | 2.5 | 10.1 | 1188.6 | 3 pieces |
| Rope | 1.7 | 7.2 | 49.6 | 21608.1 | 11780 nodes |

## W3 scattered edits (10000 replaces)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 62.0 | 159.9 | 819.0 | 645093.0 | 16636 pieces |
| Rope | 3.2 | 7.9 | 226.8 | 35246.9 | 16896 nodes |

## W4 paragraph reads (1000 reads of ~80 bytes after W3)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 4.2 | 11.5 | 50.5 | 4655.5 |  |
| Rope | 0.8 | 2.4 | 5.6 | 816.9 |  |

## Memory

| buffer | process peak RSS bytes after the run (cumulative over the buffers run before) |
| --- | ---: |
| PieceTable | 3282436096 |
| Rope | 3577217024 |

StringBuffer skipped: its 10000 edits would keep 100000 MB of copies; run with --buffer string and fewer --edits.


## Full run, 10 MB, 10,000 edits: run 2

## W1 load (10 MB, 10485764 bytes)

| buffer | make µs | read pass µs | newlines counted |
| --- | ---: | ---: | ---: |
| PieceTable | 24204.8 | 34195.7 | 125895 |
| Rope | 6657.3 | 26658.7 | 125895 |

## W2 sequential typing (10000 inserts)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 0.0 | 2.3 | 10.5 | 1106.2 | 3 pieces |
| Rope | 1.7 | 5.9 | 35.8 | 20429.3 | 11780 nodes |

## W3 scattered edits (10000 replaces)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 61.5 | 164.8 | 1124.7 | 645856.7 | 16636 pieces |
| Rope | 3.0 | 7.7 | 114.9 | 34143.5 | 16896 nodes |

## W4 paragraph reads (1000 reads of ~80 bytes after W3)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| PieceTable | 4.1 | 11.4 | 23.7 | 4531.7 |  |
| Rope | 0.8 | 2.6 | 36.6 | 925.2 |  |

## Memory

| buffer | process peak RSS bytes after the run (cumulative over the buffers run before) |
| --- | ---: |
| PieceTable | 3280830464 |
| Rope | 3575480320 |

StringBuffer skipped: its 10000 edits would keep 100000 MB of copies; run with --buffer string and fewer --edits.


## StringBuffer at 10 MB, 100 edits (`--buffer string --edits 100`)

## W1 load (10 MB, 10485764 bytes)

| buffer | make µs | read pass µs | newlines counted |
| --- | ---: | ---: | ---: |
| StringBuffer | 0.0 | 4744.0 | 125895 |

## W2 sequential typing (100 inserts)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| StringBuffer | 1482.1 | 1890.3 | 1900.6 | 149771.2 |  |

## W3 scattered edits (100 replaces)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| StringBuffer | 1686.9 | 2255.5 | 2584.9 | 166731.9 |  |

## W4 paragraph reads (1000 reads of ~80 bytes after W3)

| buffer | p50 µs | p99 µs | max µs | total µs | after |
| --- | ---: | ---: | ---: | ---: | --- |
| StringBuffer | 0.0 | 0.8 | 2.0 | 64.6 |  |

## Memory

| buffer | process peak RSS bytes after the run (cumulative over the buffers run before) |
| --- | ---: |
| StringBuffer | 3336749056 |

## Build reports

| | PieceTable (`piece-table.byn`) | Rope (`rope.byn`) |
| --- | --- | --- |
| Non-blank, non-comment LOC | 107 | 212 |
| `List` has no `insert` | every `replace` rebuilds the piece list in O(pieces) | every edit rebuilds the rows of nodes on its path |
| Other limits hit | BYN2305 (bool argument must be named), BYN2209 (no string `+`), BYN5005 (parameter particle), BYN2780 (struct literal holding a `List` needs `move`) | BYN2782 (`move` parameter), BYN2203 (literal does not fit `i32`), runtime "string slice splits a code point", BYN5014 grammar warnings on helper names |
| Fuzz bugs found | none | none |

## Decision rule (Neon)

Ship the flat piece table if W3 p99 < 0.5 ms and W4 < 50 µs per paragraph. Flip only if W3 blows the frame budget and the rope is clean to maintain.

## Applying the rule to the 10 MB numbers

| | run 1 | run 2 | threshold |
| --- | ---: | ---: | ---: |
| PieceTable W3 p99 | 159.9 µs | 164.8 µs | < 500 µs |
| PieceTable W3 max | 819.0 µs | 1124.7 µs | |
| PieceTable W4 p50 / p99 / max | 4.2 / 11.5 / 50.5 µs | 4.1 / 11.4 / 23.7 µs | < 50 µs |
| Rope W3 p99 | 7.9 µs | 7.7 µs | |
| Rope W4 p50 / p99 / max | 0.8 / 2.4 / 5.6 µs | 0.8 / 2.6 / 36.6 µs | |

- PieceTable meets both thresholds in both runs (W4 against p50 and p99; the single max of 50.5 µs in run 1 is just over 50). The flip condition (W3 blows the frame budget) is not met, so the rule favours the flat piece table.
- Rope is faster than PieceTable on W1 make, W3 and W4 and slower on W2 p50 (1.7 vs 0.0 µs); that does not change the rule's outcome.
- PieceTable W3 grows with the piece count (16,636 pieces after W3, each edit O(pieces)); the numbers here are for 10,000 edits only.
