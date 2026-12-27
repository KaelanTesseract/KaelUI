# The quest arrow as a solid body, seen from behind and above, in 128 turns: way_arrow.blp (greys, tinted in the game) and
# way_shine.blp (its light edges and gleam, white). And the flat shapes of the other looks and of the way itself.
# python tools/way/arrow.py [check.png]
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "auras"))
from auras import dxt5
MEDIA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "media", "ui", "")
TURNS, CELL, FINE = 128, 128, 4

P = dict(T=(0, 1.02, .02), L=(-.70, -.80, .02), R=(.70, -.80, .02), N=(0, -.44, .02), H=(0, -.10, .36))
low = {k: (v[0] * .93, v[1] * .93 - .01, -.13) for k, v in P.items() if k != "H"}
FACES = [("T", "L", "H"), ("L", "N", "H"), ("N", "R", "H"), ("R", "T", "H")]  # (their first two corners are the outer edge)
SIDES = [("L", "T"), ("N", "L"), ("R", "N"), ("T", "R")]
norm = lambda v: v / np.linalg.norm(v)
PITCH = np.radians(47)
LIGHT, LIGHT2 = norm(np.array([-.55, .35, .95])), norm(np.array([.8, -.5, .35]))
EYE = np.array([0, -np.cos(PITCH), np.sin(PITCH)])

def view(p):  # to the picture: right, up, near
    up = np.array([0, np.sin(PITCH), np.cos(PITCH)])
    x, y, z = p[0], p @ up, p @ EYE
    k = 5.2 / (5.2 - z)
    return np.array([x * k, y * k, z])

def turn(i):
    n = CELL * FINE; a = 2 * np.pi * i / TURNS; c, s = np.cos(a), np.sin(a)
    rot = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    depth = np.full((n, n), -9.); body = np.zeros((n, n)); cover = np.zeros((n, n)); shine = np.zeros((n, n))
    def tri(world, value):
        q = [view(p) for p in world]; q = [np.array([n / 2 + v[0] * n * .44, n * .485 - v[1] * n * .44, v[2]]) for v in q]
        x0, x1 = int(max(0, min(v[0] for v in q))), int(min(n, max(v[0] for v in q) + 2)); y0, y1 = int(max(0, min(v[1] for v in q))), int(min(n, max(v[1] for v in q) + 2))
        yy, xx = np.mgrid[y0:y1, x0:x1] + .5; A, B, C = q
        det = (B[1] - C[1]) * (A[0] - C[0]) + (C[0] - B[0]) * (A[1] - C[1])
        if abs(det) < 1e-6: return
        u = ((B[1] - C[1]) * (xx - C[0]) + (C[0] - B[0]) * (yy - C[1])) / det; v = ((C[1] - A[1]) * (xx - C[0]) + (A[0] - C[0]) * (yy - C[1])) / det; w = 1 - u - v
        z = u * A[2] + v * B[2] + w * C[2]; part = (slice(y0, y1), slice(x0, x1)); hit = (u >= 0) & (v >= 0) & (w >= 0) & (z > depth[part])
        g, h = value(u, v, w)
        depth[part][hit] = z[hit]; cover[part][hit] = 1; body[part][hit] = np.broadcast_to(g, hit.shape)[hit]; shine[part][hit] = np.broadcast_to(h, hit.shape)[hit]
    for f in FACES:
        w3 = [rot @ np.array(P[k]) for k in f]; m = norm(np.cross(w3[1] - w3[0], w3[2] - w3[0])); m = m if m[2] > 0 else -m
        d, d2 = max(m @ LIGHT, 0), max(m @ LIGHT2, 0); half = norm(LIGHT + EYE); gleam = max(m @ half, 0) ** 14
        def value(u, v, w, d=d, d2=d2, gleam=gleam):
            grey = .20 + .62 * d ** 1.4 + .16 * d2 + .10 * w  # (lighter towards the ridge)
            line = np.exp(-(w / .035) ** 2) * .85 + np.exp(-(np.minimum(u, v) / .022) ** 2) * .42 * (.35 + .65 * d)
            return grey, line + gleam * .38 * (.3 + .7 * w)
        tri(w3, value)
    for a1, b1 in SIDES:
        top = [rot @ np.array(P[a1]), rot @ np.array(P[b1])]; bot = [rot @ np.array(low[a1]), rot @ np.array(low[b1])]
        m = norm(np.cross(top[1] - top[0], bot[0] - top[0])); mid = (top[0] + top[1]) / 2; m = m if m @ (mid - rot @ np.array([0, -.1, 0])) > 0 else -m
        g = .10 + .26 * max(m @ LIGHT, 0) + .12 * max(m @ LIGHT2, 0)
        tri([top[0], top[1], bot[0]], lambda u, v, w: (g * (1 - .45 * w), 0)); tri([top[1], bot[1], bot[0]], lambda u, v, w: (g * (.55 + .45 * u), 0))
    small = lambda q: q.reshape(CELL, FINE, CELL, FINE).mean((1, 3))
    cov = small(cover); return np.where(cov > 0, small(body) / np.maximum(cov, 1e-6), 0), cov, small(shine)

