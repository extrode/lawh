# 014 plan — UI tests, phase 1 (headless)
Spec: `014-spec.md`. Probes: `tmp/session-1217/fiber/` (Bayān 0.5.6).

## Shape
- **Platform (`src/kit/platform/platform.byn`).** Add an optional live link to the fake backend:
  `Platform.live(move UiLink link)` returns a fake platform with the link set. `backend` stays `.fake`, so the eight
  `.fake` branches keep working.
  - `readEvent`, when the link is set: send a `UiReport` (the published tree, the calls since the last report and
    whether a frame was presented) on `link.reports`, then take the next line from `link.steps`.
  - A closed step channel reads as `quit`.
  - The link holds the two channel ends (`Sender<UiReport>`, `Receiver<string>`). Store whole `Channel.open` results
    (BYN2782).
- **Session (`src/kit/ui/testkit/session.byn`).**
  - `UiTest.live(UiStart start, by app, for body)` runs `scope { spawn app(ref p); handshake; body(ref ui); quit }`.
  - `UiSession` keeps:
    - the last report and the cumulative clock (ms);
    - the step tape (`List<UiStep>`) and the call log;
    - the alert state.
- **Finder (`src/kit/ui/testkit/el/`).** `Target` (role `Role?`, name, id, text, key, point, inside, nth), the
  builders, and `target.resolve(nodes) -> UiFound` (the index of the node, or none with the nearest elements, or
  the indices of two or more).
  Roles match through `MacRole.of`.
- **Steps (`src/kit/ui/testkit/step.byn`).**
  - `union UiStep`, plus `script(steps)` and `parse(line)`.
  - Chord canonicalization: `[ctrl-][alt-][shift-][cmd-]<key>`, validated against `PlatformOptions.appendEvents`.
- **Expect (`src/kit/ui/testkit/expect.byn`).** `union UiExpect` and `union UiWindowExpect`, each with a `holds(...)`
  and a text for reports.
- **Report (`src/kit/ui/testkit/failure.byn`).** `union error UiFailure` (`notFound`, `ambiguous`, `timeout`,
  `badChord`, `appExited`, `appHung`, `overBudget`, `hang`, `goldenMismatch`). One formatter makes the text in spec
  §Fail. The panicking forms call `panic(text)`.

## Order and risks
1. The platform link and a bare session (`press`, `node`, `quit`) on the gallery. **Risk:** the scope and spawn with
   the app's `ref Platform` (the probe used a toy host). Prove it first. If borrow errors (BYN3006/2104) block it,
   the platform is moved into the spawned app and the session talks only over channels: the session never needs
   `ref Platform`, because reports carry the tree and the calls.
2. The finder and resolution, with tests against a hand-built `List<PlatformAxNode>`.
3. Actions and auto-wait, with the cumulative tick.
4. Checks, then failures and their report text (A5).
5. Steps: script and parse (A8), `run`/`tryRun`.
6. Watchdog (`appHung`), budget and hang, exit (A9).
7. Port gallery T2 (A2), the checkbox scene (A3), parity (A4).
8. Fuzz (A6). Docs, `010-using-lawh.md`, and the board.

The watchdog uses the thread CPU clock (`HandlerBudget.cpuNow()`, decision 005), never wall time. A fiber that
selects on the report channel and a sleep doesn't exist on 0.5.x. So the watchdog runs inside the app's `readEvent`
side: the session sends each step with a deadline in CPU ms. The platform's `HandlerBudget` hang report (spec 013
R10) already fires on a turn past the hang threshold, and the session treats that line as `hang`. A handler that
never returns still hangs the test. Its only fix is the 013 hang watchdog thread, which reports and exits. Note it,
and make A9's "endless handler" case rely on that thread.
