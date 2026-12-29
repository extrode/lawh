# Repo map

**Do not search the repo to find these. This table is the map — read it and go straight there.**

| Path | Holds | Lifetime |
|---|---|---|
| `README.md` | What this project is, how to run it, how to build it | Repo |
| `AGENTS.md` | This file. Rules an agent must follow here | Repo |
| `CHANGELOG.md` | What shipped, written at release, not per commit | Repo |
| `CONTRIBUTING.md` | For outside readers: contributions not accepted yet, how to report issues, how to build | Repo |
| `docs/assets/screens/` | README screenshots, from the off-screen `--snapshot` path | Repo |
| `site/` | The website (lawh.extrode.com): pages, theme, CNAME. Built by `scripts/site-build.sh` into `dist/site/` | Repo |
| `.pi/skills/` | Project skills, loaded on demand (`board`, `finish`) | Repo |
| `docs/repo-map.md` | This table | Repo |
| `.github/workflows/pages.yml` | Builds `site/` and deploys it to GitHub Pages on pushes to `main` | Repo |
| `work/tasklist.md` | **Every task for the body of work underway.** Start here | Body of work |
| `work/status/current.md` | The one task being worked on right now | One task |
| `work/status/next.md` | The one task to start next, pulled from the tasklist | One task |
| `work/status/previous.md` | The task that just finished | One task |
| `work/todo.md` | Unscheduled backlog. Out-of-scope findings land here | Repo |
| `work/milestones.md` | Where the project is going. Coarse, rarely edited | Repo |
| `examples/` | Small apps comparing app-API designs (doc 019), built as outside apps through a path dependency | Repo |
| `budget/` | Perf baselines written by `scripts/budget-macos.sh` | Repo |
| `prototypes/` | Experimental apps kept for review; see [native controls](../prototypes/native-controls/README.md) for the mixed Lawh/AppKit prototype | Repo |
| `native-twins/` | Native twins of the gallery per OS (AppKit, SwiftUI; GTK 4, WinUI later) for `scripts/parity-check-<os>.sh`, spec 016 | Repo |
| `work/archive/` | Completed tasklists, `YYYY-MM-DD-<slug>.md`, one per shipped body of work | Repo |
| `docs/specs/<NNN>-<slug>/` | `<NNN>-{spec,plan,tasks}.md` for durable work | Per spec |
| `docs/plans/2026-12-09-<NNN>-<slug>.md` | Approved plans with no spec | Per plan |
| `docs/architecture/<NNN>-<slug>.md` | Design and architecture notes | Repo |
| `tests/<area>-<topic>.test.byn` | Public-API and law tests, flat (only top-level files compile); naming in `docs/conventions.md` "Test layout" | Repo |
| `src/<module>/<file>.test.byn` | Tests that need the module's private names | Repo |
| `src/kit/ui/testkit/` | Fakes, harnesses, fuzz and datasets that Lawh's and apps' tests reuse (`tests/` is invisible to apps) | Repo |
| `testdata/<area>/` | Test inputs and text goldens; picture goldens in `testdata/golden/<suite>/` (still `testdata/golden/` until decision 008's moves) | Repo |
| `docs/decisions/2026-12-09-<NNN>-<slug>.md` | Decision records, superseded not edited | Repo |
| `docs/laws/<NNN>-<slug>.md` | Rules that must never break, each proven by a tagged test. Human owns the claim, `/prove` owns the proof | Repo |
| `docs/constitution.md` | Binding rules for this project | Repo |
| `docs/conventions.md` | Naming, git flow, cleanup interface | Repo |
| `docs/lessons/for-ai.md` | **Read first. Append when you learn a gotcha** | Repo |
| `docs/lessons/for-ai-<topic>.md` | Lessons read only before that kind of work (`bayan`, `native`, `kit`) | Repo |
| `docs/lessons/for-humans.md` | Same, for people | Repo |
| `docs/samples/` | Large local data files for benchmarks (git-ignored; README lists them) | Repo |
| `benchmarks/` | Every bench and comparison run's numbers (`runs/*.jsonl`) and reports. Append-only | Repo |
| `scripts/cleanup/<work>.ps1` \| `.sh` | Cleanup scripts, written for the user to run, never run | Per work |

Any subdirectory whose purpose is not obvious from its name has its own `README.md`. If you are
about to guess what a directory is for, read that file instead.
