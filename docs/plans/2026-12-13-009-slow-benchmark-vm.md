# Plan: a slow machine for budget runs

Status: proposal, not approved. Nothing here has been created or downloaded.

## Why

The owner's rule (2026-12-13) is that budgets are set on the slowest machine. A budget that holds there holds on every
machine. Spec 013 T14 measures the R1 fraction, the R2 budget, the R7 delay and the R10 threshold. T16 and T17 check
100,000 rows and 1 MB of text against them.

## Machines today (measured 2026-12-13)

| Host | CPU | Logical CPUs | RAM | OS | Used for |
|---|---|---|---|---|---|
| mb1 | Apple M1 Max | 10 | 64 GB | macOS | native macOS timing (T15), allowed for budget runs |
| wp1 | AMD Ryzen 7 7840HS (Zen 4) | 16 | 62 GB | Windows 11 Pro | not used: faster than wlt1 |
| wlt1 | AMD Ryzen 9 5900HX (Zen 3), 3.3 GHz base | 16 | 31 GB | Windows 11 Pro | headless budget runs; Bayān 0.5.3 at `%USERPROFILE%\lawh-bench\bayan` |

None of the three is a slow machine by today's standards. Users on a five-year-old laptop or a low-end Windows
machine will be slower than all of them.

## Options

| Option | How slow | Cost | Notes |
|---|---|---|---|
| A. Hyper-V VM on wlt1 | CPU capped by a percentage, plus few cores and little RAM | Hyper-V must be turned on (a Windows feature, needs a reboot) and a Windows guest image | The `Get-VM` cmdlet is not present today, so Hyper-V is off. It is the only option here that limits CPU speed, not only core count. Runs the headless runs now and the native Windows backend after P7. |
| B. macOS VM on mb1 | Fewer cores and less RAM; no clock cap | A VM tool (for example tart or UTM) and a macOS restore image, about 15 GB | Gives a slower macOS for native timing (T15). An Apple Silicon core in a VM is still fast, so this is the weaker throttle. |
| C. A real old machine | Real | Hardware | The most honest number. Worth it if the owner has one. |

## Proposal

1. **Now:** T14 runs headless on wlt1 and natively on mb1. Every number is recorded with its host. Budgets get headroom
   for slower machines: each is set from the p95 measured on wlt1 times a slowdown factor, recorded beside it.
2. **Next, on the owner's yes:** option A on wlt1. The VM gets 2 vCPUs, a 50% CPU limit and 4 GB RAM. The T14 runs
   are repeated there and the factor from step 1 is replaced by the measured ratio.
3. **Later:** option B when native macOS budgets need a slower Mac than mb1, or option C if a machine turns up.

Before step 2, check each command against the current Hyper-V and VM-tool documentation (the CPU-limit setting, the
guest image source and its size). This plan names none of them as fact.

## Needs decision

- Turn on Hyper-V on wlt1 (a reboot) and download a Windows guest image: the owner's yes for each, with name, source
  and size.
- Whether to use an old physical machine instead.
