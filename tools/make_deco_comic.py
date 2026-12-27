"""Draws the pictures of the designs "Golden Twenties" and "Comic": media/ui/deco_*.tga, comic_*.tga and their grounds. Needs Pillow and numpy."""
import math
import numpy as np
from PIL import Image, ImageDraw
from make_ink_glass import grid, save, smaller, smooth

Z = 8


def mask(w, h, draw_it, z=Z):
    m = Image.new("L", (w * z, h * z), 0)
    draw_it(ImageDraw.Draw(m), z)
    return np.asarray(m, float) / 255


def scaled(points, z):
    return [(x * z, y * z) for x, y in points]


# ==== golden twenties =================================================================================================================
def gold(w, h, z=Z):  # (light runs over it slantwise)
    x, y = grid(w * z, h * z, z)
    t = (x / w + y / h) / 2
    stops, tones = [0, 0.22, 0.45, 0.7, 1], np.array([(251, 233, 180), (201, 152, 63), (243, 214, 140), (168, 122, 44), (236, 203, 124)], float)
    return np.dstack([np.interp(t, stops, tones[:, i]) for i in range(3)])


def inside(x, y, w, h, s, inset=0):  # within a rectangle whose corners are two steps; how far, at least roughly
    dx, dy = np.minimum(x, w - x) - inset, np.minimum(y, h - y) - inset
    corner = np.maximum(np.maximum(np.minimum(dx, dy - 2 * s), np.minimum(dx - s, dy - s)), np.minimum(dx - 2 * s, dy))
    return np.minimum(np.minimum(dx, dy), corner)


def stepped(name, size, s, lines, z=4):
    x, y = grid(size * z, size * z, z)
    a = np.zeros(x.shape)
    for inset, wide, strong in lines:
        d = inside(x, y, size, size, s, inset)
        a = np.maximum(a, smooth(d, 0, 0.3) * (1 - smooth(d, wide, wide + 0.3)) * strong)
    dark = smooth(inside(x, y, size, size, s, 0), -0.1, 0.1) * (1 - smooth(inside(x, y, size, size, s, 0), 3, 3.3)) * 0.8
    whole = np.maximum(a, dark)
    smaller(name, gold(size, size, z) * (a / np.maximum(whole, 1e-4))[..., None], whole, size, size)


for name, s in (("card_deco", 6), ("card_decos", 4)):
    x, y = grid(64 * 4, 64 * 4, 4)
    smaller(name, (255, 255, 255), smooth(inside(x, y, 64, 64, s, 1), 0, 0.3), 64, 64)
stepped("deco_rim", 128, 6, ((0.6, 1.8, 1), (6, 0.8, 0.75)))
stepped("deco_edge", 64, 4, ((0.5, 1.2, 1), (4, 0.6, 0.7)))

x, y = grid(32 * 8, 32 * 8, 8)
d = np.minimum(np.minimum(x, 32 - x), np.minimum(y, 32 - y))
line = np.maximum(smooth(d, 0, 0.1) * (1 - smooth(d, 0.9, 1)) * 0.45, smooth(d, 2.4, 2.5) * (1 - smooth(d, 3.5, 3.6)))
smaller("deco_button", np.array([13, 13, 16]) * (1 - line[..., None]) + np.array([217, 178, 95]) * line[..., None], np.maximum(line, smooth(d, 2.4, 2.5)), 32, 32)
metal = np.dstack([np.interp(y + x * 0.12, [3, 16, 32], v) for v in ((251, 208, 168), (233, 160, 122), (180, 74, 44))])
metal = metal * (1 - 0.3 * ((d > 3.6) & (d < 4.4)))[..., None]
smaller("deco_lit", metal, np.maximum(smooth(d, 0, 0.1) * (1 - smooth(d, 0.9, 1)) * 0.6, smooth(d, 2.4, 2.5)), 32, 32)
line = 1 - smooth(d, 1, 1.1)
smaller("deco_well", np.array([217, 178, 95.0]) * line[..., None], np.maximum(line * 0.55, 0.45), 32, 32)
smaller("button_deco", (255, 255, 255), np.ones(x.shape), 32, 32)

x, y = grid(64 * 4, 64 * 4, 4)  # things: gold outside, the colour of the quality inside
d = np.minimum(np.minimum(x, 64 - x), np.minimum(y, 64 - y))
outer, inner = 1 - smooth(d, 1.7, 1.9), smooth(d, 2.7, 2.9) * (1 - smooth(d, 5.3, 5.5))
smaller("deco_slot", gold(64, 64, 4) * outer[..., None], 1 - smooth(d, 6.3, 6.5), 64, 64)
smaller("deco_line", (255, 255, 255), inner, 64, 64)

