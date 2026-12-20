# Owner asks, 2026-12-20

1. ~~**Law L032 wording.**~~ Answered: reword, safely (no side effects, no defects). Done as review option (b):
   `take()` never returns a cancelled job; delivering jobs' reports come from `Task.takeCancelled()`. L032's
   statement, proof notes and spec 013 R13 reworded; the proof covers the option.
