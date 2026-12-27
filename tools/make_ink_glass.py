"""Draws the pictures of the designs "Ink" and "Stained glass": media/ui/ink_*.tga, glass_*.tga and their grounds. Needs Pillow and numpy.
Frames repeat along their edges (UITextureSliceMode.Tiled), so whatever is random in them has the period of their middle."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from make_steel import OUT

RED, GOLD = (200, 55, 45), np.array([224, 166, 58.0])


def save(name, colour, alpha):
    h, w = alpha.shape
    colour = np.broadcast_to(np.asarray(colour, float), (h, w, 3))
    Image.fromarray(np.dstack([np.clip(colour, 0, 255), np.clip(alpha, 0, 1) * 255]).round().astype("uint8"), "RGBA").save(OUT / f"{name}.tga", compression=None)


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(w, h, cx, cy, seed):
    r = np.random.default_rng(seed)
    a = r.random((max(2, int(h / cy) + 2), max(2, int(w / cx) + 2))).astype("float32")
    return np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC), float)


def periodic(size, p, cx, cy, seed):  # (a square whose middle, of the length p, repeats)
    a = np.random.default_rng(seed).random((max(2, round(p / cy)), max(2, round(p / cx)))).astype("float32")
    big = np.asarray(Image.fromarray(np.tile(a, (3, 3))).resize((3 * p, 3 * p), Image.BICUBIC), float)
    start = p - (size - p) // 2
    return big[start:start + size, start:start + size]


def grid(w, h, z=1):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    return (x + 0.5) / z, (y + 0.5) / z


def smaller(name, colour, alpha, w, h):  # (drawn larger, shrunk with its colour weighted by what is seen)
    colour = np.broadcast_to(np.asarray(colour, float), alpha.shape + (3,))
    H, W = alpha.shape
    box = lambda a: a.reshape(h, H // h, w, W // w).mean((1, 3))
    a = box(alpha)
    save(name, np.dstack([box(colour[..., i] * alpha) / np.maximum(a, 1e-4) for i in range(3)]), a)


# ==== ink ===========================================================================================================================
def ground(name, inset, soft):
    x, y = grid(64, 64)
    d = np.minimum(np.minimum(x, 64 - x), np.minimum(y, 64 - y))
    save(name, (255, 255, 255), smooth(d, inset, inset + soft))


ground("card_ink", 9, 4)
ground("card_inked", 6, 3)


def ink_rim(name, size, m, out, side, wave, band, seed, drops):
    p = size - 2 * m
    x, y = grid(size, size)
    x, y, w = x - out, y - out, size - 2 * out
    dx, dy = np.minimum(x, w - x), np.minimum(y, w - y)
    n = lambda cx, cy, k: periodic(size, p, cx, cy, seed + k)
    teeth = (n(52, 3.2, 0) * 0.6 + n(104, 9, 1) * 0.4 - 0.5) * side
    waves = (n(104, 52, 2) - 0.5) * wave + (n(23, 17, 3) - 0.5) * wave * 0.45
    d = np.minimum(dx + teeth + 2, dy + waves + 2)
    d = d - np.clip(12 - dx, 0, None) * np.clip(12 - dy, 0, None) * 0.05
    solid = smooth(d, 0, 1.5)
    dry = np.where(dx < 14, smooth(n(104, 2.3, 6) - (0.66 - np.clip(dx, 0, None) * 0.045), 0, 0.12), 1)
    ink = solid * (0.5 + 0.5 * dry) * (1 - smooth(np.minimum(dx, dy), band * 0.5, band)) * 0.97
    bleed = smooth(d + (n(30, 30, 5) - 0.5) * 12, -out, 3) * 0.30 * (np.minimum(dx, dy) < band * 0.5)
    im = Image.new("L", (size * 3, size * 3), 0)
    draw, r = ImageDraw.Draw(im), np.random.default_rng(seed + 9)
    for i in range(drops):
        s, t, far = abs(r.normal(0, 0.8)) + 0.55, m + r.random() * p, r.uniform(1, out - 2)
        for px, py in [((t, out - far * 0.6), (size - out + far, t), (t, size - out + far), (out - far, t))[i % 4]]:
            draw.ellipse(((px - s) * 3, (py - s) * 3, (px + s) * 3, (py + s) * 3), fill=230)
    dots = np.asarray(im.resize((size, size), Image.BOX), float) / 255
    a = np.maximum(ink, bleed)
    mix = (ink / np.maximum(a, 1e-4))[..., None]
    save(name, np.array([11, 12, 14]) * mix + np.array([27, 28, 32]) * (1 - mix), np.maximum(a, dots * 0.9))


ink_rim("ink_rim", 512, 48, 14, 19, 9, 30, 100, 26)
ink_rim("ink_edge", 256, 32, 10, 12, 6, 20, 300, 10)


def stroke(name, w, h, colour, seed, dry=0.5, rough=0.13, alpha=1.0):  # one pull of a broad brush, dry at its end
    z = 2
    W, H = w * z, h * z
    x, y = grid(W, H)
    u, v = x / W, y / H
    wob = (noise(W, H, 90, H, seed) - 0.5) * 0.10
    edge = smooth(np.minimum(v - 0.10 - wob, 0.90 + wob - v) * H + (noise(W, H, 26, 5, seed + 3) - 0.5) * H * rough, 0, 2.5)
    left = smooth(x - (noise(W, H, W, 3.2, seed + 4) * W * 0.035 + 2), 0, 4)
    hair = noise(W, H, 170, 2.6, seed + 5) * 0.65 + noise(W, H, 60, 1.8, seed + 6) * 0.35
    end = smooth(hair - smooth(u, 1 - dry, 1) * 0.95, -0.02, 0.10)
    smaller(name, colour, edge * left * end * (0.8 + 0.2 * noise(W, H, 220, 4, seed + 8)) * alpha, w, h)


stroke("ink_head", 512, 64, (255, 255, 255), 21, 0.75)
stroke("ink_lit", 128, 32, RED, 33, 0.22, 0.2)
stroke("ink_button", 128, 32, (150, 156, 165), 41, 0.3, 0.2, 0.55)
stroke("ink_well", 256, 32, (154, 160, 168), 71, 0.25, 0.16, 0.2)
stroke("ink_tab", 64, 16, RED, 55, 0.5, 0.3)

x, y = grid(256, 256, 4)  # a patch behind rows and the like
d = np.minimum(np.minimum(x + (noise(256, 256, 60, 9, 4) - 0.5) * 7, 64 - x + (noise(256, 256, 60, 9, 5) - 0.5) * 7), np.minimum(y, 64 - y) + (noise(256, 256, 40, 12, 6) - 0.5) * 2)
smaller("button_ink", (255, 255, 255), smooth(d, 1, 2.2), 64, 64)

z = 4  # the seal: a circle drawn in one go, on a blot
W = 128 * z
x, y = grid(W, W)
x, y = (x - W / 2) / (W / 2), (y - W / 2) / (W / 2)
r, t = np.hypot(x, y), (np.arctan2(y, x) / (2 * math.pi) + 0.30) % 1
hair = noise(W * 3 + 1, W, 260, 5, 81)[np.clip((r * W / 2).astype(int), 0, W - 1), (t * W * 3).astype(int)]
e = (0.105 * (1 - 0.62 * t) * (1 + 0.25 * np.sin(t * 9)) - np.abs(r - 0.83 - 0.03 * np.sin(t * 5 + 1))) * W / 2
circle = smooth(e + (hair - 0.5) * 14, 0, 5) * smooth(hair - smooth(t, 0.45, 0.97) * 0.92, -0.03, 0.12) * smooth(t, 0, 0.012)
blot = smooth(-(r + (noise(W, W, W / 5, W / 5, 83) - 0.5) * 0.12), -0.93, -0.86)
smaller("ink_seal", np.array([233, 230, 223]) * circle[..., None] + np.array([11, 12, 14]) * (1 - circle[..., None]), np.maximum(circle, blot), 128, 128)

n = 64 * z  # edges of things, with a fine brush: 48 across, the thing itself 44 of them
x, y = grid(n, n, n / 48)
for name, colour, seed, alpha in (("ink_line", (255, 255, 255), 191, 1), ("ink_slot", (138, 143, 151), 207, 0.55)):
    d = np.minimum(np.minimum(x, 48 - x), np.minimum(y, 48 - y)) + (noise(n, n, 60, 60, seed) - 0.5) * 1.3
    dry = smooth(noise(n, n, 40, 40, seed + 2) * 0.6 + 0.45, 0.40, 0.52)
    thick = 1.7 + 1.5 * noise(n, n, 70, 70, seed + 1)
    smaller(name, colour, smooth(d, 0.3, 0.9) * (1 - smooth(d, 0.5 + thick, 1.1 + thick)) * (0.35 + 0.65 * dry) * alpha, 64, 64)

s = 32  # the stamp: a K cut out of red
n = s * 8
x, y = grid(n, n, 8)
k = Image.new("L", (n, n), 0)
draw = ImageDraw.Draw(k)
for line in ((85, 60, 85, 196), (179, 60, 90, 132), (111, 119, 183, 196)):
    draw.line(line, fill=255, width=23)
draw.rectangle((37, 37, n - 38, n - 38), outline=255, width=8)
k = np.asarray(k.filter(ImageFilter.GaussianBlur(2)).rotate(5, Image.BICUBIC), float) / 255
a = math.radians(5)
u, v = (x - s / 2) * math.cos(a) - (y - s / 2) * math.sin(a), (x - s / 2) * math.sin(a) + (y - s / 2) * math.cos(a)
d = s / 2 - np.maximum(abs(u), abs(v)) + (noise(n, n, 28, 28, 5) - 0.5) * 1.6
smaller("ink_stamp", RED, smooth(d, 2, 2.8) * (1 - k * 0.95) * smooth(noise(n, n, 18, 18, 8) + 0.55, 0.55, 0.8), s, s)
x, y = grid(256, 256, 4)  # a new thing: a red dab at the top right of a picture that reaches 6 beyond it
smaller("ink_new", RED, smooth(6.4 + (noise(256, 256, 20, 20, 3) - 0.5) * 2.4 - np.hypot(x - 53, y - 11), 0, 1), 64, 64)

# ==== glass =========================================================================================================================
LEAD = np.array([21, 22, 25.0])
for name in ("card_glass", "card_glassed"):
    x, y = grid(64, 64)
    inset = 2 if name == "card_glass" else 1
    save(name, (255, 255, 255), smooth(np.minimum(np.minimum(x, 64 - x), np.minimum(y, 64 - y)), inset - 0.5, inset + 0.5))


def two(name, value, gold, alpha=None, lead=None):
    """Two pictures: what keeps its colours (lead, golden pieces), and the pieces that take the class's colour."""
    lead = np.zeros(value.shape) if lead is None else lead
    alpha = np.ones(value.shape) if alpha is None else alpha
    g = gold[..., None]
    save(name, LEAD * (1 - g) * 1.0 + g * GOLD * value[..., None] * (1 - lead[..., None]) + g * LEAD * lead[..., None], alpha)
    save(name + "_tint", 225 * value[..., None], alpha * (1 - gold) * (1 - lead))