fans = lambda q, z: [q.line(scaled([(62 + 62 * r0 * math.cos(a), 62 + 62 * r0 * math.sin(a)), (62 + 62 * r1 * math.cos(a), 62 + 62 * r1 * math.sin(a))], z), fill=255, width=z)
    for i in range(9) for a in [math.pi + i * math.pi / 16] for r0, r1 in [(0.30, 1 if i % 2 == 0 else 0.82)]] + [
    q.arc(scaled([(62 - 62 * f, 62 - 62 * f), (62 + 62 * f, 62 + 62 * f)], z)[0] + scaled([(62 - 62 * f, 62 - 62 * f), (62 + 62 * f, 62 + 62 * f)], z)[1], 180, 270, fill=255, width=z) for f in (0.30, 0.62)]
smaller("deco_fan", gold(64, 64), mask(64, 64, fans), 64, 64)
save("deco_rule", gold(256, 8, 1), np.repeat(np.array([0, 1, 0.9, 0, 0, 0.55, 0, 0])[:, None], 256, 1) * np.linspace(1, 0.35, 256)[None, :])
save("deco_tab", gold(64, 8, 1), np.repeat(np.array([0, 0.5, 1, 0.3, 0, 0.8, 0.2, 0])[:, None], 64, 1))
x, y = grid(2048, 2048, 2)  # rays from the seal, one unit of the picture is two on the screen
turn = np.degrees(np.arctan2(y - 18, x - 22)) / 3.1
smaller("deco_rays", (230, 194, 122), np.where(np.floor(turn) % 2 == 0, 1.0, 0.0) * smooth(np.hypot(x - 22, y - 18), 20, 60), 512, 512)

