---
id: L028
title: Lookup never returns empty for any chain and source message
status: enacted
enacted: 2026-12-12
kind: property
scope: src/kit/locale/catalog.byn
proof: tests/laws-locale.test.byn
check: bash scripts/check-law.sh L028
---

## Statement
For every locale chain (any list of preferred tags, including tags with no catalog, malformed tags and the empty
list) and every message name in the source catalog, with any arguments of the declared types, lookup returns a
non-empty string (spec 012 L-b; R3, R11).

## Counterexample looks like
The chain `[xx-ZZ]` resolves to a catalog that lacks `file-count`, and lookup returns `""` instead of falling back
to the source message.

## Proof notes
Mutations in `Catalogs.resolve` (catalog.byn), each in turn: an empty result for any hit in the compiled source catalog, and an empty result for an argument-free message that is not plain; the proof failed on both, naming chain, setup, mode and arguments. Returning `""` for a miss in release does not fail it, and need not: every chain ends in the source catalog, so a source message never misses. Seeded loop: 300 chains of 0-8 tags (malformed, whitespace, overlong, duplicate, empty), every source message, varied and missing arguments, loaded-only, compiled-only and both source setups, release and development.
