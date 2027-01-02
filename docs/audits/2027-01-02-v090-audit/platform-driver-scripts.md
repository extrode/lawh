# v0.9.0 audit: platform, driver, scripts, laws

Commit `bf068aa6`, branch `dev`. Scope: `src/kit/platform`, `src/kit/driver`, `scripts/`, `docs/laws/`.

## Method and limits

- Static reading. No bayan build, test or repo script was run. Two shell behaviours were reproduced outside the repo with the same commands (PDS-05, PDS-08).
- The bayan MCP tools were denied in this session. "No caller" below means a text search of `src/kit/platform`, not a compiler-resolved reference.
- Nothing was run on Windows. Windows findings are derived from the code.
- Read in part only: macOS host (drop path and a sample of CF calls), `ax.byn`, `ax-text.byn`, `ime.byn`, and `mac.byn` after line 1200. No leak was found in the CF and NSTask code read in the driver; the macOS host was not fully checked for leaks.
- Since the v0.8.0 fix commit `0c5c6af6`, the in-scope code changes are the three scripts (`7c552960`), `src/kit/live/wire*` and the version. The driver and platform sources are unchanged.

## Counts

| Severity | New | v0.8.0 P2 still open |
|---|---|---|
| P0 | 0 | - |
| P1 | 0 | - |
| P2 | 3 | 31 |
| P3 | 12 | not recounted |

## P2, new

### PDS-01: The release gate no longer builds 13 of 77 programs
- File: `scripts/build-check.sh:80-88`; `scripts/release-check.sh:109`
- Root cause: default mode runs `bayan check` for `examples/proof-*`, `prototypes/*` and four `tools/` directories. Only `--full-link` builds them, and no script or workflow passes it. A codegen, C compile or link failure in these programs now passes the release.
- The script's first line still says "build every main.byn".
- Fix: pass `--full-link` in `release-check.sh`, and keep the fast mode for coding.
- Guard: a test that reads the `gate build` line and requires `--full-link`. Mutation: remove the flag.

### PDS-02: A rebuilt menu with new states leaves Windows chords in the old state
- File: `src/kit/platform/windows/host.byn:2360`; `menu.byn:610-622`, `638-644`; `src/kit/platform/menu.byn:50`; `src/kit/ui/control/ui.byn:2552-2555`; `src/kit/platform/platform.byn:1829-1835`
- Root cause: this is PLA-011 with a larger effect. When menus are stale or retitled, `syncMenus` calls only `setMenuBar` and returns. The Windows host returns early because `same` ignores `enabled` and `ticked`. `Platform.menuBar` still records the new states, so the later diff sends nothing.
- Effect: the PLA-004 fix made chords read this plan (`host.byn:1310-1313`). A command that was just disabled still fires from its chord, and one just enabled is swallowed. Ordinary state changes go through `setMenuState` and are correct.
- Fix: when `needsRebuild` is false, call `setMenuState` for each item whose state differs; rebuild when `rtl` changes.
- Guard: a host test with two `setMenuBar` calls that differ only in `enabled`, then the chord. Mutation: restore the bare return.

### PDS-03: The guards for the Windows P1 fixes check source text, not behaviour
- File: `tests/audit-laws-platform.test.byn:99-114`, `149-157`
- Root cause: `auditPart(...).contains(...)` proves that a call is written in the function. It does not prove that the drop callbacks send events, that `dragEnd` arrives, or that a standard role runs. A wrong argument or a dead branch stays green. The pure helpers (`:71`, `:84`, `:119`, `:142`, `:160`) do have real tests.
- The real-window suite that could prove them is not in the release gate (see DDT-01 below).
- Fix: on Windows, call the exported callbacks with a stub `IDataObject` and read the queue; post WM_COMMAND and WM_KEYDOWN to a hidden window.
- Guard: the same tests. Mutation: swap `.dragOver` and `.dragExit`, or return before `hostRunStandard`.

## P3, new

