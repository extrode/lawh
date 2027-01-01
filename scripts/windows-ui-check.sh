#!/usr/bin/env bash
# what: run Windows UI scripts on a logged-on Windows x64 host (spec 022 R54, U mode) over ssh + scheduled task.
#       Cross-compiles demos on the Mac (`bayan build --target windows-x64`), copies them to C:\Users\Public\lawh-ui
#       on the Windows box (readable by the interactive `agent` user), launches them in that logged-on desktop session
#       with `schtasks /create /it` + `/run`, waits for `done.txt`, copies logs and PNGs back to tmp/windows-ui-check/,
#       and removes the scheduled task and remote folder on exit. Compares driven (`--ui-script`) vs snapshot (`--keys`)
#       event logs and PNGs across scales (`LAWH_SCALE=1,1.25,1.5,2`) and against testdata/golden/windows/.
#       The suite first runs the programs that judge themselves (spec 022's spikes and the notify demo), one task each;
#       the shell spike moves the real pointer, so leave the mouse alone while it runs.
# use:  scripts/windows-ui-check.sh [--write] [--offscreen] [--scales 1,1.25,1.5,2] [--case <name>] [--dry-run]
#       scripts/windows-ui-check.sh --scales 1    # a quick run; a release takes the default, every scale
#       scripts/windows-ui-check.sh --entry <main.byn> [--size 900x640] [--script <steps>] [--scale 1.25] [--offscreen]
#       scripts/windows-ui-check.sh --exe <program.exe> [--args "..."] [--scale 1] [--offscreen]
#       env: LAWH_WINDOWS_HOST (ssh host name, e.g. wlt1; else ~/.config/lawh/windows-host),
#            LAWH_WINDOWS_UI_USER (logged-on desktop user; default agent),
#            LAWH_WINDOWS_UI_TIMEOUT (seconds to wait per task; default 120),
#            JOBS (cross-builds at once; default 4),
#            BAYAN (path to pinned bayan binary; defaults to tmp/bayan/bayan-<ver>-macos-arm64/bayan)
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

ver=$(sed -n 's/^ver=//p' scripts/install-bayan.sh)
default_bayan="$root/tmp/bayan/bayan-$ver-macos-arm64/bayan"
bayan=${BAYAN:-$default_bayan}
host=${LAWH_WINDOWS_HOST:-$(cat "$HOME/.config/lawh/windows-host" 2>/dev/null || true)}
ui_user=${LAWH_WINDOWS_UI_USER:-agent}
timeout=${LAWH_WINDOWS_UI_TIMEOUT:-120}
jobs=${JOBS:-4}
# This tree's programs outgrow Bayān's default cache cap (2048 MB), and builds then evict each other.
export BAYAN_CACHE_MAX_MB=${BAYAN_CACHE_MAX_MB:-8192}

write=0
offscreen=0
dry_run=0
scales="1,1.25,1.5,2"
only_case=""
single_entry=""
single_exe=""
single_size="900x640"
single_script=""
single_scale="1"
single_args=""
single_snapshot="single.png"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --write) write=1; shift ;;
    --offscreen) offscreen=1; shift ;;
    --dry-run) dry_run=1; shift ;;
    --scales) scales=${2:?--scales needs a value}; shift 2 ;;
    --case) only_case=${2:?--case needs a value}; shift 2 ;;
    --entry) single_entry=${2:?--entry needs a value}; shift 2 ;;
    --exe) single_exe=${2:?--exe needs a value}; shift 2 ;;
    --size) single_size=${2:?--size needs a value}; shift 2 ;;
    --script) single_script=${2:?--script needs a value}; shift 2 ;;
    --scale) single_scale=${2:?--scale needs a value}; shift 2 ;;
    --args) single_args=${2:?--args needs a value}; shift 2 ;;
    --snapshot) single_snapshot=${2:?--snapshot needs a value}; shift 2 ;;
    -h|--help)
      sed -n '2,18p' "$0" | sed 's/^# \?//'
      exit 0
      ;;
    *)
      echo "windows-ui-check.sh: unknown option: $1" >&2
      exit 2
      ;;
  esac
