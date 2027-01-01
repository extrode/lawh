#!/bin/bash
# what: run the full `bayan test` on a Windows x64 host over ssh. Copies this tree's files (tracked, and new ones git does
#       not ignore) to %USERPROFILE%\lawh-windows\src there as one archive, puts the pinned Bayān beside it when it is
#       missing (checked against the sum in install-bayan.sh), runs the suite with one bayan capped at 8G (or
#       LAWH_WINDOWS_MAX_MEMORY) and prints the tail of its output. Exit status is the remote `bayan test` status. Writes only in lawh-windows and Bayān's cache.
# use:  bash scripts/windows-check.sh [bayan test options, such as --only "S1"]
#       env: LAWH_WINDOWS_HOST (an ssh host name; else ~/.config/lawh/windows-host, kept out of the repo),
#            LAWH_WINDOWS_ZIG (dir holding zig.exe, put first on PATH; default C:\home\lang\zig\zig-x86_64-windows-0.17.0),
#            LAWH_WINDOWS_MAX_MEMORY (BAYAN_MAX_MEMORY on the Windows host, default 8G),
#            BAYAN_CACHE_MAX_MB (Bayān's cache cap on the Windows host, default 8192),
#            LAWH_WINDOWS_TAIL (lines printed, default 60)
set -euo pipefail
cd "$(dirname "$0")/.."
host=${LAWH_WINDOWS_HOST:-$(cat "$HOME/.config/lawh/windows-host" 2>/dev/null || true)}
[ -n "$host" ] || { echo "windows-check.sh: set LAWH_WINDOWS_HOST or write the ssh name of a Windows x64 host to ~/.config/lawh/windows-host" >&2; exit 1; }
zig=${LAWH_WINDOWS_ZIG:-'C:\home\lang\zig\zig-x86_64-windows-0.17.0'}
max_mem=${LAWH_WINDOWS_MAX_MEMORY:-8G}
ver=$(sed -n "s/^ver=//p" scripts/install-bayan.sh)
# One test at a time unless asked: tests side by side share the processor, and a frame then costs more cycles than its
# budget allows (Bayān 0.5.8 runs them in parallel on Windows by default).
options=""
case " $* " in *" --jobs"*) ;; *) options=" --jobs 1" ;; esac
for a in "$@"; do options="$options \"$a\""; done
work=$(mktemp -d "${TMPDIR:-/tmp}/lawh-windows.XXXXXX")
trap 'rm -rf "$work"' EXIT
git ls-files -z --cached --others --exclude-standard | while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done >"$work/files"
COPYFILE_DISABLE=1 tar --no-xattrs --no-mac-metadata --null -czf "$work/lawh-src.tar.gz" -T "$work/files"
cat >"$work/check.cmd" <<CMD
@echo off
setlocal
cd /d %USERPROFILE%\\lawh-windows || exit /b 1
if exist src rmdir /s /q src
mkdir src
tar -xzf lawh-src.tar.gz -C src || exit /b 1
set ZIP=bayan-$ver-windows-x64.zip
set HOME_=%USERPROFILE%\\lawh-windows\\bayan-$ver
if exist %ZIP% (
  mkdir "%HOME_%"
  tar -xf %ZIP% -C "%HOME_%" || exit /b 1
  del %ZIP%
)
for /f "delims=" %%b in ('dir /s /b "%HOME_%\\bayan.exe"') do set BAYAN=%%b
set PATH=$zig;%PATH%
set BAYAN_MAX_MEMORY=$max_mem
set BAYAN_CACHE_MAX_MB=${BAYAN_CACHE_MAX_MB:-8192}
cd src
"%BAYAN%" --version
"%BAYAN%" test$options
exit /b %ERRORLEVEL%
CMD
perl -pi -e 's/\n/\r\n/' "$work/check.cmd"
ssh -q "$host" 'cmd /c "if not exist %USERPROFILE%\lawh-windows mkdir %USERPROFILE%\lawh-windows"'
if ! ssh -q "$host" "cmd /c if not exist %USERPROFILE%\\lawh-windows\\bayan-$ver exit 1"; then
  sum=$(sed -n 's/.*windows-check.sh: sum=//p' scripts/install-bayan.sh)
  curl -fsSL -o "$work/bayan-$ver-windows-x64.zip" "https://github.com/ikhbat-org/bayan/releases/download/v$ver/bayan-$ver-windows-x64.zip"
  echo "$sum  $work/bayan-$ver-windows-x64.zip" | shasum -a 256 -c - >/dev/null || { echo "windows-check.sh: the bayan archive does not match its sum" >&2; exit 1; }
  scp -q "$work/bayan-$ver-windows-x64.zip" "$host:lawh-windows/"
fi
scp -q "$work/lawh-src.tar.gz" "$work/check.cmd" "$host:lawh-windows/"
ssh -q "$host" 'cmd /c %USERPROFILE%\lawh-windows\check.cmd' 2>&1 | tail -"${LAWH_WINDOWS_TAIL:-60}"
