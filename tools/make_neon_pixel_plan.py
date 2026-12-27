"""Draws the pictures of the designs "Neon", "Pixel" and "Blueprint": media/ui/neon_*.tga, pixel_*.tga, plan_*.tga and their grounds. Needs Pillow and numpy."""
import math
import numpy as np
from PIL import Image
from make_ink_glass import grid, save, smaller, smooth

PINK, WHITE = np.array([255, 79, 163.0]), np.array([255, 255, 255.0])


def over(*layers):  # (colour, alpha) from below to above -> one picture
    a = np.zeros(layers[0][1].shape)
    c = np.zeros(a.shape + (3,))
    for colour, alpha in layers:
        c = colour * alpha[..., None] + c * (1 - alpha[..., None])
        a = alpha + a * (1 - alpha)
    return c / np.maximum(a, 1e-4)[..., None], a


def box(x, y, x0, y0, x1, y1, r):  # how far inside a rectangle with round corners (outside: negative)
    qx, qy = np.maximum(x0 + r - x, x - x1 + r), np.maximum(y0 + r - y, y - y1 + r)
    return r - np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - np.minimum(np.maximum(qx, qy), 0)


# ==== neon ============================================================================================================================
def tube(d, wide=1.0):  # d: from the middle of the tube. -> what shines in its colour, and its white core
    glow = 0.22 * np.exp(-(d / 7) ** 2) + 0.55 * np.exp(-(d / 2.7) ** 2)
    glass = 1 - smooth(d, wide, wide + 0.7)
    return np.clip(np.maximum(glow, glass * 0.55), 0, 1), (1 - smooth(d, wide * 0.45, wide + 0.5)) * 0.92


def neon_rim(name, size, out, r, arm, small, z=2):
    x, y = grid(size * z, size * z, z)
    e = size - out
    d = abs(box(x, y, out + 1.5, out + 1.5, e - 1.5, e - 1.5, r))
    corner = lambda cx, cy, far: np.maximum(abs(x - cx), abs(y - cy)) - far  # (< 0: within that far of a corner)
    parts = [(corner(e, e, arm), PINK)] + ([(corner(out, out, arm * 0.6), PINK)] if small else [])
    pink, gap = np.zeros(x.shape), np.ones(x.shape)
    for near, _ in parts:
        pink = np.maximum(pink, (near < -3) * 1.0)
        gap = np.minimum(gap, smooth(abs(near + 3), 2.6, 4.4))
    glow, core = tube(d)
    glow, core = glow * (0.25 + 0.75 * gap), core * gap
    dark = smooth(box(x, y, out, out, e, e, r), -0.3, 0.3) * (1 - smooth(box(x, y, out, out, e, e, r), 3, 4)) * 0.6
    smaller(name, *over((np.zeros(3), dark), (PINK, glow * pink), (WHITE, core)), size, size)
    smaller(name + "_tint", WHITE, np.maximum(glow - core * 0.35, 0) * (1 - pink), size, size)


neon_rim("neon_rim", 256, 14, 13, 58, False)
neon_rim("neon_edge", 128, 10, 9, 20, True)
for name, r in (("card_neon", 13), ("card_neons", 9)):
    x, y = grid(256, 256, 4)
    smaller(name, WHITE, smooth(box(x, y, 0.5, 0.5, 63.5, 63.5, r), 0, 0.6), 64, 64)
x, y = grid(256 * 2, 128 * 2, 2)  # a floor that runs into the depth
depth = (y / 128) ** 1.0
along = (x - 128) / (0.36 + 0.64 * depth) / 13.5
lines = 1 - smooth(abs(along - np.round(along)) * 13.5 * (0.36 + 0.64 * depth), 0.3, 0.9)
for i in range(1, 9):
    lines = np.maximum(lines, 1 - smooth(abs(y - 128 * (i / 8) ** 2), 0.3, 0.9))
