# Contributing to Lawh

Thanks for helping. Bug reports, failing tests and small focused fixes are the most useful.

## Set up

```sh
export BAYAN=$(bash scripts/install-bayan.sh)   # the pinned Bayān (v0.5.6), in tmp/bayan/
```

## Build and test

```sh
"$BAYAN" test                        # the test suite (any OS)
bash scripts/l10n-check.sh           # generated localization files and catalogs are current
bash scripts/build-check.sh          # every demo, driver and tool builds
bash scripts/release-check.sh        # every release gate; macOS gates need an awake, unlocked screen
```

The Linux gate runs the suite over ssh on the host named by `LAWH_LINUX_HOST`.

`scripts/INDEX.md` lists the other checks. Run the ones near your change.

## Branches and commits

- Branch off `dev`, named `feat/…`, `fix/…`, `docs/…`, `refactor/…`, `test/…` or `chore/…`. Open the pull request
  against `dev`. `main` holds releases only.
- Conventional commit subjects: `fix: caret skips a mark in RTL runs`.
- New files and directories are `kebab-case`.
- A behavior change comes with a test.

## More

[docs/conventions.md](docs/conventions.md) has the full conventions, and [AGENTS.md](AGENTS.md) the rules for
AI-assisted work in this repo.
