# Contributing to Lawh

Thank you for your interest. Two things to know before you write any code.

## Contributions are not accepted yet

Pull requests are not being accepted for now, and one opened anyway will be closed. This will change; when it
does, this file will say how.

Lawh is **source-available, not open source**. It is published under the
[Islamic Software License, NonCommercial (ISL-NC) 1.2](LICENSE.md): you may read, use, change and share it for
non-commercial purposes, and commercial use needs a license from Extrode.

## Issues are welcome

A clear bug report helps more than a patch would. Open an
[issue](https://github.com/extrode/lawh/issues) with:

- what you did, what you expected, and what happened;
- your OS and the Lawh and Bayān versions (`v0.1.0`, Bayān `v0.5.8`);
- the smallest code that shows it, or a UI test's failure report with its `replay:` line.

Questions and design suggestions are welcome as issues too.

## Building and testing

To build and test Lawh yourself:

```sh
export BAYAN=$(bash scripts/install-bayan.sh)   # the pinned Bayān (v0.5.8), in tmp/bayan/
"$BAYAN" test                                    # the test suite, on any OS
bash scripts/gallery-macos.sh                    # every control in one window (macOS)
bash scripts/site-preview.sh                     # the website, at http://localhost:8000
```

[scripts/INDEX.md](scripts/INDEX.md) lists the other checks.