done

if [[ $dry_run == 0 && -z "$host" ]]; then
  echo "windows-ui-check.sh: set LAWH_WINDOWS_HOST (e.g. wlt1) or write the ssh name to ~/.config/lawh/windows-host" >&2
  exit 1
fi
if [[ -z "$single_exe" && ! -x "$bayan" ]]; then
  echo "windows-ui-check.sh: bayan binary not executable at $bayan (set BAYAN)" >&2
  exit 1
fi

dir="tmp/windows-ui-check"
results="$dir/results"
remote_dir='C:\Users\Public\lawh-ui'
remote_scp_dir='/C:/Users/Public/lawh-ui'
task_name="lawh-ui"
remote_active=0
remote_failed=0

# Every ssh and scp below shares one connection. A nested run (a program that judges itself) uses the outer run's.
mux=${LAWH_WINDOWS_UI_MUX:-}
own_mux=0
if [[ -z "$mux" && $dry_run == 0 ]]; then
  # In /tmp, not $TMPDIR: a socket's path is at most about 100 characters.
  mux=$(mktemp -d /tmp/lawh-ssh.XXXXXX)
  own_mux=1
  export LAWH_WINDOWS_UI_MUX=$mux
fi
mux_opts=(-o ControlMaster=auto -o ControlPersist=60 -o "ControlPath=$mux/s")
ssh() { command ssh "${mux_opts[@]}" "$@"; }
scp() { command scp "${mux_opts[@]}" "$@"; }