smaller("neon_floor", PINK, lines * depth * 0.30, 256, 128)
x, y = grid(1024, 64, 4)
glow, core = tube(np.hypot(np.maximum(np.maximum(8 - x, x - 248), 0), y - 8), 0.7)
smaller("neon_rule", *over((PINK, glow * 0.8), (WHITE, core * 0.7)), 256, 16)
x, y = grid(256, 64, 4)
glow, core = tube(np.hypot(np.maximum(np.maximum(6 - x, x - 58), 0), y - 8), 0.9)
smaller("neon_tab", *over((PINK, glow), (WHITE, core)), 64, 16)
W = 128
x, y = grid(W * 4, W * 4, 4)
r, t = np.hypot(x - 64, y - 64) / 1.95, np.degrees(np.arctan2(y - 64, x - 64)) % 360
arc = lambda a, b: smooth(np.where((t >= a) & (t <= b), np.minimum(t - a, b - t), -1), 0, 5)
glow, core = tube(abs(r - 24))
near = smooth(r, 15, 21)  # (apart from the ring the pieces would show as wedges)
own = arc(56, 338)
pink = smooth(np.minimum((t + 20) % 360 - 6, 58 - (t + 20) % 360), 0, 5)
smaller("neon_seal", *over((np.array([11, 11, 17.0]), smooth(26 - r, 0, 0.6)), (PINK, glow * pink * near), (WHITE, core * np.maximum(own, pink))), W, W)
smaller("neon_ring", WHITE, np.maximum(glow - core * 0.35, 0) * own * near, W, W)
x, y = grid(256, 256, 8)
d = box(x, y, 1, 1, 31, 31, 7)
smaller("neon_button", *over((np.array([11, 11, 17.0]), smooth(d, 0, 0.5) * 0.75), (np.array([176, 200, 228.0]), (1 - smooth(abs(d - 0.7), 0.4, 0.9)) * 0.75)), 32, 32)
smaller("neon_well", *over((np.zeros(3), smooth(d, 0, 0.5) * 0.45), (np.array([150, 176, 206.0]), (1 - smooth(abs(d - 0.7), 0.4, 0.9)) * 0.5)), 32, 32)
x, y = grid(48 * 8, 48 * 8, 8)
d = box(x, y, 8, 8, 40, 40, 7)
glow, core = tube(abs(d - 1), 0.8)
smaller("neon_lit", *over((np.array([40, 12, 26.0]), smooth(d, 0, 0.5) * 0.85), (PINK, glow), (WHITE, core * 0.85)), 48, 48)
x, y = grid(256, 256, 256 / 56)  # things: 44 of the 56 are the thing itself
d = box(x, y, 6, 6, 50, 50, 7)
corner = (d < 0) & (np.minimum(np.minimum(x - 6, 50 - x), np.minimum(y - 6, 50 - y)) > -0.2)
smaller("neon_slot", *over((np.array([12, 12, 17.0]), corner * 1.0), (np.array([118, 128, 142.0]), (1 - smooth(abs(d - 0.7), 0.4, 1)) * 0.8)), 64, 64)
glow = 0.75 * np.exp(-((d - 0.8) / 2.6) ** 2)
smaller("neon_line", WHITE, np.maximum(glow, 1 - smooth(abs(d - 0.8), 0.7, 1.3)), 64, 64)
x, y = grid(256, 256, 4)
u, v = abs(x - 53), abs(y - 11)
far = (np.sqrt(u) + np.sqrt(v)) ** 2
smaller("neon_new", *over((PINK, 0.8 * np.exp(-(np.hypot(u, v) / 6) ** 2)), (np.array([255, 214, 233.0]), smooth(9.5 - far, 0, 0.8))), 64, 64)

# ==== pixel ===========================================================================================================================
BLACK = np.array([10, 11, 16.0])


def steps(x, y, w, h, n, inset=0):  # inside a box whose corners are n steps of one big pixel (all measured in those)
    dx, dy = np.minimum(x, w - 1 - x) - inset, np.minimum(y, h - 1 - y) - inset
    return (dx >= 0) & (dy >= 0) & (dx + dy >= n)


def big(name, cells, colours, alpha, u):
    c = np.repeat(np.repeat(colours, u, 0), u, 1)
    save(name, c, np.repeat(np.repeat(alpha.astype(float), u, 0), u, 1))


def pixel_rim(name, n, bands, u=3):
    y, x = np.mgrid[0:n, 0:n]
    c, a = np.zeros((n, n, 3)), np.zeros((n, n))
    left = len(bands)
    for i, (colour, seen) in enumerate(bands):
        m = steps(x, y, n, n, max(left - i - 1, 0) if left > 2 else 1 - min(i, 1), i)
        c[m], a[m] = colour, seen
    big(name, n, c, a, u)


