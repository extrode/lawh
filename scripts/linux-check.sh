#!/bin/bash
# what: run the full `bayan test` on a Linux x64 host over ssh. Copies this tree (no .git, tmp, caches or build output)
#       to ~/lawh-linux there with rsync, runs the suite with one bayan capped at 4G, prints the tail of its output.
#       Exit status is the remote `bayan test` status.
# use:  bash scripts/linux-check.sh [bayan test options, such as --only "S1"]
#       env: LAWH_LINUX_HOST (an ssh host name; else ~/.config/lawh/linux-host, kept out of the repo), LAWH_LINUX_BAYAN (default: the pinned one, which scripts/install-bayan.sh puts in ~/lawh-linux/tmp/ there),
#            LAWH_LINUX_ZIG (dir holding zig, put first on PATH; default ~/opt/zig-x86_64-linux-0.17.0 on the host),
#            BAYAN_CACHE_MAX_MB (Bayān's cache cap on the host, default 8192)
# Bayān has no BAYAN_CC: it takes `zig cc` when zig is on PATH, else cc/clang/gcc (`bayan doctor` names it). The host
# has no cc, hence the zig first on PATH; its RAM is shared, hence one bayan at a time under BAYAN_MAX_MEMORY.
set -euo pipefail
cd "$(dirname "$0")/.."
host=${LAWH_LINUX_HOST:-$(cat "$HOME/.config/lawh/linux-host" 2>/dev/null || true)}
[ -n "$host" ] || { echo "linux-check.sh: set LAWH_LINUX_HOST or write the ssh name of a Linux x64 host to ~/.config/lawh/linux-host" >&2; exit 1; }
bayan=${LAWH_LINUX_BAYAN:-'$(bash scripts/install-bayan.sh)'}
zig=${LAWH_LINUX_ZIG:-'~/opt/zig-x86_64-linux-0.17.0'}
# One test at a time unless asked: tests side by side share the processor, and a frame then costs more cycles than its
# budget allows (Bayān 0.5.8 runs them in parallel by default).
options=""
case " $* " in *" --jobs"*) ;; *) options=" --jobs 1" ;; esac
for a in "$@"; do options="$options $(printf '%q' "$a")"; done
rsync -a --delete --exclude=.git --exclude=/tmp --exclude=/out --exclude=/dist --exclude=/gen \
  --exclude=.bayan --exclude=.worktrees --exclude=.claude ./ "$host:lawh-linux/"
ssh "$host" "cd ~/lawh-linux && PATH=$zig:\$PATH BAYAN_MAX_MEMORY=4G BAYAN_CACHE_MAX_MB=${BAYAN_CACHE_MAX_MB:-8192} $bayan test$options" 2>&1 | tail -${LAWH_LINUX_TAIL:-60}