def glass_rim(name, size, m, frame, thick, pieces, seed):
    p, r = size - 2 * m, np.random.default_rng(seed)
    x, y = grid(size, size)
    dx, dy = np.minimum(x, size - x), np.minimum(y, size - y)
    d = np.minimum(dx, dy)
    along = np.where(dx < dy, y, x)
    q = d - frame - thick / 2
    cuts = m + (np.arange(pieces) + np.r_[0, r.uniform(-0.28, 0.28, pieces - 1)]) * p / pieces
    cuts = np.r_[frame + thick + 1, cuts, m + p, size - frame - thick - 1]
    slant = r.uniform(-0.5, 0.5, len(cuts))
    slant[[0, 1, -2, -1]] = 0
    index, line = np.zeros(d.shape, int), np.full(d.shape, 99.0)
    for c, s in zip(cuts, slant):
        far = along - c - s * q
        index += far > 0
        line = np.minimum(line, abs(far))
    line = np.minimum(line, np.minimum(d - frame, frame + thick - d))
    sides = np.where(dx < dy, np.where(x < size / 2, 0, 1), np.where(y < size / 2, 2, 3))
    value, golden = r.uniform(0.62, 1.12, (4, len(cuts) + 1)), r.random((4, len(cuts) + 1)) < 0.15
    golden[:, [0, -1]] = True  # (the corners)
    value[:, [0, -1]] = 0.95
    lit = value[sides, index] * (0.82 + 0.3 * periodic(size, p, 14, 14, seed + 1))
    gold = golden[sides, index].astype(float)
    strip = (d > frame) & (d < frame + thick)
    lead = np.where(strip, 1 - smooth(line, 0.45, 1.15), 1)
    two_alpha = 1 - smooth(d, frame + thick + 1.4, frame + thick + 2.2)
    colour = LEAD + (gold * (1 - lead))[..., None] * (GOLD * lit[..., None] - LEAD)
    colour = colour + (np.exp(-((d - 1.1) / 0.6) ** 2) * 44 + np.exp(-((d - frame - thick - 1.2) / 0.5) ** 2) * 62)[..., None]
    save(name, colour, two_alpha * smooth(d, 0, 0.6))
    save(name + "_tint", 225 * lit[..., None], (1 - gold) * (1 - lead))


