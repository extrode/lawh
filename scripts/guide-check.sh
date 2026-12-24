#!/bin/bash
# what: check docs/guide/ against its samples: each quote (a code block after `<!-- quote: <file> -->`) stands in that
#       file as written, no block of code is without a quote, links lead somewhere, every sample passes `bayan check`
#       with no warning of its own, and samples/12-errors/wrong gives the errors its comments name. `--run` also builds
#       each program (debug) and compares what the `<!-- run: <sample> -->` blocks say it prints. One compile at a time;
#       no window. Writes only under tmp/ and the samples' ignored out/.
# use:  bash scripts/guide-check.sh [--quotes | --run] [<sample>…]   (--quotes: compile nothing)
set -euo pipefail
cd "$(dirname "$0")/.."
mode=check
case "${1:-}" in
  --quotes | --run) mode=${1#--}; shift ;;
  -*) echo "use: bash scripts/guide-check.sh [--quotes | --run] [<sample>…]" >&2; exit 2 ;;
esac
bayan=${BAYAN:-}
if [ -z "$bayan" ] && [ "$mode" != quotes ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
  [ -n "$bayan" ] || { echo "guide-check: no bayan; set BAYAN" >&2; exit 1; }
fi
exec python3 -I - "$mode" "$bayan" "$@" <<'PY'
import json, os, re, shlex, subprocess, sys

mode, bayan, only = sys.argv[1], sys.argv[2], sys.argv[3:]
guide = "docs/guide"
bad = []
quotes = 0
runs = []


def lines_of(text):
    """The lines of a block without the indent they share."""
    rows = text.rstrip("\n").split("\n")
    pad = min((len(r) - len(r.lstrip()) for r in rows if r.strip()), default=0)
    return [r[pad:].rstrip() for r in rows]


def stands_in(block, source):
    """Whether `block` is in `source` as whole lines, at any one indent. A line `// …` skips lines of the source."""
    parts, part = [], []
    for row in block:
        if row.strip() in ("// …", "/* … */", "# …"):
            parts.append(part)
            part = []
        else:
            part.append(row)
    parts.append(part)
    at = 0
    pads = None
    for part in parts:
        while part and not part[0]:
            part = part[1:]
        while part and not part[-1]:
            part = part[:-1]
        if not part:
            continue
        for i in range(at, len(source) - len(part) + 1):
            first = source[i]
            pad = first[: len(first) - len(first.lstrip())]
            own = part[0][: len(part[0]) - len(part[0].lstrip())]
            if not pad.endswith(own):
                continue
            pad = pad[: len(pad) - len(own)]
            if pads is not None and pad != pads:
                continue
            if all(source[i + k] == ((pad + p) if p else "") for k, p in enumerate(part)):
                at, pads = i + len(part), pad
                break
        else:
            return False
    return True


for name in sorted(os.listdir(guide)):
    if not name.endswith(".md"):
        continue
    path = f"{guide}/{name}"
    text = open(path, encoding="utf-8").read()
    rows = text.split("\n")
    mark, lang, start, block = None, None, 0, []
    for n, row in enumerate(rows, 1):
        if lang is not None:
            if row != "```":
                block.append(row)
                continue
            if mark and mark[0] == "quote":
                quotes += 1
                file = f"{guide}/{mark[1]}"
                if not os.path.isfile(file):
                    bad.append(f"{path}:{start}: no file {file}")
                else:
                    source = [r.rstrip() for r in open(file, encoding="utf-8").read().split("\n")]
                    if not stands_in(lines_of("\n".join(block)), source):
                        bad.append(f"{path}:{start}: not in {file} as written")
            elif mark:
                runs.append((path, start, mark[1], block))
            elif lang not in ("console", "text"):
                bad.append(f"{path}:{start}: a block of {lang or 'code'} without `<!-- quote: … -->`")
            mark, lang = None, None
            continue
        if m := re.fullmatch(r"<!-- (quote|run): (\S+) -->", row):
            mark = (m[1], m[2])
        elif row.startswith("```"):
            lang, start, block = row[3:], n, []
        elif row.strip() and mark:
            bad.append(f"{path}:{n}: `<!-- {mark[0]}: … -->` has no block after it")
            mark = None
    prose = re.sub(r"```.*?\n```", "", text, flags=re.S)
    for link in re.findall(r"\]\(([^)#\s]+)[^)]*\)", prose):
        if "://" not in link and not os.path.exists(os.path.normpath(f"{guide}/{link}")):
            bad.append(f"{path}: the link {link} leads nowhere")

samples = []
for top, dirs, files in os.walk(f"{guide}/samples"):
    dirs[:] = sorted(d for d in dirs if d not in ("out", "tmp"))
    if "package.byn" in files:
        samples.append(os.path.relpath(top, f"{guide}/samples"))


def diagnostics(sample):
    """The errors and warnings in the sample's own files: Lawh's own are Lawh's affair."""
    r = subprocess.run([bayan, "check", f"{guide}/samples/{sample}", "--diagnostics", "json"],
                       stdin=subprocess.DEVNULL, capture_output=True, text=True)
    found = []
    for row in r.stderr.split("\n"):
        if not row.startswith("{"):
            continue
        d = json.loads(row)
        file = os.path.normpath(d.get("file") or "")
        if d["severity"] == "error" or (d["severity"] == "warning" and "src/kit/" not in file):
            span = d.get("span") or {}
            found.append((d["severity"], d["code"], file, span.get("line", 0), d["message"]))
    if r.returncode not in (0, 1) or (r.returncode == 1 and not found):
        bad.append(f"{sample}: bayan check ended with {r.returncode}: {r.stderr[-300:]}")
    return found


if mode != "quotes":
    for s in samples:
        if only and s not in only:
            continue
        print(f"check {s}", flush=True)
        found = diagnostics(s)
        if s.endswith("/wrong"):
            got = {(code, line) for sev, code, file, line, _ in found if sev == "error"}
            for top, _, files in os.walk(f"{guide}/samples/{s}/src"):
                for f in files:
                    for n, row in enumerate(open(f"{top}/{f}", encoding="utf-8"), 1):
                        if (m := re.search(r"// (BYN\d{4})$", row.rstrip())) and (m[1], n) not in got:
                            bad.append(f"{top}/{f}:{n}: no {m[1]} here any more")
            continue
        for sev, code, file, line, message in found:
            bad.append(f"{s}: {sev} {code} {file}:{line}: {message}")

if mode == "run":
    built = {}
    for path, start, s, block in runs:
        if only and s not in only:
            continue
        here = f"{guide}/samples/{s}"
        if s not in built:
            print(f"build {s}", flush=True)
            exe = os.path.abspath(f"tmp/guide-check/{s}")
            os.makedirs(os.path.dirname(exe), exist_ok=True)
            r = subprocess.run([bayan, "build", here, "--mode", "debug", "-o", exe],
                               stdin=subprocess.DEVNULL, capture_output=True, text=True)
            built[s] = exe if r.returncode == 0 else None
            if r.returncode:
                bad.append(f"{s}: does not build: {r.stderr[-400:]}")
        if built[s] is None:
            continue
        command, want = None, []
        for row in block + ["$ "]:
            if not row.startswith("$ "):
                want.append(row)
                continue
            if command:
                words = shlex.split(command)
                if words[:3] != ["bayan", "run", "--"] or "--fake-host" not in words:
                    bad.append(f"{path}:{start}: only `bayan run -- --fake-host …` is run")
                else:
                    r = subprocess.run([built[s]] + words[3:], cwd=here, stdin=subprocess.DEVNULL,
                                       capture_output=True, text=True, timeout=60)
                    if r.stdout.rstrip("\n").split("\n") != want:
                        bad.append(f"{path}:{start}: `{command}` prints {(r.stdout + r.stderr)!r}")
            command, want = row[2:], []

for b in bad:
    print(b, file=sys.stderr)
print(f"guide-check: {quotes} quotes, {len(samples)} samples, {len(runs)} runs named; {len(bad)} wrong")
sys.exit(1 if bad else 0)
PY
