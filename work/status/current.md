# Current Task

M1 (tasklist, "Midad asks"): the shifted menu key code is in; only the native proof is left, and it needs an unlocked
screen. Under `scripts/with-screen.sh --watching`, run `scripts/ui-check-macos.sh --write` (makes
`testdata/golden/native/menu-key-equivalents.png`; restore the other goldens) and `scripts/perf-check.sh --native`.
Until that golden exists, the `menu-key-equivalents` case of `ui-check-macos.sh` can't pass.