glass_rim("glass_rim", 512, 40, 2.4, 6.4, 13, 5)
glass_rim("glass_edge", 256, 24, 1.8, 4.6, 7, 8)


def mosaic(w, h, count, seed, repeat):
    z, r = 2, np.random.default_rng(seed)
    x, y = grid(w * z, h * z, z)
    px, py = (np.arange(count) + r.uniform(0.1, 0.9, count)) * w / count, r.random(count) * h
    rows = np.arange(count) % 2
    py = (rows + r.uniform(0.15, 0.85, count)) * h / 2
    d1, d2, index = np.full(x.shape, 1e9), np.full(x.shape, 1e9), np.zeros(x.shape, int)
    for i in range(count):
        for shift in ((-w, 0, w) if repeat else (0,)):
            d = np.hypot(x - px[i] - shift, y - py[i])
            near = d < d1
            d2, index, d1 = np.where(near, d1, np.minimum(d2, d)), np.where(near, i, index), np.where(near, d, d1)
    gap = d2 - d1
    streaks = 0.80 + 0.2 * noise(w * z, h * z, 40, 24, seed + 3) + 0.10 * noise(w * z, h * z, 6, 40, seed + 5)
    value = r.uniform(0.58, 1.12, count)[index] * streaks * (0.72 + 0.28 * smooth(gap, 1.6, 7)) * (0.86 + 0.26 * np.exp(-((y / h - 0.35) / 0.5) ** 2))
    gold = (r.random(count) < 0.2)[index].astype(float)
    return value, gold, 1 - smooth(gap, 1.5, 2.8)


