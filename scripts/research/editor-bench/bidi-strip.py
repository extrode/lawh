# what: one frame strip per editor from r2-act.sh bidi-walk shots: each row an editor, each column a → press (0-13),
#       each frame the top-left crop of its window, scaled down. For judging the caret walk by eye.
# use:  python3 -I bidi-strip.py <shots-dir> <out.png> <editor>...   [CROP=x,y,w,h in pixels of the shot; CROPS per editor]
import os, sys
from PIL import Image, ImageDraw
d, out, eds = sys.argv[1], sys.argv[2], sys.argv[3:]
crop = tuple(int(v) for v in os.environ.get("CROP", "0,0,1280,440").split(","))
# per-editor crops around line 1: CROPS="midad=80,75,300,45;zed=130,225,300,45"
crops = {k: tuple(int(v) for v in c.split(",")) for k, c in (p.split("=") for p in os.environ.get("CROPS", "").split(";") if p)}
rows = []
for e in eds:
    fs = sorted(f for f in os.listdir(d) if f.startswith(f"bidi-walk-{e}-") and f.endswith(".png"))
    if not fs: continue
    ims = []
    for f in fs:
        im = Image.open(os.path.join(d, f)).convert("RGB")
        cr = crops.get(e, crop); c = (cr[0], cr[1], min(im.width, cr[0] + cr[2]), min(im.height, cr[1] + cr[3]))
        im = im.crop(c); im.thumbnail((320, 220)); ims.append(im)
    rows.append((e, ims))
cw = max(i.width for _, ims in rows for i in ims); ch = max(i.height for _, ims in rows for i in ims)
W = 90 + cw * max(len(ims) for _, ims in rows); H = 20 + ch * len(rows)
S = Image.new("RGB", (W, H), "white"); g = ImageDraw.Draw(S)
for c in range(max(len(ims) for _, ims in rows)): g.text((90 + c * cw + 4, 4), f"→ x{c}", fill="black")
for r, (e, ims) in enumerate(rows):
    g.text((4, 20 + r * ch + ch // 2), e, fill="black")
    for c, im in enumerate(ims): S.paste(im, (90 + c * cw, 20 + r * ch)); g.rectangle([90 + c * cw, 20 + r * ch, 90 + (c + 1) * cw - 1, 20 + (r + 1) * ch - 1], outline="gray")
S.save(out); print(out, S.size)
