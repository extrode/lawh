# 001 — Node table
Status: approved 2026-12-10
Created: 2026-12-09

## Problem

Lawh draws Midad and later apps. Without a single retained structure for what is on screen, every frame re-derives
style, layout and paint for the whole window, idle costs CPU, accessibility ids drift between frames, and the
damage-only redraw Loom designed but never built has nothing to hang on. The owner picked the hybrid core
(decision 001): a static node table built from markup, with only dirty regions re-evaluated each frame. This spec
is that table, headless, before anything can open a window.

## Goals

- One table holds every node of a window: identity, tree links, role, accessible name, state, and which work is
  pending for it.
- A frame with no input and no changed state does no style, layout or paint work (zero idle work).
- A change to one node marks only that node and the path to the root; clean subtrees are skipped in O(1) each.
- Node ids stay the same across frames for as long as the node exists, so accessibility and hit-testing can refer
  to them.

## Non-goals

- Markup syntax and its lowering into the table (phase 3; the table is built by calls until then).
- Style resolution, layout and painting themselves (specs 005, 004, 003). This spec only records that they are owed.
- The platform accessibility bridge (UIA, AX, AT-SPI); this spec only keeps the fields it will read.
- Threads: the table is owned by one thread.

## User stories

- As the renderer, I want to visit only nodes whose paint is out of date, so that redraw cost follows the change, not
  the window size.
- As an accessibility bridge, I want every node with a role to keep its id, role and name across frames, so that a
  screen reader's focus does not jump.
- As a control author, I want state changes (hover, pressed, focused, disabled, selected, checked, loading) to be flags
  styles can match, so that a state change restyles through the same path as any other change.
- As Midad, I want to replace a dynamic region (the text view) without rebuilding the static chrome around it.

## Requirements

- R1 Every node has an id unique within its window and stable for the node's lifetime. An id freed by removal is not
  handed out again while any reference to it can still be presented (a stale id is detectable, not silently reused).
- R2 Nodes form a tree: one root per window, ordered children, a parent link. Insert, remove, move and replace of a
  subtree are the only structural edits.
- R3 Every node carries a role (from a fixed list: generic, text, button, checkbox, list, list item, text input,
  scroll view, window, and the rest the controls need) and an optional accessible name.
- R4 Every node carries a state word of named flags (at least hover, pressed, focused, focus-visible, disabled,
  selected, checked, expanded, loading). Styles can match on these flags as pseudo-classes.
- R5 Every node carries pending-work marks: style, layout, paint, and "a descendant has pending work". Changing a
  node's state, style inputs, content or children sets the right marks on it and the descendant mark on every
  ancestor up to the root.
- R6 A walk that services pending work visits a clean subtree's root once and does not descend into it.
- R7 After the walk, no node carries a pending mark.
- R8 A frame with no edits since the last serviced walk visits no node past the root.
- R9 A region of the tree can be marked dynamic: its contents are replaced each time it is re-evaluated, and nodes
  outside it keep their ids and marks.
- R10 The table can be dumped as text (id, role, name, state, marks, depth) for golden tests, with a stable order.

## Acceptance criteria

- R1: Given a node removed and a new node inserted, when ids are compared, then the new id differs from every id
  still referenced, and looking up the old id reports it as gone.
- R5/R6: Given a 10,000-node tree and a state change on one leaf at depth d (the root at depth 0), when the walk
  runs, then it visits at most 1 + d + (siblings along the path) nodes, counted by the walk itself: the root once,
  plus every child of every node on the path.
- R8: Given a serviced table, when an empty frame runs, then the visit count is 1.
- R9: Given a dynamic region re-evaluated with different contents, then every node outside it has the same id and no
  pending mark.
- R10: Golden dumps for build, state change, subtree replace and remove cases match byte for byte.

## Law candidates

- L-a (invariant): after any sequence of edits followed by a serviced walk, no node has a pending mark.
- L-b (invariant): after any sequence of edits, a node has a pending mark only if every ancestor has the
  descendant mark.
- L-c (property): for every sequence of edits, no two live nodes share an id, and no id of a removed node resolves to
  a live node.
- L-d (property): a frame with no edits since the last serviced walk visits exactly one node.

## Decisions (were open questions)

Approved 2026-12-10 by the owner (relayed to Lawh by the Bayān session). Every ccc proposal below is the decision:
generation counter per slot; the closed list of 30 roles; concrete struct of arrays; root counted at depth 0;
ancestors carry only `descendant`; an accessible-name change marks layout and paint.

API change from spec 003 (approved 2026-12-10, Q6 (a) and R5b): the service walk returns the ids whose paint mark
it cleared, in pre-order, and the ids removed since the last service.

- Id reuse: generation counter per slot, or never reuse within a window's life? (plan) (ccc proposal: generation
  counter per slot; a stale id resolves to `gone`; a slot whose generation reaches `u32` max retires)
- How many roles in v1: the list the ~20 controls need, or a mapping of the full ARIA role set? (plan, then owner if
  it widens scope) (ccc proposal: a closed list of 30, in 001-plan.md; ARIA mapping left to the owner)
- Bayān has no generic methods on types yet (spec §11 per the editor evaluation): does the table need them, or can it
  be a concrete struct-of-arrays? (plan) (ccc proposal: concrete struct of arrays; no generics needed)
- R6 says "at most d + (siblings along the path)". With the root at depth 0 the walk visits the root plus every
  child of every node on the path, 1 + d + siblings. Is the root counted in d? (ccc proposal: yes; the tests assert
  1 + d + siblings with the root at depth 0) Settled 2026-12-12: the R5/R6 acceptance now reads 1 + d + siblings.
- R9 says nodes outside a re-evaluated region have "no pending mark", but the region's ancestors must carry the
  descendant mark for the walk to reach it. (ccc proposal: "pending" means style, layout or paint; ancestors carry
  only `descendant`)
- Which marks does an accessible-name change set? (ccc proposal: layout and paint, as a content change, since a
  text node's name is its text)

## Addendum (spec 005 T1): classes

Each node carries a list of classes (`Symbol`s), empty at creation and for a reused slot. `setClasses(node, to:)`
replaces the list (repeats kept once); `addClass(node, to:)` and `removeClass(node, for:)` change one; `hasClass(node,
for:)` and `classes(node)` (a copy, in insertion order) read it. A call that changes the set marks style on the node
exactly as `setFlag` does; setting the same set, adding a present class or removing an absent one marks nothing. A
stale id fails with `gone`. `settleStyle(node)` clears only the node's style mark, as `settleLayout` does for layout.
`dump` appends ` classes=<a,b>` after `depth=` on a node that has classes and is otherwise unchanged.

## Open questions

- R1 says an id is unique within its window; held across windows (the accessibility bridge), equal ids from two tables
  would name different nodes. Who hands out the tag that tells them apart? Bayān 0.4.4 has no process-wide mutable
  state in a library (a module `var` is BYN2015, `static var` BYN1004), so the table cannot count them itself.
  (ccc proposal: `NodeId` carries a `u32 tag` from `Table.make(tag:)`, default 0; a table refuses another tag as
  `gone`, the stale-id error, since to the caller both mean "this id names no node here". The window host gives each
  window a distinct tag; two tables both left at 0 still accept each other's ids.)