LIGHT, MID = np.array([233, 237, 244.0]), np.array([131, 144, 168.0])
pixel_rim("pixel_rim", 32, [(BLACK, 1), (LIGHT, 1), (MID, 1), (BLACK, 1), (BLACK, 0)])
pixel_rim("pixel_edge", 24, [(BLACK, 1), (LIGHT, 1), (BLACK, 1), (BLACK, 0)])
y, x = np.mgrid[0:64, 0:64]
save("card_pixel", WHITE, ((np.minimum(x, 63 - x) >= 6) & (np.minimum(y, 63 - y) >= 6)).astype(float))
save("card_pixels", WHITE, ((np.minimum(x, 63 - x) >= 4) & (np.minimum(y, 63 - y) >= 4)).astype(float))
n = 16  # the bar behind a title, in big pixels: light above, darker below with a row that alternates
y, x = np.mgrid[0:n, 0:n]
value = np.where(y == 0, 255, np.where(y < n - 4, 178, np.where(y == n - 4, np.where(x % 2 == 0, 118, 178), 118)))
big("pixel_head_tint", n, np.repeat(value[..., None], 3, 2).astype(float), y < n - 1, 3)
big("pixel_head", n, np.broadcast_to(BLACK, (n, n, 3)), y == n - 1, 3)
y, x = np.mgrid[0:16, 0:16]
big("pixel_dither", 16, np.broadcast_to(np.array([120, 132, 158.0]), (16, 16, 3)), ((x % 4 == 0) & (y % 4 == 0) | (x % 4 == 2) & (y % 4 == 2)) * 0.13, 3)
n = 21
y, x = np.mgrid[0:n, 0:n]
r = np.hypot(x - 10, y - 10)
c = np.zeros((n, n, 3)) + np.array([20, 24, 38])
c[r > 7.3], c[(r > 8.2) & (x + y < 17)], c[(r > 8.2) & (x + y >= 17)], c[r > 9.4] = BLACK, (255, 224, 138), (201, 138, 42), BLACK
a = np.zeros((128, 128))
a[1:127, 1:127] = np.repeat(np.repeat((r < 10.6).astype(float), 6, 0), 6, 1)
full = np.zeros((128, 128, 3))
full[1:127, 1:127] = np.repeat(np.repeat(c, 6, 0), 6, 1)
save("pixel_seal", full, a)


def bevel(name, top, face, foot, edge=True):
    n = 16
    y, x = np.mgrid[0:n, 0:n]
    c = np.zeros((n, n, 3)) + face
    c[y == 1], c[y == n - 2] = top, foot
    c[(np.minimum(x, n - 1 - x) == 0) | (np.minimum(y, n - 1 - y) == 0)] = BLACK
    big(name, n, c, steps(x, y, n, n, 1), 3)


bevel("pixel_button", (109, 120, 146), (59, 67, 90), (35, 40, 56))
bevel("pixel_lit", (255, 224, 138), (232, 165, 48), (165, 101, 26))
bevel("pixel_well", (16, 18, 27), (13, 15, 22), (58, 66, 88))
y, x = np.mgrid[0:16, 0:16]
save("button_pixel", WHITE, np.repeat(np.repeat(steps(x, y, 16, 16, 1).astype(float), 3, 0), 3, 1))
x, y = grid(512, 512, 512 / 15)  # things: 15 big pixels across
x, y = np.floor(x), np.floor(y)
d = np.minimum(np.minimum(x, 14 - x), np.minimum(y, 14 - y))
ring = (d == 0) & steps(x, y, 15, 15, 1)
shade = np.where(y == 0, 255, np.where(x == 0, 222, np.where(y == 14, 130, 182)))
smaller("pixel_line", shade[..., None].astype(float), ring.astype(float), 64, 64)
smaller("pixel_slot", *over((BLACK, (d == 0) * 1.0), ((np.array([170, 180, 198]) / 255 * shade[..., None]), ring * 0.8)), 64, 64)
x, y = grid(256, 256, 4)
u, v = np.floor((x - 48.5) / 3), np.floor((y - 1.5) / 3)
mark = (u == 1) & (((v >= 1) & (v <= 3)) | (v == 5))
near = (u >= 0) & (u <= 2) & (v >= 0) & (v <= 6)
smaller("pixel_new", *over((BLACK, near * 1.0), (np.array([255, 224, 138.0]), mark * 1.0)), 64, 64)
save("pixel_tab", (255, 224, 138), np.ones((8, 8)))

# ==== blueprint =======================================================================================================================
LINE = np.array([220, 235, 255.0])