def grey(g):  # the colour half of a DXT5 block, for greys
    h, w = g.shape; q = g.reshape(h // 4, 4, w // 4, 4).swapaxes(1, 2).reshape(-1, 16).astype(np.int32); hi, lo = q.max(1), q.min(1)
    def pack(v): return ((np.rint(v * 31 / 255).astype(np.int64) << 11) | (np.rint(v * 63 / 255).astype(np.int64) << 5) | np.rint(v * 31 / 255).astype(np.int64))
    a, b = pack(hi), pack(lo); same = a == b; d = np.maximum(hi - lo, 1)
    k = np.rint((q - lo[:, None]) * 3 / d[:, None]).astype(np.int64); code = np.array([1, 3, 2, 0])[k]; code[same] = 0
    bits = (code.astype(np.uint64) << (np.arange(16, dtype=np.uint64) * np.uint64(2))).sum(1, dtype=np.uint64); out = np.zeros((len(q), 8), np.uint8)
    out[:, 0], out[:, 1], out[:, 2], out[:, 3] = a & 255, a >> 8, b & 255, b >> 8
    for n in range(4): out[:, 4 + n] = (bits >> np.uint64(8 * n)) & np.uint64(255)
    return out

def save(name, alpha, g=None):  # a BLP as the game's own are: DXT5 with all smaller sizes
    import struct
    alpha = alpha.astype(np.float32); g = None if g is None else g.astype(np.float32); h, w = alpha.shape; parts = []; ww, hh = w, h
    pad = lambda a: np.pad(np.rint(a).astype(np.uint8), ((0, -a.shape[0] % 4), (0, -a.shape[1] % 4)), mode="edge")
    half = lambda a: ((a[0::2] + a[1::2]) / 2 if a.shape[0] > 1 else a)
    def smaller(a): a = half(a); return half(a.T).T
    while True:
        b = np.frombuffer(dxt5(pad(alpha)), np.uint8).reshape(-1, 16).copy()
        if g is not None: b[:, 8:16] = grey(pad(g))
        parts.append(b.tobytes())
        if ww == hh == 1: break
        alpha = smaller(alpha); g = None if g is None else smaller(g); ww, hh = max(ww // 2, 1), max(hh // 2, 1)
    pos, offs = 1172, []
    for p in parts: offs.append(pos); pos += len(p)
    n = 16 - len(parts); head = b"BLP2" + struct.pack("<I4B2I", 1, 2, 8, 7, 1, w, h) + struct.pack("<16I", *offs, *[0] * n) + struct.pack("<16I", *map(len, parts), *[0] * n)
    open(MEDIA + name + ".blp", "wb").write(head.ljust(1172, b"\0") + b"".join(parts))

def flat(name, size, value, tall=None, rim=0):  # x to the right, y up, both from -1 to 1; the light in the alpha
    f = 4; w, h = size * f, (tall or size) * f
    y, x = np.mgrid[0:h, 0:w]; x = (x + .5) / w * 2 - 1; y = 1 - (y + .5) / h * 2
    a = np.clip(value(x, y), 0, 1).reshape(h // f, f, w // f, f).mean((1, 3))
    if rim:  # a dark seam, to be seen on any map
        from scipy import ndimage as nd
        dark = np.clip(nd.gaussian_filter(a, (rim, 0 if name == "way_line" else rim), mode="nearest") * 1.7, 0, .72) * (1 - a); both = a + dark
        save(name, both * 255, np.where(both > 0, a / np.maximum(both, 1e-6), 0) * 255)
    else: save(name, a * 255)
    return a

ease = lambda v: np.clip(v, 0, 1) ** 2 * (3 - 2 * np.clip(v, 0, 1))
def chevron(x, y):  # one of three that run ahead
    d = np.abs(y - (.42 - np.abs(x) * .82)); band = ease((.17 - d) / .05) * ease((.88 - np.abs(x)) / .16)
    return band * (.62 + .38 * ease((y + .5) / 1)) + np.exp(-(d / .24) ** 2) * .20 * ease((.95 - np.abs(x)) / .3)
def comet(x, y):  # a drop of light, its tail behind it
    r = np.hypot(x, y - .55); t = np.clip((.55 - y) / 1.45, 0, 1); wide = .15 * (1 - t) ** .8 + .012
    front = np.exp(-(np.maximum(y - .55, 0) / .10) ** 2)
    tail = np.exp(-(x / wide) ** 2) * (1 - t) ** 1.7 * front * .85
    veil = np.exp(-(x / (wide * 2.6)) ** 2) * (1 - t) ** 1.2 * front * .22 * ease((1 - np.abs(x)) / .4)
    return np.maximum(np.exp(-(r / .085) ** 2) * 1.1, tail) + np.exp(-(r / .24) ** 2) * .42 + veil
def cone(x, y):  # the light from the ring's middle to where one should go
    r, a = np.hypot(x, y), np.abs(np.arctan2(x, y)); return np.exp(-(a / .30) ** 2) * ease(r / .95) * ease((.985 - r) / .02) * .75
def line(x, y): return ease((.36 - np.abs(y)) / .16)
def bead(x, y): r = np.hypot(x, y); return ease((.46 - r) / .12)

if __name__ == "__main__":
    got = [turn(i) for i in range(TURNS)]; sheet = lambda k: np.vstack([np.hstack([got[r * 16 + c][k] for c in range(16)]) for r in range(TURNS // 16)])
    g, a, s = (np.clip(sheet(k), 0, 1) * 255 for k in range(3)); save("way_arrow", a, g); save("way_shine", s)
    shapes = [flat("way_chevron", 128, chevron, rim=5), flat("way_comet", 256, comet), flat("way_ray", 256, cone), flat("way_line", 32, line, rim=2.5), flat("way_bead", 64, bead, rim=4)]
    if len(sys.argv) > 1:
        W = 5 * 260; pic = np.zeros((540, W, 3)) + np.array([.16, .19, .17]); tint = np.array([1., .80, .30])
        for k, i in enumerate((0, 9, 22, 40, 64)):
            G, A, S = (np.asarray(Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8)).resize((256, 256), 3)) / 255. for q in got[i])
            p = pic[4:260, k * 260:k * 260 + 256]; p[:] = p * (1 - A[..., None]) + (G[..., None] * tint * 1.15).clip(0, 1) * A[..., None] + S[..., None] * .8
        for k, q in enumerate(shapes):
            A = np.asarray(Image.fromarray((q * 255).astype(np.uint8)).resize((256, 256), 3)) / 255.; pic[272:528, k * 260:k * 260 + 256] += A[..., None] * tint
        Image.fromarray((pic.clip(0, 1) * 255).astype(np.uint8)).save(sys.argv[1])
