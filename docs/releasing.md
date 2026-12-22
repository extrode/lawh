# Releasing Lawh

Lawh ships as source plus a demo build. A release is a `--no-ff` merge to `main`, an annotated tag `vX.Y.Z`, and a
GitHub release on `extrode/lawh` with four assets. The scripts are in `scripts/release/`; each prints its usage in its
header.

## Where the version lives

`package.byn`'s `version: "X.Y.Z"` is the source. `README.md`'s "The version in this tree is X.Y.Z," mirrors it.
The Bayān a release needs is `ver=` in `scripts/install-bayan.sh`. `cut.sh` sets both version strings and
`preflight.sh` checks them.

## Checklist

1. **Branch.** `git switch -c release/X.Y.Z dev`.
2. **Cut.** `bash scripts/release/cut.sh X.Y.Z`. This moves `## [Unreleased]` in `CHANGELOG.md` to
   `## [X.Y.Z] — <today>` and sets the version. Edit by hand: the section's intro, and README's "In X.Y.Z" /
   "Not in X.Y.Z" lists. Commit: `chore: cut X.Y.Z`.
3. **Preflight.** `bash scripts/release/preflight.sh X.Y.Z`. It needs a clean tree on `release/X.Y.Z`, a free tag, the
   CHANGELOG heading and matching versions, then runs `scripts/release-check.sh`. The native gates need an awake,
   unlocked Mac. Two of them (`look-check`, `driver-resize`) take the pointer and focus for about a minute: run
   `bash scripts/with-screen.sh bash scripts/release-check.sh --screen` first, with the owner's go-ahead, and the rest
   can run off-screen under `with-screen.sh --watching`. `--skip-gates` skips the gates and prints a loud warning; use it only to rehearse.
   The `perf` and `perf-native` gates (`scripts/perf-check.sh`) hold peak memory, leaked bytes per event and wall
   time under the ceilings in `testdata/perf/budgets.txt`. Raise a ceiling only in its own commit, saying why.
4. **Dry run.** `bash scripts/release/ship.sh X.Y.Z` prints every step and runs none.
5. **Ship.** Run `bash scripts/release/ship.sh X.Y.Z --execute` from the main checkout, not a worktree. It runs
   preflight, merges `release/X.Y.Z` to `main` with `--no-ff`, tags `vX.Y.Z`, runs `package.sh` and `notes.sh`
   against the tag, and merges `main` back to `dev`. Then it pushes `main`, `dev` and the tag to `origin`, and creates
   the release (`--prerelease` while major is 0). If a step fails, ship stops and names it; finish the remaining
   steps by hand.
6. **Check.** Run `gh release view vX.Y.Z -R extrode/lawh` and download one asset. Run
   `shasum -a 256 -c SHA256SUMS` on it. Extract the gallery and run `./run.sh`.

Never push to `boomerang`; the `boomerang-mirror` workflow copies `main` and `dev` there.

## Assets (`dist/`, gitignored)

| File | Holds |
|---|---|
| `lawh-X.Y.Z-src.tar.gz` | `git archive` of the tag |
| `lawh-X.Y.Z-gallery-macos-arm64.tar.gz` | `demo/gallery` built at the tag, `locales/`, `run.sh`, `README.txt` |
| `lawh-X.Y.Z-docs.tar.gz` | `docs/architecture/`, `README.md`, `CHANGELOG.md`, `LICENSE.md` at the tag |
| `SHA256SUMS` | the three above; overwritten by each `package.sh` run |

`package.sh` refuses to build unless the checkout is clean and exactly at the tag. It also needs macOS arm64 and the
pinned `bayan` (`BAYAN` or `PATH`). To package an existing tag, point `--tree` at a detached worktree:
`git worktree add --detach /tmp/lawh-vX.Y.Z vX.Y.Z`, then `package.sh X.Y.Z --tree /tmp/lawh-vX.Y.Z`.

The gallery binary is ad-hoc signed, not notarized. A downloaded copy may need
`xattr -dr com.apple.quarantine <folder>`.

## Dev app bundle

Notifications need an app bundle with a bundle id. Until `bayan bundle --dev`, wrap a built binary:
`bash scripts/bundle-dev.sh <binary> --id <bundle.id> [--name <Name>] [--out dist/dev/]`. It writes `<Name>.app`
(Info.plist, a `locales/` dir copied beside the binary when one sits beside the input, ad-hoc signed) and prints its path.
Try it with `demo/notify`: build it to `out/demo/lawh-notify`, bundle it, then
`bash scripts/with-screen.sh --watching open -g <app>`. `bash scripts/bundle-dev.test.sh` tests the script.

## Tests

`bash scripts/release/cut.test.sh` tests `cut.sh` on a temp copy.
