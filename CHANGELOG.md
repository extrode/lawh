# Changelog — Lawh

What shipped, newest first. One entry per release, not per commit: the git log already records
every commit, and a changelog that repeats it is read by nobody.

An entry is added when `dev` merges to `main` and gets its semver tag. Work that is merged into
`dev` but not yet released belongs in `status/previous.md`, not here.

Format is [Keep a Changelog](https://keepachangelog.com/), versions are semver. Use only the
sections that apply; drop the empty ones rather than leaving them blank.

## [Unreleased]

Merged into `dev`, not yet tagged.

### Added
- Spec 003 renderer (`kit.ui.render`, `kit.ui.raster`, `kit.ui.testkit`): per-node display list with damage
  (at most 8 disjoint rects), integer software rasterizer over premultiplied BGRA8 with an LRU glyph-mask cache,
  stored-deflate PNG codec, seven golden scenes with a draw-twice check (`scripts/gen-goldens.sh`,
  `scripts/check-goldens.sh`), and an incremental-equals-full test over 300 seeded edit sequences.
- Laws L001–L006 proposed in `docs/laws/` (renderer properties), awaiting enactment.
### Changed
### Fixed
### Removed

---

## [0.1.0] — 2026-12-09

### Added
- (nothing yet)