cleanup() {
  if [[ $remote_active == 1 && $dry_run == 0 && -n "$host" ]]; then
    ssh -q "$host" "cmd /c \"schtasks /end /tn $task_name >nul 2>&1 & schtasks /delete /tn $task_name /f >nul 2>&1 & if exist $remote_dir rmdir /s /q $remote_dir\"" || true
  fi
  if [[ $own_mux == 1 ]]; then
    ssh -O exit "$host" 2>/dev/null || true
    rm -f "${mux:?}/s"
    rmdir "$mux" || true
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -p "$dir" "$results"
[[ $dry_run == 0 ]] && mkdir -p testdata/golden/windows

# A failed build leaves no $out.
build_win() {
  local src=$1 out=$2
  if [[ $dry_run == 1 ]]; then
    echo "[dry-run] $bayan build --target windows-x64 $src -o $out"
    return 0
  fi
  rm -f "${out:?}"
  "$bayan" build --target windows-x64 "$src" -o "$out" >"$out.log" 2>&1 \
    || { rm -f "${out:?}"; tail -30 "$out.log" >&2; echo "windows-ui-check.sh: failed to cross-build $src" >&2; return 1; }
}

# build_win in the background, at most $jobs at once. The caller waits, then looks for each $out.
spawn_build() {
  while [[ $(jobs -rp | wc -l) -ge $jobs ]]; do wait -n 2>/dev/null || sleep 0.2; done
  build_win "$@" &
}

# Runs the batch and copies its results back. A batch that ran and exited non-zero sets remote_failed=1 and returns 0, so
# the caller can still compare what came back; a timeout stops the programs, copies what they wrote and returns 1.
run_remote_batch() {
  local cmd_file=$1
  shift
  local files=("$@")

  if [[ $dry_run == 1 ]]; then
    echo "[dry-run] host=${host:-<unset>} user=$ui_user remote=$remote_dir task=$task_name"
    echo "[dry-run] stage files: ${files[*]} $cmd_file"
    echo "[dry-run] schtasks /create /tn $task_name /tr \"cmd /c $remote_dir\\run-ui.cmd\" /sc ONCE /st 00:00 /ru $ui_user /it /f"
    echo "[dry-run] schtasks /run /tn $task_name"
    return 0
  fi

  # Convert runner script to CRLF for cmd.exe and generate a PowerShell launcher that
  # reliably targets the active interactive RDP/console desktop via Register-ScheduledTask.
  perl -pe 's/\r?\n/\r\n/' "$cmd_file" >"$dir/run-ui.cmd"
  cat >"$dir/launch-ui.ps1" <<EOF
\$ErrorActionPreference = 'Stop'
Unregister-ScheduledTask -TaskName '$task_name' -Confirm:\$false -ErrorAction SilentlyContinue
\$action = New-ScheduledTaskAction -Execute 'cmd.exe' -Argument '/c $remote_dir\\run-ui.cmd' -WorkingDirectory '$remote_dir'
\$principal = New-ScheduledTaskPrincipal -UserId '$ui_user' -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName '$task_name' -Action \$action -Principal \$principal -Force | Out-Null
Start-ScheduledTask -TaskName '$task_name'
EOF

  remote_active=1
  ssh -q "$host" "powershell -NoProfile -Command \"if (Test-Path '$remote_dir') { Remove-Item -Recurse -Force '$remote_dir' }; New-Item -ItemType Directory -Force -Path '$remote_dir\\out' | Out-Null\""
  scp -q "${files[@]}" "$dir/run-ui.cmd" "$dir/launch-ui.ps1" "$host:$remote_scp_dir/"
  if [[ ${stage_locales:-0} == 1 ]]; then
    scp -q -r "src/demos/gallery/locales" "$host:$remote_scp_dir/locales"
  fi

  ssh -q "$host" "powershell -NoProfile -ExecutionPolicy Bypass -File $remote_dir\\launch-ui.ps1"

  local waited=0
  while (( waited < timeout )); do
    if ssh -q "$host" "cmd /c \"if exist $remote_dir\\done.txt (exit 0) else (exit 1)\""; then
      break
    fi
    sleep 1
    waited=$((waited + 1))
  done

  if (( waited >= timeout )); then
    echo "windows-ui-check.sh: timed out after ${timeout}s waiting for $task_name on $host" >&2
    # Ending the task can leave its program running, which holds the log and the remote folder open.
    ssh -q "$host" "powershell -NoProfile -Command \"Stop-ScheduledTask -TaskName '$task_name' -ErrorAction SilentlyContinue; Get-Process | Where-Object { \$_.Path -like '$remote_dir\\*' } | Stop-Process -Force\"" || true
    if scp -q "$host:$remote_scp_dir/out/*" "$results/"; then
      tail -40 "$results/run.log" >&2 || true
    fi
    return 1
  fi

  rm -rf "$results"
  scp -q -r "$host:$remote_scp_dir/out" "$results" || mkdir -p "$results"
  scp -q "$host:$remote_scp_dir/done.txt" "$results/done.txt" 2>/dev/null || true

  local rc
  rc=$(tr -d '\r\n' <"$results/done.txt" 2>/dev/null || echo "1")
  if [[ "$rc" != "0" ]]; then
    echo "windows-ui-check.sh: remote run exited with status $rc" >&2
    [[ -f "$results/run.log" ]] && tail -40 "$results/run.log" >&2
    remote_failed=1
  fi
  return 0
}

events_from_log() {
  local out=$1 how=$2
  grep '^event ' "$out" | tr -d '\r' | sed -E 's/^(event key .*) code [0-9]+$/\1/' \
    | awk -v w="$how" '
      function rint(v) { return int(v + (v >= 0 ? 0.5 : -0.5)) }
      w == "window" && !d && $0 == "event focus in" { d = 1; next }
      w == "window" && /^event tick / { next }
      $1 == "event" && $2 == "mouse" && NF >= 5 { $4 = rint($4); $5 = rint($5) }
      { print }
    ' || true
}

# Prints the side of the wide gallery's scroll bar thumb at scale 1: right in English, left when the layout is flipped.
thumb_side() {
  python3 - "$1" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("L")
dark = [im.getpixel((x, 200)) < 160 for x in (16, im.width - 17)]
print({(True, False): "left", (False, True): "right"}.get(tuple(dark), "none"))
PY
}

# Single executable / entry point mode (used for spikes like `pump --show` or one-off UI scripts).
if [[ -n "$single_entry" || -n "$single_exe" ]]; then
  exe_local="$single_exe"
  if [[ -n "$single_entry" ]]; then
    exe_local="$dir/single.exe"
    build_win "$single_entry" "$exe_local"
  fi
  exe_name=$(basename "$exe_local")
  run_cmd="$dir/run-ui.unix.cmd"
  {
    echo "@echo off"
    echo "setlocal"
    echo "cd /d $remote_dir"
    echo "if not exist \"$remote_dir\\out\" mkdir \"$remote_dir\\out\""
    echo "set LAWH_DAMAGE_CHECK=1"
    echo "set LAWH_SCALE=$single_scale"
    [[ $offscreen == 1 ]] && echo "set LAWH_OFFSCREEN=1"
    if [[ -n "$single_script" ]]; then
      echo "\"$remote_dir\\$exe_name\" --size $single_size --ui-script \"$single_script\" --snapshot \"$remote_dir\\out\\$single_snapshot\" --log-events $single_args >\"$remote_dir\\out\\run.log\" 2>&1"
    else
      echo "\"$remote_dir\\$exe_name\" $single_args >\"$remote_dir\\out\\run.log\" 2>&1"
    fi
    echo "set RC=%ERRORLEVEL%"
    echo ">\"$remote_dir\\done.txt\" echo %RC%"
    echo "exit /b %RC%"
  } >"$run_cmd"

  run_remote_batch "$run_cmd" "$exe_local"
  [[ $remote_failed == 0 ]] || exit 1
  if [[ $dry_run == 0 ]]; then
    echo "windows-ui-check.sh: single run ok (logs and PNGs in $results)"
  fi
  exit 0
fi

# Programs that judge themselves: name|main.byn|args|seconds to wait|line the log must have. Each must also exit 0.
programs=(
  "spike-com|tools/windows-spike/com/main.byn||$timeout|^ok$"
  "spike-pump|tools/windows-spike/pump/main.byn||$timeout|^ok idle for 200 ms"
  "spike-shell|tools/windows-spike/shell/main.byn||$timeout|^ok SHDoDragDrop"
  "notify|demo/notify/main.byn|--ui-script wait:2000 --log-events|15|^event resize"
)
for c in "${programs[@]}"; do
  IFS='|' read -r name src _ <<<"$c"
  [[ -n "$only_case" && "$name" != "$only_case" ]] && continue
  spawn_build "$src" "$dir/$name.exe"
done
wait
ran=0
programs_failed=0
for c in "${programs[@]}"; do
  IFS='|' read -r name src args wait_s expect <<<"$c"
  [[ -n "$only_case" && "$name" != "$only_case" ]] && continue
  ran=$((ran + 1))
  flags=(--exe "$dir/$name.exe")
  [[ -n "$args" ]] && flags+=(--args "$args")
  [[ $offscreen == 1 ]] && flags+=(--offscreen)
  [[ $dry_run == 1 ]] && flags+=(--dry-run)
  if [[ $dry_run == 0 && ! -f "$dir/$name.exe" ]]; then
    echo "windows-ui-check.sh: $name: not built" >&2
    programs_failed=$((programs_failed + 1))
  elif ! LAWH_WINDOWS_UI_TIMEOUT=$wait_s bash "$0" "${flags[@]}"; then
    echo "windows-ui-check.sh: $name: failed" >&2
    programs_failed=$((programs_failed + 1))
  elif [[ $dry_run == 0 ]] && ! tr -d '\r' <"$results/run.log" | grep -q "$expect"; then
    echo "windows-ui-check.sh: $name: no line matches $expect" >&2
    programs_failed=$((programs_failed + 1))
  elif [[ $dry_run == 0 ]]; then
    echo "windows-ui-check.sh: $name: ok"
  fi
done
if [[ $ran == 1 && -n "$only_case" ]]; then
  exit $((programs_failed > 0))
fi

# Suite mode: mirrors macOS UI script checks (caret, edit, window, gallery across scales). A fifth field names the one
# scale a case runs at: a golden is an uncompressed PNG, 15 MB for the wide gallery at 2. Each resize is a
# frame, and a language's catalogs load one a frame (a `wait:` has other ticks in a snapshot).
cases=(
  "caret-walk|bidi-caret|900x240|right,right,right,right,shift-left,end,home,shift-right,text:61,text:d8a7,click:100x60,backspace,delete,ctrl-z,ctrl-shift-z,up,down,right"
  "caret-resize|bidi-caret|900x240|end,left,resize:640x320,left"
  "caret-mouse|bidi-caret|900x240|click:150x80,text:41,drag:60x80-300x90,shift-click:520x70,click:100x10,shift-click:700x60"
  "caret-scroll|bidi-caret|900x240|ctrl-click:100x80,scroll:0x-30@100x80,scroll:12x5@300x100"
  "drive-drag-outside|bidi-caret|900x240|drag:300x80--40x80,text:41,mouse-down:200x80,mouse-move:200x-30,mouse-move:950x300,mouse-up:950x300,shift-left"
  "window-basic|window|900x560|text:61,left,click:200x100,resize:500x560"
  "gallery-en|gallery|900x640|resize:640x640,resize:700x640,resize:640x600"
  "gallery-ar|gallery|900x640|ctrl-2,resize:640x640,resize:700x640,resize:640x600"
  "gallery-wide-en|gallery|1200x800|resize:1100x800,resize:1200x700,resize:1200x800|1"
  "gallery-wide-ar|gallery|1200x800|ctrl-2,resize:1100x800,resize:1200x700,resize:1200x800|1"
)

IFS=',' read -r -a scale_list <<<"$scales"

# Collect unique demos needed for selected cases.
demos=()
selected=()
for c in "${cases[@]}"; do
  IFS='|' read -r name demo size script only_scale <<<"$c"
  if [[ -n "$only_case" && "$name" != "$only_case" ]]; then
    continue
  fi
  selected+=("$c")
  seen=0
  for d in "${demos[@]:-}"; do
    [[ "$d" == "$demo" ]] && seen=1
  done
  [[ $seen == 0 ]] && demos+=("$demo")
done

if [[ ${#selected[@]} == 0 ]]; then
  echo "windows-ui-check.sh: no case matched --case $only_case" >&2
  exit 2
fi

stage_bins=()
stage_locales=0
for demo in "${demos[@]}"; do spawn_build "demo/$demo/main.byn" "$dir/$demo.exe"; done
wait
for demo in "${demos[@]}"; do
  [[ $dry_run == 1 || -f "$dir/$demo.exe" ]] || exit 1
  stage_bins+=("$dir/$demo.exe")
  [[ "$demo" == "gallery" ]] && stage_locales=1
done

run_cmd="$dir/run-ui.unix.cmd"
{
  echo "@echo off"
  echo "setlocal EnableDelayedExpansion"
  echo "cd /d $remote_dir"
  echo "if not exist \"$remote_dir\\out\" mkdir \"$remote_dir\\out\""
  echo "set LAWH_DAMAGE_CHECK=1"
  [[ $offscreen == 1 ]] && echo "set LAWH_OFFSCREEN=1"
  echo "set FAIL=0"
  echo "type nul >\"$remote_dir\\out\\run.log\""
  for c in "${selected[@]}"; do
    IFS='|' read -r name demo size script only_scale <<<"$c"
    extra_args=""
    [[ "$demo" == "gallery" ]] && extra_args="--locales locales "
    for sc in "${scale_list[@]}"; do
      [[ -n "$only_scale" && "$sc" != "$only_scale" ]] && continue
      tag="${name}-s${sc//./p}"
      for how in window snap; do
        flag="--keys"
        [[ $how == window ]] && flag="--ui-script"
        echo "set LAWH_SCALE=$sc"
        echo "\"$remote_dir\\$demo.exe\" ${extra_args}--size $size $flag \"$script\" --snapshot \"$remote_dir\\out\\$tag-$how.png\" --log-events >\"$remote_dir\\out\\$tag-$how.out\" 2>&1"
        echo "if errorlevel 1 ("
        echo "  echo FAIL $tag $how>>\"$remote_dir\\out\\run.log\""
        echo "  set FAIL=1"
        echo ")"
      done
    done
  done
  echo ">\"$remote_dir\\done.txt\" echo !FAIL!"
  echo "exit /b !FAIL!"
} >"$run_cmd"

run_remote_batch "$run_cmd" "${stage_bins[@]}"

if [[ $dry_run == 1 ]]; then
  echo "[dry-run] planned ${#selected[@]} cases x ${#scale_list[@]} scales ($scales)"
  exit 0
fi

fail=$remote_failed
checked=0
frames_failed=0
for c in "${selected[@]}"; do
  IFS='|' read -r name demo size script only_scale <<<"$c"
  for sc in "${scale_list[@]}"; do
    [[ -n "$only_scale" && "$sc" != "$only_scale" ]] && continue
    tag="${name}-s${sc//./p}"
    checked=$((checked + 1))
    case_fail=0
    for how in window snap; do
      out="$results/$tag-$how.out"
      if [[ ! -f "$out" ]]; then
        echo "windows-ui-check.sh: $tag: missing $how output" >&2
        case_fail=1
        continue
      fi
      if grep -q 'LAWH_DAMAGE_CHECK' "$out"; then
        echo "windows-ui-check.sh: $tag: $how failed damage check" >&2
        case_fail=1
      fi
      events_from_log "$out" "$how" >"$results/$tag-$how.log"
    done
    if [[ ! -s "$results/$tag-snap.log" ]] || ! diff -q "$results/$tag-snap.log" "$results/$tag-window.log" >/dev/null; then
      echo "windows-ui-check.sh: $tag: window events differ from snapshot events:" >&2
      { diff "$results/$tag-snap.log" "$results/$tag-window.log" || true; } | head -8 >&2
      case_fail=1
    fi
    if [[ ! -f "$results/$tag-snap.png" || ! -f "$results/$tag-window.png" ]] || ! cmp -s "$results/$tag-snap.png" "$results/$tag-window.png"; then
      echo "windows-ui-check.sh: $tag: window PNG differs from snapshot PNG" >&2
      case_fail=1
    fi
    case $name in
      gallery-wide-en) side=right ;;
      gallery-wide-ar) side=left ;;
      *) side="" ;;
    esac
    if [[ -n "$side" && "$(thumb_side "$results/$tag-snap.png")" != "$side" ]]; then
      echo "windows-ui-check.sh: $tag: the scroll bar is not on the $side" >&2
      case_fail=1
    fi
    golden="testdata/golden/windows/$tag.png"
    if [[ $write == 1 && $case_fail == 0 && $remote_failed == 0 ]]; then
      cp "$results/$tag-snap.png" "$golden"
    fi
    if [[ -f "$golden" ]]; then
      if ! cmp -s "$results/$tag-snap.png" "$golden"; then
        echo "windows-ui-check.sh: $tag: frame differs from $golden" >&2
        case_fail=1
      fi
    elif [[ $write == 0 ]]; then
      echo "windows-ui-check.sh: $tag: missing golden $golden (run with --write)" >&2
      case_fail=1
    fi
    [[ $case_fail == 1 ]] && { fail=1; frames_failed=$((frames_failed + 1)); }
  done
done

[[ $checked == 0 ]] && { echo "windows-ui-check.sh: no case runs at --scales $scales" >&2; exit 2; }
[[ $programs_failed -gt 0 ]] && fail=1
echo "windows-ui-check.sh: $((checked - frames_failed)) of $checked frame checks and $((ran - programs_failed)) of $ran programs passed"
exit $fail