def shrunk(name, value, gold, lead, w, h, own=True):
    if own:
        smaller(name, LEAD + (gold * (1 - lead))[..., None] * (GOLD * value[..., None] - LEAD), np.ones(value.shape), w, h)
    smaller(name + "_tint", 225 * value[..., None], (1 - gold) * (1 - lead), w, h)


value, gold, lead = mosaic(512, 64, 38, 12, True)
shrunk("glass_head", value, gold, lead, 512, 64)
value, gold, lead = mosaic(128, 32, 7, 15, False)  # a strong button: only panes, the lead between them dark
x, y = grid(256, 64, 2)
edge = np.minimum(np.minimum(x, 128 - x), np.minimum(y, 32 - y))
frame = 1 - smooth(edge, 1, 1.8)
smaller("glass_lit", (value * 175)[..., None] * (1 - lead[..., None]) + 30 * lead[..., None] + (frame * 120)[..., None], np.ones(value.shape), 128, 32)
x, y = grid(32, 32)
d = np.minimum(np.minimum(x, 32 - x), np.minimum(y, 32 - y))
save("glass_button", (np.where(d < 1, 0, np.where(d < 2, 112, 42 - y * 0.6)))[..., None] * np.array([0.94, 0.97, 1.06]), np.ones(d.shape))
save("glass_well", (np.where(d < 1, 96, 0))[..., None] * np.array([0.94, 0.97, 1.06]), np.where(d < 1, 0.85, 0.72))
save("button_glass", (255, 255, 255), smooth(d, 0.4, 1.2))

