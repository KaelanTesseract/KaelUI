# The arrow in all its looks and the way on both maps, as the addon's own code draws them: python tools/way/show.py <out.png> [background.png]
import sys, subprocess, functools, numpy as np
from PIL import Image, ImageDraw, ImageFont
Z = 1.5
FONT = "media/fonts/BarlowCondensed-Regular.ttf"
@functools.lru_cache(None)
def pic(n):
    try: return Image.open("media/ui/%s.blp" % n).convert("RGBA")
    except FileNotFoundError: return Image.open("media/ui/%s.tga" % n).convert("RGBA")
def put(im, q, x, y, c, a, add):  # x, y: its middle, in pixels
    H, W = im.shape[:2]; L = Image.new("RGBA", (W, H)); L.paste(q, (round(x - q.width / 2), round(y - q.height / 2))); p = np.asarray(L).astype(np.float32) / 255
    k = p[..., 3:] * a; im[:] = np.minimum(1, im + p[..., :3] * c * k) if add else im * (1 - k) + p[..., :3] * c * k
def parts(*args):
    r = subprocess.run(["luajit", "tools/way/parts.lua", *map(str, args)], capture_output=True, text=True); assert r.returncode == 0, r.stderr
    return [l.split("\t") for l in r.stdout.splitlines()]
def draw(im, list_, place, ox, oy):  # ox, oy: where the frame's middle (or the map's upper left corner) lies
    for own, name, *v in list_:
        if own != place: continue
        last = v[-1]
        if name == "text":
            p, x, y, size, _ = v[0], *map(float, v[1:5]); c = np.array([float(q) for q in v[9:12]]); a = float(v[12])
            font = ImageFont.truetype(FONT, round(size * Z)); w = font.getlength(last); q = Image.new("RGBA", (int(w) + 8, round(size * Z * 1.6)))
            for off, col in ((1.5, (0, 0, 0, 255)), (0, (255, 255, 255, 255))): ImageDraw.Draw(q).text((4 + off, off), last, font=font, fill=col)
            Y = dict(CENTER=0).get(p, None)
            yield_y = oy - y * Z if Y == 0 else TEXT.setdefault("y", oy + 46 * Z)
            if p == "TOP": yield_y = TEXT["at"]; TEXT["at"] += size * Z * 1.25; yield_y += q.height / 2
            put(im, q, ox + (x if p == "CENTER" else 0) * Z, yield_y, c, a, False); continue
        n = [float(q) for q in v[:-1]]; c, a = np.array(n[-4:-1]), n[-1]
        if name == "line":
            x1, y1, x2, y2, t = n[:5]; long = np.hypot(x2 - x1, y2 - y1); turn = np.degrees(np.arctan2(y2 - y1, x2 - x1)); f, x, y, w, h = "way_line", (x1 + x2) / 2, (y1 + y2) / 2, long, t; tex = [0, 1, 0, 1]; add = False
        else: f, (x, y, w, h, turn), tex, add = name, n[:5], n[5:9], last == "ADD"; turn = np.degrees(turn)
        q = Image.new("RGBA", (4, 4), (255,) * 4) if f in ("white", "nil") else pic(f); W, H = q.size; q = q.crop([round(tex[0] * W), round(tex[2] * H), round(tex[1] * W), round(tex[3] * H)])
        q = q.resize((max(round(w * Z), 1), max(round(h * Z), 1)), Image.LANCZOS)
        if turn: q = q.rotate(turn, Image.BICUBIC, expand=True)
        put(im, q, ox + x * Z, oy - y * Z, c, a, add)
TEXT = {}
def ground(w, h, crop):
    if len(sys.argv) > 2: g = Image.open(sys.argv[2]).convert("RGB"); return np.asarray(g.crop((crop[0], crop[1], crop[0] + w, crop[1] + h))).astype(np.float32) / 255
    return np.zeros((h, w, 3), np.float32) + np.array([.15, .19, .15])
def land(w, h, seed):  # something like a map
    r = np.random.default_rng(seed); a = sum(np.asarray(Image.fromarray(r.random((3 * 2 ** k, 4 * 2 ** k)).astype(np.float32)).resize((w, h), Image.BICUBIC)) / 2 ** k for k in range(5)); a = (a - a.min()) / np.ptp(a)
    return np.stack([.20 + .22 * a, .25 + .22 * a, .15 + .13 * a], -1).astype(np.float32)
W, H = 460, 330; top = []
for i, (look, color, turn) in enumerate([("solid", "gold", .55), ("solid", "way", -2.2), ("chevrons", "gold", .55), ("ring", "gold", .55), ("light", "blue", .55), ("band", "gold", .55)]):
    im = ground(W, H, (300 + 200 * (i % 3), 200 + 150 * (i // 3))); L = parts(look, color, "beads", turn - .45, 3); oy = 130; TEXT["at"] = oy + (56 if look == "ring" else 28 if look == "band" else 46) * Z; draw(im, L, "arrow", W / 2, oy); top.append(im)
rows = [np.concatenate(top[:3], 1), np.concatenate(top[3:], 1)]; low = []
for trail in ("beads", "arrows", "line"):
    L = parts("solid", "gold", trail, 0, 3); im = np.zeros((450, 460, 3), np.float32) + .06; s = land(300, 300, 3); im[60:360, 80:380] = s; draw(im, L, "mini", 230, 210); low.append(im)
rows.append(np.concatenate(low, 1)); L = parts("solid", "gold", "beads", 0, 3); low = []
for trail in ("beads", "line"):
    L = parts("solid", "gold", trail, 0, 3); im = np.zeros((450, 690, 3), np.float32) + .06; im[15:435, 30:660] = land(630, 420, 8); draw(im, L, "world", 30, 15); low.append(im)
rows.append(np.concatenate(low, 1))
Image.fromarray((np.concatenate(rows).clip(0, 1) * 255).astype(np.uint8)).save(sys.argv[1])
