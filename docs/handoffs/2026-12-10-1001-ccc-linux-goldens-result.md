# Result (ccc): spec 003 T11, render goldens on Linux x64

Brief: `docs/handoffs/2026-12-10-1001-ccc-linux-goldens.md`. Branch `test/linux-goldens` at `834a97a` (dev).

## Machine
```
Linux vm 6.18.44-fc-v1478 #1 SMP PREEMPT_DYNAMIC @0 x86_64 x86_64 x86_64 GNU/Linux
```

## Bayān
`bash scripts/install-bayan.sh` -> `/home/user/lawh/tmp/bayan/bayan-0.4.4-linux-x64/bayan` (SHA-256 checked by the script).

## Step 3: `"$bayan" test` (exit 0)
```
running 169 tests in 3 modules

◆ 169 passed · 4.60s
```

## Step 4: `BAYAN="$bayan" bash scripts/check-goldens.sh` (exit 0)
```
goldens ok
```

## Step 5: `bash scripts/gen-goldens.sh render` (exit 0)
```
0 golden(s) changed
```
`git status --short tests/golden/render/`: empty. Output also carries BYN5014 warnings
(e.g. `brackets` in `kit/ui/text/bidi.byn:823`), not errors.

## Verdict
R14 holds on Linux x64: the seven render goldens made on macOS arm64 match byte for byte. 169 passed, 0 failed;
no PNG changed; no code touched.
