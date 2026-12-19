# Owner asks, 2026-12-20

1. **Law L032 wording.** Dalil's ask (spec 013 R13, dev 2026-12-20) adds an opt-in `Task.deliverCancelled`: a cancelled
   job can hand back what it did (a rollback report), marked `cancelled`. L032 says nothing a cancelled task produced
   is ever committed; its proof still passes (tasks without the option). Proposed addition to the statement: "A task
   started with `deliverCancelled` may return a cancelled job's result, marked cancelled, as a report of what was
   undone; the app never applies it as a result." Yes / no / reword.