W = 128
eight = lambda r: [(64 + r * math.cos(math.radians(22.5 + 45 * i)), 64 + r * math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]
body = mask(W, W, lambda q, z: q.polygon(scaled(eight(63), z), fill=255))
line = mask(W, W, lambda q, z: (q.polygon(scaled(eight(63), z), fill=255), q.polygon(scaled(eight(59), z), fill=0),
    [q.line(scaled([(64 + 45 * math.cos(a), 64 + 45 * math.sin(a)), (64 + 54 * math.cos(a), 64 + 54 * math.sin(a))], z), fill=255, width=2 * z) for a in (i * math.pi / 16 for i in range(32))],
    q.ellipse((22 * z, 22 * z, 106 * z, 106 * z), fill=255), q.ellipse((25 * z, 25 * z, 103 * z, 103 * z), fill=0)))
smaller("deco_seal", gold(W, W) * line[..., None] + np.array([14, 14, 18]) * (1 - line[..., None]), body, W, W)
x, y = grid(W * 4, W * 4, 4)
r = np.hypot(x - 64, y - 64)
smaller("deco_enamel", (255, 255, 255), smooth(38.5 - r, 0, 0.8) * (0.22 + 0.18 * (r / 38) ** 2), W, W)


def spark(name, colour, z=4):
    x, y = grid(64 * z, 64 * z, z)
    u, v = abs(x - 53), abs(y - 11)
    smaller(name, colour, smooth(9.5 - (np.sqrt(u) + np.sqrt(v)) ** 2, 0, 0.8), 64, 64)


spark("deco_new", (251, 233, 180))

# ==== comic ===========================================================================================================================
INK, YELLOW, PAPER = np.array([8, 9, 11.0]), np.array([255, 210, 58.0]), np.array([240, 242, 246.0])
x, y = grid(64, 64)
save("card_comic", (255, 255, 255), smooth(np.minimum(np.minimum(x, 64 - x), np.minimum(y, 64 - y)), 0.5, 1.5))


def comic_rim(name, size, out, black, white, shift, z=4):
    x, y = grid(size * z, size * z, z)
    e = size - out
    deep = lambda a, b, c, d: np.minimum(np.minimum(x - a, c - x), np.minimum(y - b, d - y))
    card, all_ = deep(out, out, e, e), deep(out - black, out - black, e + black, e + black)
    frame = smooth(all_, 0, 0.2) * (1 - smooth(card, white + 0.8, white + 1))
    light = smooth(card, 0, 0.2) * (1 - smooth(card, white, white + 0.2))
    under = deep(out + shift - 1, out + shift - 1, e + shift, e + shift)
    border = deep(out + shift - 1 - 2, out + shift - 1 - 2, e + shift + 2, e + shift + 2)
    around = smooth(border, 0, 0.2) * (1 - smooth(all_, -0.2, 0))
    shade = around * smooth(under, 0, 0.2)
    colour = INK * (1 - light[..., None]) + PAPER * light[..., None]
    smaller(name, colour, np.maximum(frame, around * (1 - shade)), size, size)
    smaller(name + "_tint", (255, 255, 255), shade, size, size)


comic_rim("comic_rim", 128, 14, 4, 2.4, 9)
comic_rim("comic_edge", 64, 9, 2.6, 1.6, 5)


def halftone(w, h, z, cell, amount):  # printed dots, bigger where there is more
    x, y = grid(w * z, h * z, z)
    u, v = (x + y) / math.sqrt(2), (x - y) / math.sqrt(2)
    cx, cy = (np.floor(u / cell) + 0.5) * cell, (np.floor(v / cell) + 0.5) * cell
    a, b = (cx + cy) / math.sqrt(2), (cx - cy) / math.sqrt(2)
    return smooth(np.clip(amount(a / w, b / h), 0, 1.1) * cell * 0.62 - np.hypot(u - cx, v - cy), 0, 0.4)


smaller("comic_dots", (255, 255, 255), halftone(256, 256, 4, 9, lambda x, y: (x + y - 1.05) * 0.8), 256, 256)
z = 4
shape = mask(512, 64, lambda q, z: q.polygon(scaled([(0, 7), (511, 0), (484, 63), (0, 60)], z), fill=255), z)
fill = mask(512, 64, lambda q, z: q.polygon(scaled([(3, 11), (505, 4.5), (481, 58.5), (3, 55.5)], z), fill=255), z)
dots = halftone(512, 64, z, 9, lambda x, y: 0.1 + 0.75 * x ** 1.3)
smaller("comic_banner", INK, shape, 512, 64)
smaller("comic_banner_tint", (255 * (1 - 0.42 * dots))[..., None], fill, 512, 64)


def burst(r, inner, n, seed, cx, cy):
    g = np.random.default_rng(seed)
    return [(cx + q * math.sin(i * math.pi / n), cy - q * math.cos(i * math.pi / n)) for i in range(2 * n) for q in [r * g.uniform(0.9, 1) if i % 2 == 0 else inner]]


big, small = burst(63, 47, 13, 3, 64, 64), burst(56.5, 43.5, 13, 3, 64, 64)
a = mask(128, 128, lambda q, z: q.polygon(scaled(big, z), fill=255))
b = mask(128, 128, lambda q, z: (q.polygon(scaled(small, z), fill=255), q.ellipse((23 * z, 23 * z, 105 * z, 105 * z), fill=0)))
c = mask(128, 128, lambda q, z: q.ellipse((27 * z, 27 * z, 101 * z, 101 * z), fill=255))
smaller("comic_seal", INK + b[..., None] * (YELLOW - INK) + c[..., None] * (np.array([20, 22, 28]) - INK), a, 128, 128)
star = lambda r, i: burst(r, i, 8, 6, 52, 12)
a = mask(64, 64, lambda q, z: q.polygon(scaled(star(12, 7), z), fill=255))
b = mask(64, 64, lambda q, z: q.polygon(scaled(star(9.3, 5), z), fill=255))
smaller("comic_new", INK + b[..., None] * (YELLOW - INK), a, 64, 64)

x, y = grid(64 * 4, 64 * 4, 4)
d = np.minimum(np.minimum(x, 64 - x), np.minimum(y, 64 - y))
ring = smooth(d, 2.6, 2.9) * (1 - smooth(d, 7, 7.3))
smaller("comic_slot", INK + ring[..., None] * (np.array([112, 121, 135]) - INK), 1 - smooth(d, 9, 9.3), 64, 64)
smaller("comic_line", (255, 255, 255), ring, 64, 64)


def button(name, colour, dots=None):
    m = lambda x0, y0, x1, y1, r: mask(32, 32, lambda q, z: q.rounded_rectangle((x0 * z, y0 * z, x1 * z - 1, y1 * z - 1), r * z, fill=255))
    a, b = np.maximum(m(0, 0, 29.5, 29.5, 4), m(2.5, 2.5, 32, 32, 4)), m(2, 2, 27.5, 27.5, 2.5)
    fill = np.broadcast_to(colour, b.shape + (3,))
    if dots is not None:
        fill = fill * (1 - 0.22 * dots[..., None])
    smaller(name, INK + b[..., None] * (fill - INK), a, 32, 32)


button("comic_button", np.array([226, 230, 237.0]))
button("comic_lit", YELLOW)
b = mask(32, 32, lambda q, z: q.rounded_rectangle((2 * z, 2 * z, 30 * z - 1, 30 * z - 1), 3 * z, fill=255))
c = mask(32, 32, lambda q, z: q.rounded_rectangle((3.2 * z, 3.2 * z, 28.8 * z - 1, 28.8 * z - 1), 2 * z, fill=255))
a = mask(32, 32, lambda q, z: q.rounded_rectangle((0, 0, 32 * z - 1, 32 * z - 1), 4 * z, fill=255))
smaller("comic_well", INK + (b - c)[..., None] * (np.array([150, 158, 171]) - INK), a * (1 - 0.35 * c), 32, 32)
smaller("comic_tab", YELLOW, mask(64, 8, lambda q, z: q.polygon(scaled([(0, 3.5), (64, 1), (63, 5), (1, 7.5)], z), fill=255)), 64, 8)