| ID | File | Root cause and effect | Fix and guard |
|---|---|---|---|
| PDS-04 | `demo-check.sh:39-46` | `LAWH_REUSE_BUILD=1` set by hand reuses any executable in `tmp/build-check/`, with no commit or freshness check, and skips the stamp. `release-check.sh` sets it only after its own build passed, so releases are safe. | Write the commit and dirty state beside the binaries and compare. Test: change the recorded commit; it must rebuild. |
| PDS-05 | `build-check.sh:65` | Fails open: if `git ls-files` fails or lists nothing, the loop is empty and the run still exits 0 after the three cross builds. The empty loop was reproduced outside a git repository. | Exit 1 when `files` is empty. Test: run with a stub `git` that fails. |
| PDS-06 | `build-check.sh:40`, `51` | Only lines starting with `error` are printed, so a crash, timeout or kill shows a bare `FAIL`. | Print the last 5 lines when none match. Test: stub compiler that exits 137. |
| PDS-07 | `build-check.sh:56-63` | No trap, so an interrupted run can leave compiler jobs running. Not reproduced. | Kill the jobs on INT and TERM. |
| PDS-08 | `check-law.sh:14-15` | With `pipefail` and `set -e`, zero matches end the script at the assignment, so the "no test named" message never prints. Exit is still 1. Reproduced. | Add `\|\| true` inside the substitution and default to 0. Test: unknown ID must print the message. |
| PDS-09 | `with-screen.sh:35-40` | A holder killed between `mkdir` and writing `pid` leaves a lock with no holder, and every later run waits forever. Two waiters can also both remove a stale lock, and one can remove the other's new lock. | Treat an empty lock older than some seconds as stale, and claim a stale lock by renaming it. Test: empty lock directory must not block. |
| PDS-10 | `mac.byn:564-584`, `603-609`; `expect.byn:209`; `client.byn:179`, `199` | Timeouts are not upper bounds. `focusSlot` restarts its 2 s wait on every line and ignores the caller's deadline; `expect` calls it through `readTree`. `menu pick` and `locale` give the full timeout again to `wait`. The pipe write blocks with no limit if the app stops reading and the pipe is full. | Pass one deadline through. Test: a fake host that writes `frame` lines forever must still time out. |
| PDS-11 | `client.byn:229-241` | `running` is set before `ready`. After a timeout or an early exit, the next `launch` is refused as "running already" until `close`. | Call `host.quit()` and clear `running` on both failures. Test: launch fails, then launch succeeds. |
| PDS-12 | `client.byn:157` | Menu error codes come from words in the message, as in DDT-05. An item titled "disabled" can change the code if the app quotes titles. | Have the app send a code word. Test: an item with that title. |
| PDS-13 | `mac.byn:1091-1097` | The result list is allocated before `errno` is read, against the function's own comment. An allocator call may change `errno`, and then EINTR is taken for a closed app. Not reproduced. | Use a stack array, as `now()` does with `spec`. Guard: none practical; keep the comment. |
| PDS-14 | `ax-text.byn:1290`, `1609-1620` | `SafeArrayPutElement` and `SafeArrayAccessData` failures are ignored: UIA gets S_OK with a null range or zero rectangles. `ax.byn:1361-1365` handles the same failure correctly. | Destroy the array and return the HRESULT. Guard: a stub that fails the put. |
| PDS-15 | `host.byn:1815-1846`; `pump.byn:1066-1068` | Each opened window registers four permanent callback keys, and `teardownWindow` (`host.byn:1888` on) releases none. A program that opens many windows keeps their state. No release call was found in `src/kit/platform`; whether Bayan offers one was not established. | Reuse the registrations across windows, or release them if the API allows. Guard: open and close 100 windows and compare live memory. |

## v0.8.0 P2 items

### Platform: 11 open

