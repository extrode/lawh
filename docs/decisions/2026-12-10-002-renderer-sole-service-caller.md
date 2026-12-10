# 002 — The renderer is the only caller of `Table.service()`

Date: 2026-12-10. Decided by the owner.

## Decision

`Renderer.render` is the only code that calls `Table.service()` (`src/kit/ui/node/node.byn`). Layout and style keep
their own change tracking and never service the table; the 004 layout plan already says layout never services.

## Why

`service()` hands over the pending paint and removed ids and clears them. A second caller that ran first (a layout or
style pass) would take the removed ids, and the renderer would never damage a removed node's old bounds: the node
would stay on screen until something else repainted that area. One caller removes the ordering problem.

Rejected: the frame loop servicing once and passing the result to every pass (cleaner, but changes
`Renderer.render`'s signature with no second consumer yet), and a separate peek/end-of-frame pair (a forgotten
end-of-frame call grows the lists without bound).

## Enforcement

`scripts/check-service-callers.sh` fails on any `.service(` call in `src/`, `demo/` or `tools/` outside
`src/kit/ui/render/recorder.byn`.

## Revisit when

Something besides the renderer (accessibility, hit-testing) needs the removed ids. Then `render` passes on the ids
from its own `service()` call; a second caller is still not added.