def plan_rim(name, size, out, inner, wide, z=4):
    x, y = grid(size * z, size * z, z)
    e = size - out
    near = lambda a: 1 - smooth(a, wide / 2, wide / 2 + 0.35)
    a = np.maximum(near(np.minimum(abs(x - out), abs(x - e))) * smooth(np.minimum(y, size - y), 0.5, 5), near(np.minimum(abs(y - out), abs(y - e))) * smooth(np.minimum(x, size - x), 0.5, 5))
    d = np.minimum(np.minimum(x - out, e - x), np.minimum(y - out, e - y))
    a = np.maximum(a, (1 - smooth(abs(d - inner), 0.35, 0.7)) * 0.42)
    smaller(name, LINE, a, size, size)


plan_rim("plan_rim", 128, 14, 5, 1.6)
plan_rim("plan_edge", 64, 9, 3.6, 1.3)
save("card_plan", WHITE, np.ones((64, 64)))
y, x = np.mgrid[0:128, 0:128]
save("plan_grid", (110, 168, 255), np.where((x % 64 == 0) | (y % 64 == 0), 0.17, np.where((x % 16 == 0) | (y % 16 == 0), 0.085, 0)))
x, y = grid(1024, 1024, 4)
r, t = np.hypot(x - 128, y - 128), np.degrees(np.arctan2(y - 128, x - 128)) % 360
thin = lambda a: 1 - smooth(abs(a), 0.35, 0.8)
dash = lambda s, on, off: (s % (on + off) < on) * 1.0
a = np.maximum.reduce([thin(r - 84), thin(r - 58) * dash(t, 7, 3), thin(r - 112) * dash(t, 3, 3), thin(x - 128) * dash(y, 16, 6), thin(y - 128) * dash(x, 16, 6)])
smaller("plan_circles", LINE, a, 256, 256)
x, y = grid(W * 4, W * 4, 4)
r, t = np.hypot(x - 64, y - 64), np.degrees(np.arctan2(y - 64, x - 64)) % 360
cross = np.maximum(thin(abs(x - 64) / 1.3) * (abs(y - 64) > 35), thin(abs(y - 64) / 1.3) * (abs(x - 64) > 35)) * smooth(63 - np.maximum(abs(x - 64), abs(y - 64)), 0, 6)
ticks = ((r > 36) & (r < 41)) * (1 - smooth(abs((t + 5) % 10 - 5) * math.pi / 180 * r, 0.5, 0.9))
a = np.maximum.reduce([1 - smooth(abs(r - 41), 0.9, 1.6), (1 - smooth(abs(r - 50), 0.6, 1.1)) * 0.65 * dash(t, 7, 5), cross * 0.9, ticks * 0.8])
smaller("plan_seal", *over((np.array([10, 28, 56.0]), smooth(41 - r, 0, 0.8)), (LINE, a)), W, W)
smaller("plan_disc", WHITE, smooth(35 - r, 0, 0.8) * 0.26, W, W)
x, y = grid(256, 256, 8)
d = np.minimum(np.minimum(x, 32 - x), np.minimum(y, 32 - y))
edge = 1 - smooth(d, 1, 1.15)
smaller("plan_button", *over((np.array([10, 28, 56.0]), np.ones(d.shape) * 0.9), (LINE, edge)), 32, 32)
smaller("plan_well", *over((np.array([8, 20, 41.0]), np.ones(d.shape) * 0.7), (LINE, edge * 0.6)), 32, 32)
smaller("plan_lit", LINE, np.ones(d.shape), 32, 32)
save("button_plan", WHITE, np.ones((32, 32)))
x, y = grid(256, 256, 256 / 52)  # things: 44 of the 52
line = lambda a: 1 - smooth(a, 0.5, 0.75)
a = np.maximum(line(np.minimum(abs(x - 4.5), abs(x - 47.5))), line(np.minimum(abs(y - 4.5), abs(y - 47.5))))
d = np.minimum(np.minimum(x - 5, 47 - x), np.minimum(y - 5, 47 - y))
smaller("plan_slot", LINE, a * 0.8, 64, 64)
smaller("plan_line", WHITE, smooth(d, 0, 0.2) * (1 - smooth(d, 1.8, 2)), 64, 64)
x, y = grid(256, 256, 4)
r = np.hypot(x - 52, y - 12)
smaller("plan_new", *over((np.array([10, 28, 56.0]), smooth(7 - r, 0, 0.5)), (np.array([255, 211, 106.0]), 1 - smooth(abs(r - 6), 0.8, 1.3))), 64, 64)
x, y = grid(128, 64, 8)
smaller("plan_arrow", LINE, smooth(x * 0.33 - abs(y - 4), 0, 0.2) * (x < 9), 16, 8)
save("plan_tab", LINE, np.ones((8, 8)))