| ID | Current evidence |
|---|---|
| PLA-005 | `imeCompleteComposing` is called only on WM_KILLFOCUS (`host.byn:1385`); a press reaches the cancelling `endComposing` (`ui.byn:9117`, `host.byn:2217`). |
| PLA-006 | `placeLevel > 0`, no `+ 1` (`ax.byn:1292-1293`). |
| PLA-007 | `setKind` and `setHidden` have no production caller (`ax.byn:494`, `501`). |
| PLA-008 | Still six patterns (`ax-actions.byn:108-115`). |
| PLA-009 | File unchanged; not read again in full. |
| PLA-010 | The bar still gives `cmd-` chords (`menu-bar.byn:108-160`). `keys.byn:398` never emits `cmd-`, so the shown "Win+" chords cannot work. |
| PLA-011 | Open, and worse since PLA-004: PDS-02. |
| PLA-012 | `showsMenus` still skips `showsNative` (`host.byn:2390`, `menu.byn:866`). |
| PLA-013 | `barPopUpPoint` has no production caller (`menu.byn:851`). |
| PLA-016 | Reduced: menu and drag helpers are now called. Still unused: the items above and `dataObjectReadText` (`drag.byn:732`). |
| PLA-017 | `search` goes into the job (`host.byn:2397`) and the job never reads it (`host.byn:1142-1165`). |

PLA-014 and PLA-015 (locale, run) are outside this scope.

### Driver and scripts: 11 open

| ID | Current evidence |
|---|---|
| DDT-02 | `wait` writes `idle?` with no drain (`client.byn:309-325`). `ChannelAnswers` covers late `ok`/`err` answers but not `idle` (`host.byn:98-128`). |
| DDT-03 | One `idle?` before the loop (`expect.byn:182`). |
| DDT-04 | Every `.host` error becomes `appExited` (`client.byn:276`, `actions.byn:502`). |
| DDT-05 | `m.contains("not actionable")` (`client.byn:275`). |
| DDT-06 | `phase` and `momentum` are parsed and never reach the post (`actions.byn:363`). |
| DDT-07 | `region` refuses only a space (`protocol.byn:670`); `snap` already refuses newlines (`:659`). |
| DDT-08 | Key code 0 with Cmd (`actions.byn:355-357`, `372-374`). |
| DDT-09 | `MacHost.flags` ignores unknown names. Parser file unchanged, not read again at that line. |
| DDT-10 | `FakeHost.waiting` always gives null (`host.byn:202`). |
| DDT-17 | Open, except `check-budget-fail.sh`, which L031 now calls. |
| DDT-18 | Files unchanged; not read again. |

DDT-11 to DDT-16 (testkit, demos) are outside this scope. Of the P3 items, DDT-30 (unpinned fallback) and the `windows-check.sh:26` part of DDT-31 are still there.

### Laws: 9 open

| ID | Current evidence |
|---|---|
| LAW-04 to LAW-08, LAW-11, LAW-12 | The cited source, test, law and spec files are unchanged since `0c5c6af6` (git diff), so these stand. Not proved again. |
| LAW-09 | 24 proposed, 38 enacted, 2 retired. `laws-check.js:169` skips proposed laws. L058 to L062 have a proof and a check but are still proposed. |
| LAW-10 | Ten still miscount: L026, L040, L042, L044, L047, L048, L049, L050, L052, L053. L047 also has 5 tests in `src`, which `check-law.sh:14-16` does not search. L023, L024, L025 and L057 have no test. All enacted laws with a test check count correctly. |

### v0.8.0 items marked fixed

DDT-01 and LAW-03 are fixed as reporting only. `release-check.sh` prints `skip windows-ui`, but a full run still exits 0 with that suite not run. The remaining work is in `work/todo.md:467`.

## Platform parity

| Area | macOS | Windows | Linux |
|---|---|---|---|
| Window host | yes | yes | none (no `platform/linux`) |
| UI driver | yes | none (`mac.byn` `line`: "no app can be driven on Windows yet") | none |
| Press while composing | not checked | drops text, PLA-005 | - |
| Menu state after rebuild | synced (v0.8.0 audit) | stale, PDS-02 | - |
| Popup search | yes | ignored, PLA-017 | - |
| Accessibility roles and patterns | AX | partial, PLA-006 to 009 | - |
| Release gate | native gates | headless tests only | headless tests only |

## Checked and dismissed

- Late `ok`/`err` answers satisfying the next request: `ChannelAnswers` drops them.
- `cp` over an executed binary in `demo-check.sh`: it ran correctly in a local test on this Mac.
- Dropped plain text on Windows: macOS does not take it either (`macos/drop.byn:108-115`), so it is not a parity gap.

## Order of work

PDS-01 (one flag), PDS-02, PLA-005, DDT-07 and DDT-09, then PDS-03 with the Windows UI gate.
