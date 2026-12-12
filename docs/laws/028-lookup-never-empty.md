---
id: L028
title: Lookup never returns empty for any chain and source message
status: enacted
enacted: 2026-12-12
kind: property
scope: src/kit/locale/catalog.byn
---

## Statement
For every locale chain (any list of preferred tags, including tags with no catalog, malformed tags and the empty
list) and every message name in the source catalog, with any arguments of the declared types, lookup returns a
non-empty string (spec 012 L-b; R3, R11).

## Counterexample looks like
The chain `[xx-ZZ]` resolves to a catalog that lacks `file-count`, and lookup returns `""` instead of falling back
to the source message.
