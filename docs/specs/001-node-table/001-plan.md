# 001 — Node table: plan
Status: draft
Created: 2026-12-09
Spec: `001-spec.md`

## Approach

One concrete `Table` per window in module `kit.ui.node` (`src/kit/ui/node/node.byn`): a struct of arrays indexed
by slot, with intrusive tree links (parent, first/last child, next/previous sibling) so every structural edit is
O(1) plus the cost of finding a child position. No generics are needed: every column has a fixed element type.

Ids are slot plus generation. Removing a node bumps its slot's generation and puts the slot on a free list; an id
resolves only when its slot is live and the generations match, so a stale id reports `gone` and can never name a
later node. A slot whose generation reaches `u32` max retires instead of returning to the free list.

Pending work is a mark byte per node (style, layout, paint, descendant). Every edit goes through one `touch`
that sets the node's own marks and climbs to the root setting `descendant`, stopping at the first ancestor that
already has it (by L-b, all of that ancestor's ancestors have it too). The servicing walk is an explicit stack from
the root: it counts every node it pops, clears its marks, and pushes children only when the node had
`descendant`. A clean node is therefore counted once and never descended into; the root is always popped, so an
idle frame counts exactly one visit. The walk does no style, layout or paint itself (specs 003–005); it reports
how many nodes owed each.

## Decisions on the open questions

- **Id reuse:** slot index plus a per-slot generation counter (`NodeId { slot, generation }`). Stale ids resolve
  to `gone`. Never-reuse would grow the arrays without bound in a long-lived editor window.
- **Roles:** a closed enum of 30, the roles the planned v1 controls need, not the ARIA set:
  generic, window, text, button, checkbox, radio, toggle, list, listItem, tree, treeItem, table, row, cell,
  textInput, scrollView, scrollBar, menu, menuItem, tabList, tab, tabPanel, dialog, toolbar, statusBar, progress,
  slider, image, link, separator. Widening to ARIA is the owner's call.
- **Generics:** not needed. The table is a concrete struct of arrays; Bayān 0.4.4's missing generic methods do not
  block it.
- **State flags:** an enum `StateFlag` whose ordinal is the bit in a `u32` state word (Bayān 0.4.4 has no
  `Set<T>`). `checked` is a Bayān keyword, so the flag is named `ticked`; the style compiler maps it to `:checked`.
- **Which marks an edit sets:** a state flag change or `invalidate(by: .styleInputs)` sets `style`; a name change
  or `invalidate(by: .content)` sets `layout` and `paint`; a new node gets all three; the parent of an inserted,
  removed, moved or replaced child gets `layout` and `paint`; a moved node gets all three. Setting a flag to the
  value it has marks nothing.
- **R6 bound:** with the root at depth 0, a change at depth d is serviced in exactly
  1 + d + (siblings along the path) visits: the root plus every child of every node on the path. The spec's
  "d + siblings" counts the root's level in d; the tests assert the exact figure.
- **R9 regions:** a node is made dynamic with `makeDynamic`; `clearRegion` removes everything inside it (fails
  `notDynamic` otherwise) and marks the region node for layout and paint; the caller appends the new contents.
  Nodes outside keep their ids and get no style, layout or paint mark; their ancestors on the path get only
  `descendant`, which is the path the walk needs.
- **Golden files** are read with `Io.readText`, so the package declares the `.fs` capability. Bayān 0.4.4 has no
  test-only capability, so this widens the library's bound; `src/` itself uses no `fs`.

## Changes by area

| Area | File | Change |
|---|---|---|
| Module | `src/kit/ui/node/node.byn` | New: `Role`, `StateFlag`, `Mark`, `Change`, `NodeError`, `NodeId`, `Walk`, `Table` |
| Manifest | `package.byn` | `capabilities: [.fs]` for golden reads; `grammar` adds `relocate`, `invalidate`, `dynamic` |
| Tests | `tests/node.test.byn` | One or more tests per R#, four law candidates as seeded property tests |
| Goldens | `testdata/node/*.txt` | Dumps: build (unserviced and serviced), state change, replace, remove |

## Data and interfaces

```
Table.make(name: "")                              -> Table           root is a window, marked for all work
t.root, t.nodeCount, t.contains(id)
t.role(id), t.name(id), t.stateWord(id), t.flag(f, for: id), t.mark(m, for: id), t.pending(id), t.dynamic(id)
t.parent(id) -> NodeId?, t.depth(id), t.children(id), t.nodes()      document order
t.append(role, to: parent, name:)                 -> NodeId
t.insert(role, to: parent, at: index, name:)      -> NodeId
t.remove(id)                                      subtree; root refused
t.relocate(id, to: parent, at: index)             ids kept; cycle and root refused; failure leaves the tree as it was
t.replace(id, by: role, name:)                    -> NodeId          new leaf in the old subtree's place
t.setFlag(f, for: id, to: bool), t.setName(id, to: name), t.invalidate(id, by: .styleInputs | .content)
t.makeDynamic(id), t.clearRegion(id)
t.service()                                       -> Walk { visits, styled, laidOut, painted }
t.dump()                                          -> string
```

Fallible calls fail `NodeError` (`gone`, `isRoot`, `cycle`, `outOfRange`, `notDynamic`).

Dump line, one per live node in document order:
`<2·depth spaces>#<slot>.<generation> <role> "<name>" state=<flags> marks=<marks> depth=<depth>`, flags and marks
in declaration order joined by `,`, `-` for none; `\`, `"`, CR and LF in names escaped.

## Risks

- `depth` and the dump's depth are O(depth) per node; fine for tests and dumps, not for a hot path. Nothing hot
  calls them.
- Finding a child position is O(index). Long lists are virtualized (constitution), so child counts stay small.
- The walk only clears marks. When style resolution lands (spec 005), a style change that affects inherited values
  must mark children itself; the table does not guess.
- Names are stored as given; a borrowed string must outlive the table. Today's callers pass literals.

## Coverage check

| Req | Tests |
|---|---|
| R1 | removed id gone and distinct; live ids distinct; ids stable across walks and edits; removed subtree stale; L-c |
| R2 | root, order and parent links; remove; relocate keeps ids; relocate refusals leave the tree unchanged; replace |
| R3 | role and name kept and readable |
| R4 | each flag sets and clears independently |
| R5 | state change marks; no-op flag marks nothing; children, content and style-input marks; L-b |
| R6 | 10,000-node balanced tree bound; clean 1,000-item subtree not descended; 10,000-deep chain |
| R7 | no marks after the walk; L-a |
| R8 | empty frame visits 1; fresh table first frame then idle; L-d |
| R9 | region re-evaluated, outside ids and marks kept; non-dynamic region refused |
| R10 | goldens for build, state change, replace, remove; stable and escaped |
