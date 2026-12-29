# what: render and check the off-screen captures for look-matrix-macos.sh (Python 3 + Pillow).
"""Render and inspect the matrix for look-matrix-macos.sh."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from html import escape
from itertools import product
from math import hypot
from pathlib import Path
import re
import subprocess

from PIL import Image, ImageChops, ImageDraw


PASSIVE = "heading sample-label icon-name image-name canvas-name progress spinner disk status-text pane-first pane-second"
FIELDS = "field-name field-window field-free search-files area-notes font copies due alarm"
BUTTONS = ("button-press checkbox-wrap toggle-preview theme style page panes popup-size documents zoom more hidden-files "
           "switch-english switch-arabic switch-pseudo-long switch-pseudo-rtl command-undo")
COLLECTIONS = "list split grouped-grid icon-grid scroll-bar day"
OVERLAYS = "open-menu open-tip open-dialog open-sheet open-popover"
CONTROLS = (FIELDS + " " + BUTTONS + " " + COLLECTIONS + " " + OVERLAYS + " " + PASSIVE).split()
SELECTABLE = "checkbox-wrap toggle-preview theme style page panes popup-size documents day list grouped-grid icon-grid more hidden-files".split()
OPENABLE = (OVERLAYS + " font due popup-size").split()
ALL_THEMES = ("light", "dark", "hc-light", "hc-dark")


def native_unavailable(control, state):
    if state == "open":
        return "requires AppKit's on-screen popup or panel"
    if control in {"documents", "panes"}:
        return "NSTabView's tab strip renders black in the unordered bitmap"
    if control == "scroll-bar":
        return "NSScroller's thumb does not draw in the unordered bitmap"
    if state == "hover" or (state == "pressed" and control in
                            {"split", "list", "grouped-grid", "icon-grid", "scroll-bar", "day"}):
        return "requires AppKit's native tracking"
    return None


def states(control):
    if control in PASSIVE.split():
        return ["rest", "inactive"]
    result = ["rest", "hover", "pressed", "focus", "disabled", "inactive"]
    if control in FIELDS.split():
        result.append("click-focus")
    if control in SELECTABLE:
        result.append("selected")
    if control in OPENABLE:
        result.append("open")
    return result


@dataclass(frozen=True)
class Case:
    control: str
    state: str
    theme: str
    direction: str

    @property
    def slug(self):
        return "-".join((self.control, self.state, self.theme, self.direction))


@dataclass
class Sample:
    path: Path
    box: tuple

    def read(self):
        with Image.open(self.path) as png:
            return png.convert("RGB")


def render(out, case, backend):
    path = out / backend / f"{case.slug}.png"
    args = ["--look-probe", case.control, case.state, case.theme, case.direction]
    if backend == "lawh":
        height = {"list": 480, "due": 320}.get(case.control, 240)
        args += ["--size", f"420x{height}", "--snapshot-scale", "2", "--snapshot", str(path)]
        program = out / "gallery"
    else:
        args += [str(path)]
        program = out / "appkit-gallery"
    path.unlink(missing_ok=True)
    run = subprocess.run([str(program), *args], text=True, capture_output=True, timeout=25)
    if run.stderr and (run.returncode or "panic" in run.stderr):
        path.with_suffix(".log").write_text(run.stderr)
    match = re.search(r"^box (-?\d+) (-?\d+) (\d+) (\d+)$", run.stdout, re.MULTILINE)
    if run.returncode or not path.exists() or not match:
        raise ValueError(f"{backend}/{case.slug}: no sample ({run.returncode}): {run.stderr[-600:]}")
    x, y, width, height = map(int, match.groups())
    return Sample(path, (x, y, x + width, y + height))


def delta(before, after):
    r, g, b = ImageChops.difference(before, after).split()
    return ImageChops.lighter(r, ImageChops.lighter(g, b))


def count_changed(difference, threshold=12):
    return sum(difference.histogram()[threshold:])


def inside_rounded(x, y, box, radius):
    left, top, right, bottom = box
    if not (left <= x < right and top <= y < bottom):
        return False
    if radius <= 0:
        return True
    dx = max(left + radius - x, x - (right - radius), 0)
    dy = max(top + radius - y, y - (bottom - radius), 0)
    return hypot(dx, dy) <= radius


def ring_errors(rest, focused, field_box, allow_inset=True):
    """Measure the annulus against the unchanged body and independently fit all four corners.

    Coordinates are device pixels at 2x. Use a threshold to ignore subpixel antialiasing and sample
    straight edges well away from the caret, field interior and rounded corners.
    """
    l, t, r, b = field_box
    w, h = focused.size
    mask = delta(rest, focused)
    at = mask.load()
    rgb = focused.load()

    def blue_ring(x, y):
        # The probe keeps the blue accent. Ignore the caret, especially at the right corner of the RTL field.
        red, green, blue = rgb[x, y]
        return at[x, y] >= 18 and blue - red >= 24 and blue - green >= 10

    centers = [(l, (t+b)//2, -1, 0), (r-1, (t+b)//2, 1, 0),
               ((l+r)//2, t, 0, -1), ((l+r)//2, b-1, 0, 1)]

    def widths(outward):
        result = []
        for x, y, dx, dy in centers:
            # An outside stroke starts just past the field's border; an inside stroke starts on it.
            steps = range(1, 10) if outward else range(0, -9, -1)
            n = 0
            perpendicular = range(-4, 5)
            for i in steps:
                hits = 0
                for d in perpendicular:
                    xx, yy = x + i*dx + d*dy, y + i*dy + d*dx
                    hits += 0 <= xx < w and 0 <= yy < h and blue_ring(xx, yy)
                if hits < 5:
                    break
                n += 1
            result.append(n)
        return result

    outer, inner = widths(True), widths(False)
    # Do not reinterpret a partly clipped outward ring as an inward one.
    outward = max(outer) >= 2
    band = outer if outward else inner
    if min(band) < 5 or max(band) - min(band) > 1 or (not outward and not allow_inset):
        return [f"focus left/right/top/bottom: outer={outer}, inner={inner}; expected a complete 3pt annulus"]
    # The macOS gallery fields have a 6pt radius. Grow/shrink both the box and its radius by its ring width;
    # fitting only the silhouette or only the midpoints would miss a non-concentric corner.
    stroke, radius = 6, min(12, (b-t)/2, (r-l)/2)
    if outward:
        outside, ri = (l-stroke, t-stroke, r+stroke, b+stroke), radius
        inside, ro = field_box, radius + stroke
    else:
        outside, ri = field_box, max(0, radius - stroke)
        inside, ro = (l+stroke, t+stroke, r-stroke, b-stroke), radius
    errors = []
    for side_x, side_y in product((0, 1), repeat=2):
        x, y = (l, r)[side_x], (t, b)[side_y]
        xs = range(x-20, x+8) if side_x else range(x-8, x+20)
        ys = range(y-20, y+8) if side_y else range(y-8, y+20)
        both = either = 0
        for px, py in product(xs, ys):
            expected = (inside_rounded(px+0.5, py+0.5, outside, ro)
                        and not inside_rounded(px+0.5, py+0.5, inside, ri))
            actual = 0 <= px < w and 0 <= py < h and blue_ring(px, py)
            both += expected and actual
            either += expected or actual
        if not either or both / either < 0.89:
            errors.append(f"non-concentric corner ({'right' if side_x else 'left'}, {'bottom' if side_y else 'top'}): overlap {both}/{either}")
    return errors


def bounds_errors(img, box, control, state):
    """Prove the fixture did not crop the control; detect paint cut off at a bitmap edge."""
    l, t, r, b = box
    w, h = img.size
    if not (0 <= l < r <= w and 0 <= t < b <= h):
        return [f"control outside bitmap: {box} vs {img.size}"]
    if control == "field-window":  # intentional contact with the window, covered by annulus test
        return []
    if state == "open" and control in {"open-dialog", "open-sheet"}:
        return []  # full-viewport backdrop is intentional; see contact sheets for the panel itself
    # The status bar intentionally meets the bottom and sides. Sample a background away from its box.
    status = control == "status-text"
    bg = Image.new("RGB", img.size, img.getpixel((w//2, 0 if status else h-1)))
    mask = delta(bg, img)
    edges = [(0, 0, w, 1)]
    if not status:
        edges.extend([(0, h-1, w, h), (0, 0, 1, h), (w-1, 0, w, h)])
    # Compare the edge to the plate rather than a golden. The tolerance ignores remote blur tails and AA noise.
    for edge in edges:
        if count_changed(mask.crop(edge), threshold=15) > 3:
            return [f"foreground (content, ring or shadow) runs off the bitmap edge at {edge}"]
    return []


def state_required(control, state):
    return (state in {"open", "selected"} or (state == "pressed" and control == "button-press")
            or (state == "disabled" and control == "search-files"))


def state_errors(control, state, changed):
    if state_required(control, state) and changed < 12:
        return [f"expected a visible {state} change from rest; changed {changed} pixels"]
    return []


def probe_diff(parity_probe, lawh_path, appkit_path):
    run = subprocess.run([str(parity_probe), "diff", str(lawh_path), str(appkit_path)],
                         text=True, capture_output=True, timeout=15)
    match = re.search(r"mean=([0-9.]+)\s+over=([0-9.]+)", run.stdout)
    if run.returncode or not match:
        return None
    return float(match.group(1)), float(match.group(2))


def sheet(out, control, theme, direction, samples, diffs=None):
    """Keep actual-size renders, plus nearest-neighbor 2x views cropped to the control, including paint margins."""
    entries = []
    sheet_diffs = []
    for state in states(control):
        case = Case(control, state, theme, direction)
        row = []
        for backend in ("lawh", "appkit"):
            s = samples.get((case, backend))
            if s is None:
                row.append(None)
                continue
            img = s.read()
            l, t, r, b = s.box
            if state != "open" and not (control == "due" and state in {"pressed", "click-focus"}):
                img = img.crop((max(0, l-20), max(0, t-20), min(img.width, r+20), min(img.height, b+20)))
            row.append(img.resize((img.width*2, img.height*2), Image.Resampling.NEAREST))
        d = diffs.get(case) if diffs else None
        if d is not None:
            sheet_diffs.append(d)
        entries.append((state, row, d))
    width = max(420, max(im.width for _, row, _ in entries for im in row if im is not None))
    heights = [max([im.height for im in row if im is not None] + [45]) for _, row, _ in entries]
    page = Image.new("RGB", (width*2+24, 31+sum(h+25 for h in heights)), "#25262c")
    draw = ImageDraw.Draw(page)
    summary = None
    header = f"{control} / {theme} / {direction} - 2x pixel zoom"
    if sheet_diffs:
        avg_mean = sum(m for m, _ in sheet_diffs) / len(sheet_diffs)
        avg_over = sum(o for _, o in sheet_diffs) / len(sheet_diffs)
        summary = (avg_mean, avg_over)
        header += f"  [diff mean={avg_mean:.2f}% over={avg_over:.2f}%]"
    draw.text((8, 8), header, fill="white")
    y = 30
    for (state, row, d), height in zip(entries, heights):
        for i, (backend, im) in enumerate(zip(("Lawh", "AppKit"), row)):
            x = 8+i*(width+8)
            label = f"{backend}  {state}"
            if backend == "AppKit" and d is not None:
                label += f"  (mean={d[0]:.2f}% over={d[1]:.2f}%)"
            draw.text((x, y), label, fill="white")
            if im is not None:
                page.paste(im, (x, y+17))
            else:
                reason = native_unavailable(control, state) if backend == "AppKit" else None
                draw.text((x, y+21), reason or "capture missing", fill="#ffcd91")
        y += height+25
    name = f"{control}-{theme}-{direction}.png"
    page.save(out / "sheets" / name)
    return name, summary


def run(out, controls, themes=ALL_THEMES, parity_probe=None):
    for directory in ("lawh", "appkit", "sheets"):
        (out / directory).mkdir(exist_ok=True)
    modes = list(product(themes, ("ltr", "rtl")))
    cases = [Case(control, state, *mode) for control, mode in product(controls, modes) for state in states(control)]
    tasks = [(case, backend) for case in cases for backend in ("lawh", "appkit")
             if backend != "appkit" or not native_unavailable(case.control, case.state)]
    failures, observations, samples, diffs = [], [], {}, {}
    with ThreadPoolExecutor(max_workers=4) as pool:
        work = [(case, backend, pool.submit(render, out, case, backend)) for case, backend in tasks]
        for case, backend, future in work:
            try:
                samples[case, backend] = future.result()
            except (ValueError, subprocess.TimeoutExpired) as e:
                failures.append(str(e))
        if parity_probe is not None:
            diff_work = []
            for case in cases:
                law = samples.get((case, "lawh"))
                native = samples.get((case, "appkit"))
                if law and native:
                    diff_work.append((case, pool.submit(probe_diff, parity_probe, law.path, native.path)))
            for case, future in diff_work:
                try:
                    result = future.result()
                    if result is not None:
                        diffs[case] = result
                except subprocess.TimeoutExpired:
                    pass
    for case in cases:
        control, state, theme, direction = case.control, case.state, case.theme, case.direction
        law = samples.get((case, "lawh"))
        if not law:
            continue
        rendered = law.read()
        failures.extend(f"{case.slug}: {e}" for e in bounds_errors(rendered, law.box, control, state))
        if state == "rest":
            continue
        base = samples.get((Case(control, "rest", theme, direction), "lawh"))
        if not base:
            continue
        rest = base.read()
        delta_law = count_changed(delta(rest, rendered))
        native_base = samples.get((Case(control, "rest", theme, direction), "appkit"))
        native = samples.get((case, "appkit"))
        delta_native = count_changed(delta(native_base.read(), native.read())) if native and native_base else None
        observations.append(f"{case.slug}\t{delta_law}\t{delta_native if delta_native is not None else 'unavailable'}")
        failures.extend(f"{case.slug}: {e}" for e in state_errors(control, state, delta_law))
        if control in {"field-name", "field-window", "field-free", "search-files", "area-notes"} and state in {"focus", "click-focus"}:
            if law.box != base.box:
                failures.append(f"{case.slug}: focus moves the field: {base.box} -> {law.box}")
            failures.extend(f"{case.slug}: {e}" for e in ring_errors(rest, rendered, base.box, allow_inset=control != "field-free"))
        if delta_native is not None and delta_native >= 12 and delta_law < 12:
            observations.append(f"{case.slug}\tPARITY GAP\tAppKit changes, Lawh does not")
    pages = []
    for control, (theme, direction) in product(controls, modes):
        if any(k.control == control and k.theme == theme and k.direction == direction for k, _ in samples):
            pages.append(sheet(out, control, theme, direction, samples, diffs))
    (out / "states.tsv").write_text("case\tlawh changed pixels\tappkit changed pixels\n" + "\n".join(observations) + "\n")
    diff_link = ""
    if parity_probe is not None:
        diff_lines = [f"{case.slug}\t{diffs[case][0]:.2f}\t{diffs[case][1]:.2f}" for case in cases if case in diffs]
        (out / "parity-diff.tsv").write_text("case\tmean_pct\tover_pct\n" + "\n".join(diff_lines) + "\n")
        diff_link = ' / <a href="parity-diff.tsv">Parity diff</a>'
    (out / "checks.txt").write_text("\n".join(failures) + ("\n" if failures else "All pixel checks passed.\n"))
    items = []
    for p, summary in pages:
        extra = f" (diff mean={summary[0]:.2f}% over={summary[1]:.2f}%)" if summary is not None else ""
        items.append(f'<li><a href="sheets/{p}">{escape(p)}</a>{escape(extra)}</li>')
    entries = "\n".join(items)
    (out / "index.html").write_text(f'<!doctype html>\n<meta charset="utf-8"><title>macOS look matrix</title>\n'
                                    f'<h1>macOS look matrix</h1><p><a href="checks.txt">Checks</a> / '
                                    f'<a href="states.tsv">State differences</a>{diff_link}</p><ul>{entries}</ul>\n')
    print(f"{len(samples)}/{len(tasks)} captures; {len(pages)} sheets; {len(failures)} failures: {out / 'index.html'}")
    for failure in failures[:25]:
        print(failure)
    return bool(failures)


def self_test():
    size = (220, 120)
    box = (30, 30, 190, 90)

    def shape(w, offset=0, radius=12, shift=0, bg="white", ring="#80a7ff", fill="#f4f4f4"):
        l, t, r, b = box
        plate = Image.new("RGB", size, bg)
        ImageDraw.Draw(plate).rounded_rectangle((l-w+shift, t-w+offset, r+w-1+shift, b+w-1+offset),
                                                radius+w, fill=ring)
        ImageDraw.Draw(plate).rounded_rectangle((l, t, r-1, b-1), 12, fill=fill)
        return plate

    rest, focused = shape(0), shape(6)
    assert not ring_errors(rest, focused, box), ring_errors(rest, focused, box)
    # High-contrast solid accent rings (hc-light #0a2fa8 on white, hc-dark #9dbbff on black).
    assert not ring_errors(shape(0, bg="#ffffff", ring="#0a2fa8", fill="#ffffff"),
                           shape(6, bg="#ffffff", ring="#0a2fa8", fill="#ffffff"), box), "hc-light ring failed"
    assert not ring_errors(shape(0, bg="#000000", ring="#9dbbff", fill="#000000"),
                           shape(6, bg="#000000", ring="#9dbbff", fill="#000000"), box), "hc-dark ring failed"
    assert ring_errors(rest, shape(4), box), "thin ring passed"
    assert ring_errors(rest, shape(6, radius=3), box), "non-concentric ring passed"
    assert ring_errors(rest, shape(6, shift=4), box), "shifted ring passed"
    # The scroll clip erases part of the annulus, without changing the underlying field.
    clipped = focused.copy()
    clipped.paste(rest.crop((0, 0, 30, 120)), (0, 0))
    assert ring_errors(rest, clipped, box), "ancestor-clipped ring passed"
    # Move the same fixture to the bitmap boundary: the outward ring clips at x=0.
    assert ring_errors(rest.crop((30, 0, 220, 120)), focused.crop((30, 0, 220, 120)), (0, 30, 160, 90)), "window-clipped ring passed"
    assert not bounds_errors(rest, box, "open-menu", "open")
    ImageDraw.Draw(rest).rectangle((80, 0, 140, 12), fill="#dcdcdc")
    assert bounds_errors(rest, box, "open-menu", "open"), "clipped shadow passed"
    assert bounds_errors(rest, (0, -1, 20, 12), "button-press", "rest"), "clipped content passed"
    assert state_errors("button-press", "pressed", 0), "missing pressed state passed"
    print("pixel checks reject thin, eccentric, shifted and clipped rings, clipped paint, and unchanged pressed state")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path, nargs="?")
    parser.add_argument("--only", choices=CONTROLS)
    parser.add_argument("--themes", help="comma-separated subset of light,dark,hc-light,hc-dark")
    parser.add_argument("--parity-probe", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
    elif args.out is None:
        parser.error("output directory is required")
    else:
        themes = ALL_THEMES
        if args.themes:
            themes = tuple(t.strip() for t in args.themes.split(",") if t.strip())
            bad = [t for t in themes if t not in ALL_THEMES]
            if not themes or bad:
                parser.error(f"invalid --themes: {', '.join(bad) if bad else 'empty'}")
        probe = args.parity_probe.resolve() if args.parity_probe else None
        raise SystemExit(run(args.out.resolve(), [args.only] if args.only else CONTROLS,
                             themes=themes, parity_probe=probe))