dark = np.interp(np.arange(256) / 255, [0, 0.46, 0.66, 0.84, 0.91, 1], [0.76, 0.74, 0.10, 0.10, 0.74, 0.78])  # (behind the title and the cross)
save("glass_dim", (0, 0, 0), np.tile(dark, (8, 1)))

for name, seed, many in (("glass_cast", 31, 11), ("glass_cast_gold", 37, 7)):  # what the light throws into the room
    r = np.random.default_rng(seed)
    x, y = grid(256, 256)
    along, light = x - y * 0.38, np.zeros(x.shape)
    for c in r.uniform(-90, 256, many):
        wide = r.uniform(7, 17)
        light += np.exp(-((along - c) / wide) ** 2) * r.uniform(0.4, 1)
    save(name, (255, 255, 255), np.clip(light, 0, 1) * np.clip(1 - y / 240, 0, 1) ** 1.3 * smooth(x, 0, 14) * smooth(256 - x, 0, 14))

z = 4  # the rose window
W = 128 * z
x, y = grid(W, W)
x, y = (x - W / 2) / (W / 2), (y - W / 2) / (W / 2)
r, t = np.hypot(x, y), (np.arctan2(y, x) / (2 * math.pi) + 1 / 24) % 1
k, f = (t * 12).astype(int), (t * 12) % 1
arc = 0.80 + 0.085 * np.sin(f * math.pi)
value = np.random.default_rng(3).uniform(0.8, 1.1, 12)[k] * (0.72 + 0.4 * np.exp(-((r - 0.74) / 0.12) ** 2))
line = np.minimum(np.minimum(f, 1 - f) * math.pi / 6 * r, np.minimum(abs(r - 0.60), abs(r - arc)))
petal = ((r > 0.60) & (r < arc)) * smooth(line, 0.016, 0.034)
gold = (k % 3 == 1) * petal
colour = np.array([25, 27, 31]) + 20 * (1 - smooth(line, 0.01, 0.03))[..., None] * (r < 0.9)[..., None] + (np.exp(-((r - 0.955) / 0.022) ** 2) * 100)[..., None]
colour = np.where((r < 0.585)[..., None], np.array([12, 13, 17.0]), colour) * (1 - gold[..., None]) + GOLD * (value * gold)[..., None]
smaller("glass_rose", colour, smooth(-r, -0.99, -0.965), 128, 128)
smaller("glass_petals", 235 * value[..., None], (k % 3 != 1) * petal, 128, 128)

n = 256  # a thing in its little frame of glass
x, y = grid(n, n, 4)
dx, dy = np.minimum(x, 64 - x), np.minimum(y, 64 - y)
d = np.minimum(dx, dy)
top, left = (dy <= dx) & (y < 32), (dx < dy) & (x < 32)
shade = np.where(top, 1.0, np.where(left, 0.84, np.where(dx < dy, 0.76, 0.6))) * (0.9 + 0.2 * noise(n, n, 40, 40, 2))
cut = np.minimum(np.where(dy <= dx, abs(x - 32), abs(y - 32)), abs(dx - dy) * 0.7)
pane = smooth(d, 1, 1.6) * (1 - smooth(d, 5.4, 6)) * smooth(cut, 0.7, 1.3)
smaller("glass_line", 255 * shade[..., None], pane, 64, 64)
whole = 1 - smooth(d, 6.8, 7.4)
smaller("glass_slot", np.array([12, 13, 16]) * (1 - pane[..., None]) + np.array([92, 99, 110]) * (shade * pane)[..., None], whole, 64, 64)


def gem(name, size, cx, cy, half):
    x, y = grid(size * 4, size * 4, 4)
    far = abs(x - cx) + abs(y - cy)
    halo = np.exp(-(far / (half * 1.25)) ** 2) * 0.5
    body = smooth(half - far, 0, 0.8)
    smaller(name, np.array([255, 210, 119]) * (0.86 + 0.2 * (y < cy))[..., None], np.maximum(body, halo * (far < half * 2.5)), size, size)


gem("glass_gem", 32, 16, 16, 8.5)
gem("glass_new", 64, 53, 11, 8.5)
