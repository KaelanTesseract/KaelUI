# Computes the light around the character (media/ui/fx_*.blp), picture by picture. python auras.py <look> ... ; frames also go to OUT for a look.
# Half looks: 32 cells of 256x512, the right half of the light (the left is the same, mirrored, at another time). All grey: the game tints them.
import sys, os, numpy as np
from scipy import ndimage as nd, fft
from PIL import Image
OUT = os.environ.get("FX_OUT", "."); N = 32; W, H = 256, 512
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def tile(seed, size, beta, low=1):  # noise that repeats, 0..1
    r = np.random.default_rng(seed); f = np.hypot(np.fft.fftfreq(size)[:, None], np.fft.rfftfreq(size)[None]) * size
    a = np.fft.irfft2(np.fft.rfft2(r.standard_normal((size, size))) * np.where(f < low, 0, 1 / np.maximum(f, 1) ** beta), s=(size, size))
    return np.clip(a / a.std() / 5 + .5, 0, 1).astype(np.float32)
def at(t, u, v):  # sampled at u, v in turns
    n = t.shape[0]; return nd.map_coordinates(t, [np.mod(v, 1) * n, np.mod(u, 1) * n], order=1, mode="grid-wrap")
def ridge(a, sharp): return np.clip(1 - np.abs(a * 2 - 1) * 1.6, 0, 1) ** sharp
def tone(a): return 1 - np.exp(-np.maximum(a, 0))
def bloom(a, *s): return a + sum(nd.gaussian_filter(a, k) * w for k, w in s)
def loop(frames, m):  # the end runs into the start
    out = [f.copy() for f in frames[:len(frames) - m]]
    for i in range(m): w = (i + .5) / m; out[i] = frames[i] * w + frames[len(out) + i] * (1 - w)
    return out
def edges(a, l=10, r=26, t=30, b=8):
    h, w = a.shape; y, x = np.mgrid[0:h, 0:w]; return a * smooth(0, l, x) * smooth(0, r, w - 1 - x) * smooth(0, t, y) * smooth(0, b, h - 1 - y)

def flames():
    m = 10; u = np.zeros((H, W), np.float32); v = u.copy(); T = u.copy(); fuel = u.copy()
    kx = 2 - 2 * np.cos(np.pi * np.arange(W) / W); ky = 2 - 2 * np.cos(np.pi * np.arange(H) / H); den = kx[None] + ky[:, None]; den[0, 0] = 1
    n1, n2 = tile(5, 256, 1.9), tile(6, 256, 1.7); out = []; sub = 5
    foot = 482 - 30 * np.clip((X - 40) / 170, 0, 1) ** 2; strong = .46 + .62 * np.exp(-((X - 128) / 54) ** 2); strong *= smooth(4, 40, X) * smooth(214, 176, X)
    src = np.exp(-((Y - foot) / 10) ** 2) * strong; high = (foot - Y) / 400  # (a sheet of fire along the ground's edge, highest beside the body)
    adv = lambda q, a, b: nd.map_coordinates(q, [Y - b, X - a], order=1, mode="nearest")
    for k in range((N + m) * sub + 200):
        t = k / sub
        T = np.maximum(T, src * np.clip(.1 + 3.4 * (at(n1, X / 88 + .05 * t, t / 21 + X * 0) - .36), 0, 1.3))
        a, c = u, v - 2.2 * np.clip(strong, .3, 1)  # (a wind that carries it up)
        T, u, v = adv(T, a, c), adv(u, a, c), adv(v, a, c)
        T -= .0056 + .0075 * np.clip(high - .35 * strong, 0, 1); T *= .994; np.maximum(T, 0, out=T)
        v -= T * .085; u += .62 * (at(n2, X / 80, Y / 95 + t / 15) - .5) * np.minimum(T * 3, 1) - .0010 * (X - 124) * np.minimum(T * 2, 1)
        w = np.gradient(v, axis=1) - np.gradient(u, axis=0); gy, gx = np.gradient(np.abs(w)); q = np.hypot(gx, gy) + 1e-4
        u += .27 * gy / q * w; v -= .27 * gx / q * w; u *= .975; v *= .975
        d = np.gradient(u, axis=1) + np.gradient(v, axis=0); p = fft.idctn(fft.dctn(-d, type=2, workers=4) / den, type=2, workers=4)
        gy, gx = np.gradient(p); u -= gx; v -= gy; u[:, 0] = u[:, -1] = 0
        if k >= 200 and k % sub == 0: out.append(T.copy())
    res = []; n3, n4 = tile(7, 512, 1.8), tile(8, 512, 2.0)
    for i, f in enumerate(loop(out, m)):
        s = i / N; wx = at(n4, X / 300, Y / 420 + 2 * s) - .5  # (threads of brighter and darker gas, that rise with it)
        veins = ridge(at(n3, X / 210 + .55 * wx + f * .12, Y / 620 + 2 * s), 2.2); e = np.clip(f - .03, 0, None)
        e = 1.6 * (1.5 * e ** 2.1 + .62 * e) * (.22 + 1.45 * veins + .5 * np.clip((Y - 440) / 50, 0, 1))
        res.append(edges(tone(bloom(e, (3, .22), (14, .32))), 6, 30))
    return res

def side(y):  # how far the light stands from the middle, in cells' pixels: narrow at the feet and the head
    t = np.clip((500 - y) / 470, 0, 1); return 78 + 62 * np.sin(np.pi * np.clip(t * .92 + .06, 0, 1)) ** .8

def halo():  # veils of light that stream up along the body
    a, b, c = tile(11, 512, 2.1), tile(12, 512, 1.9), tile(13, 512, 2.4); res = []; s = side(Y)
    for i in range(N):
        t = i / N; wx = (at(c, X / 520 + .2, Y / 620 + t) - .5) + .4 * (at(b, X / 420 + .6, Y / 420 + t) - .5); d = X - s - 62 * wx; e = np.zeros((H, W), np.float32)
        for k, (off, wide, g) in enumerate(((0, 1., 1.), (16, 1.5, .6), (34, 2.1, .38))):  # (three veils, each softer than the one before)
            dd = d - off - 46 * (at(a, .3 * k + X / 900, Y / 560 + t + .37 * k) - .5) * (1 + k * .6); lit = .25 + 1.5 * at(b, .21 * k + dd / 700, Y / 480 + t + .5 * k) ** 1.6
            e += g * lit * (np.exp(-(dd / (2.6 * wide)) ** 2) * .9 + np.where(dd > 0, np.exp(-np.abs(dd) / (17 * wide)), np.exp(-np.abs(dd) / (5 * wide))) * (.35 + .8 * ridge(at(a, dd / 420 + .2 * k, Y / 1300 + t + .2 * k), 4)))
        e *= smooth(8, 190, Y) * smooth(506, 400, Y) * smooth(240, 175, X)
        res.append(edges(tone(1.15 * bloom(e, (4, .25), (16, .5)))))
    return res

def arcs():
    a, b, c = tile(21, 512, 1.8), tile(22, 512, 1.9), tile(23, 512, 1.6); res = []
    cx, cy, R = -30., 262., 208.; r = np.hypot(X - cx, (Y - cy) * .93); th = np.arctan2(Y - cy, X - cx)  # a blade of light
    for i in range(N):
        t = i / N; wob = (at(b, th / 2.4 + .1, r * 0 + t) - .5) * 16 + (at(c, th / 1.3 + t, r * 0 + .3) - .5) * 9
        d = r - R - wob; k = np.clip(1 - (np.abs(th) / 1.12) ** 2.2, 0, 1)
        core = np.exp(-(np.abs(d) / (.8 + 4.6 * k ** 2)) ** 1.6) * k ** .7 * (1.1 + 1.6 * at(a, th / 1.6 + t, r * 0 + .5) ** 2)
        fl = ridge(at(a, th / 2.2 + t, (r + 26 * at(b, th / 2 + t, r / 260)) / 250), 8)
        inner = np.exp(-np.clip(-d, 0, None) / 24) * (d < 3) * k ** 1.4 * (.12 + 1.5 * fl)
        out = np.exp(-np.clip(d, 0, None) / 9) * (d > -3) * k ** 1.5 * (.2 + .9 * ridge(at(c, th / 1.8 + t, r / 140 + .2), 5))
        e = 2.1 * core + inner + out * .8
        res.append(edges(tone(bloom(e, (3, .3), (12, .45))), 4))
    return res

def sparks():
    rng = np.random.default_rng(8); n = 58; res = []; S = 2
    x0 = np.concatenate([rng.normal(122, 26, n * 2 // 3), rng.uniform(35, 205, n - n * 2 // 3)]); life = rng.choice([1, 1, 2], n); ph = rng.random(n); rise = rng.uniform(210, 430, n)
    size = rng.uniform(.75, 1.35, n) + 1.3 * (rng.random(n) > .85); a1, a2, p1, p2 = rng.uniform(6, 20, n), rng.uniform(3, 9, n), rng.random(n), rng.random(n); y0 = rng.uniform(455, 492, n)
    mist, c = tile(31, 512, 2.1), tile(32, 512, 2.1)
    def pos(j, q): return x0[j] + a1[j] * np.sin(6.283 * (q * .9 + p1[j])) + a2[j] * np.sin(6.283 * (q * 2.3 + p2[j])), y0[j] - rise[j] * (1 - (1 - q) ** 1.5)
    for i in range(N):
        t = i / N; im = np.zeros((H, W), np.float32)
        for j in range(n):
            q0 = (t * (1 if life[j] == 1 else 1) + ph[j]) % 1; s = size[j]; tw = .65 + .35 * np.sin(6.283 * (3 * t + p2[j]))
            br = min(1, q0 * 9) * (1 - q0) ** 1.1 * tw * 2.4
            for z in range(5):  # (a short tail)
                x, y = pos(j, max(0, q0 - z * .0045)); g = br * (1 - z / 5) ** 1.3 * .75; ss = s * (1 - z * .06) * (1 - .35 * q0)
                xa, ya = int(x), int(y)
                if 8 < xa < W - 8 and 8 < ya < H - 8:
                    yy, xx = np.mgrid[ya - 7:ya + 8, xa - 7:xa + 8]; im[ya - 7:ya + 8, xa - 7:xa + 8] += g * np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (2 * ss ** 2))
        wx = at(c, X / 400, Y / 500 + t) - .5
        m = ridge(at(mist, (X + 90 * wx) / 380, Y / 700 + t), 6) * np.exp(-((X - 118 - 40 * wx) / 42) ** 2) * smooth(120, 470, Y) ** 1.4 * smooth(508, 470, Y)
        res.append(edges(tone(bloom(im, (3, 1.5), (10, 2.2)) + m * .5)))
    return res
# ---- seen from slightly above, on the ground: cells of 512x256
FW, FH = 512, 256
fy, fx = np.mgrid[0:FH, 0:FW].astype(np.float32); TILT = .31; CX, CY = 256., 176.
gx, gy = (fx - CX) / 232, (fy - CY) / (232 * TILT); gr, gt = np.hypot(gx, gy), np.arctan2(gy, gx)
near = .62 + .38 * np.clip(gy, -1, 1)

def glyphs(seed, n, size=96):  # signs of my own: strokes on a small grid
    r = np.random.default_rng(seed); from PIL import ImageDraw; out = []
    pts = [(x, y) for x in (.25, .5, .75) for y in (.12, .37, .63, .88)]
    for _ in range(n):
        im = Image.new("L", (size * 4, size * 4)); d = ImageDraw.Draw(im); w = int(size * .3)
        q = lambda p: (p[0] * size * 4, p[1] * size * 4); d.line([q((.5, .1)), q((.5, .9))], fill=255, width=w)
        for _ in range(r.integers(2, 4)):
            a, b = r.choice(len(pts), 2, replace=False); d.line([q((.5, pts[a][1])), q((pts[b][0] if pts[b][0] != .5 else .22, pts[b][1]))], fill=255, width=w)
        out.append(np.asarray(im.resize((size, size), Image.LANCZOS)).astype(np.float32) / 255)
    return out
def band(r, th, r0, r1, sym, seed):  # a ring of signs
    n = len(sym); s = np.mod(th / (2 * np.pi), 1) * n; i = s.astype(int) % n; u = (s % 1 - .5) * (2 * np.pi * (r0 + r1) / 2 / n) / (r1 - r0) + .5; v = 1 - (r - r0) / (r1 - r0); z = sym[0].shape[0]
    return nd.map_coordinates(np.stack(sym), [i, v * (z - 1), u * (z - 1)], order=1, mode="constant") * (v > 0) * (v < 1) * (u > 0) * (u < 1)
line = lambda r, c, w: np.exp(-(np.abs(r - c) / w) ** 2)
def star(r, th, n, step, R, w):  # n points, joined by straight lines
    x, y = r * np.cos(th), r * np.sin(th); a = np.zeros_like(r); h = np.cos(np.pi * step / n) * R
    for k in range(n): p = 2 * np.pi * (k + .5) / n; a = np.maximum(a, np.exp(-(np.abs(x * np.cos(p) + y * np.sin(p) - h) / w) ** 2))
    return a * (r < R)
def seal(r, th, spin, w=1.):  # turns on by a sixth and is the same again
    six = np.pi / 3; g = glyphs(4, 4); g2 = glyphs(9, 2)
    a = line(r, .985, .007 * w) + .7 * line(r, .80, .005 * w) + .5 * line(r, .53, .005 * w) + .25 * line(r, 1.03, .004 * w)
    a += .95 * band(r, th - spin * six, .83, .955, g * 6, 0) + .8 * star(r, th + spin * six, 6, 2, .795, .006 * w)
    a += .8 * band(r, th + spin * six, .555, .64, g2 * 9, 0) * (star(r, th + spin * six, 6, 2, .795, .03) < .1)
    return a
def fine(f, k=2):  # drawn larger, then made smaller: clean lines
    y, x = np.mgrid[0:FH * k, 0:FW * k].astype(np.float32) / k; a = (x - CX) / 232, (y - CY) / (232 * TILT); r, t = np.hypot(*a), np.arctan2(a[1], a[0])
    e = f(r, t); return e.reshape(FH, k, FW, k).mean((1, 3))
def curtain(t, seed, height):  # light that rises from the rim
    a, b = tile(seed, 512, 2.0), tile(seed + 1, 512, 2.0); im = np.zeros((FH, FW), np.float32); x = np.abs(gx)
    for s in (-1, 1):
        yy = np.sqrt(np.clip(1 - gx ** 2, 0, 1)) * s; foot = CY + yy * 232 * TILT; h = (foot - fy) / height; ang = np.arctan2(yy, gx) / (2 * np.pi)
        f = ridge(at(a, ang * 3 + .04 * np.sin(6.283 * (h + t)), h * .10 - t), 3) * 1.1 + .7 * at(b, ang * 8, h * .08 - t) ** 3
        im += np.where((h > 0) & (h < 1) & (x < 1), (1 - np.clip(h, 0, 1)) ** 2.3 * f * (1.0 if s > 0 else .6) * (.45 + .55 * x ** 2) * smooth(1, .93, x), 0)
    return im
def floor():
    n1, res = tile(41, 512, 1.4), []
    for i in range(N):
        t = i / N; s = fine(lambda r, th: seal(r, th, t, 1.25)); fl = at(n1, gt / 6.2832 + t, gr * .4 + .2) ; pulse = 1 + .12 * np.sin(6.283 * t)
        e = s * (1.0 + 1.6 * np.clip(fl - .42, 0, 1) * 2) * near * pulse + .10 * np.exp(-((gr - .8) / .28) ** 2) * near
        res.append(edges(tone(bloom(e * 1.25, (2.2, .5), (9, .7)) + 1.15 * curtain(t, 43, 118)), 6, 6, 20, 6))
    return res
def waves():
    n1, n2, res = tile(51, 512, 1.9), tile(52, 512, 1.7), []; K = 2
    for i in range(N):
        e = np.zeros((FH, FW), np.float32)
        for j in range(K):
            t = (i / N + j / K) % 1; R = .16 + .84 * (1 - (1 - t) ** 1.7); lit = np.sin(np.pi * t ** .7) ** 1.1
            wob = .055 * (at(n1, gt / 6.2832 * 2, gr * 0 + t * .5 + j * .37) - .5); d = gr - R - wob
            e += lit * near * (2.4 * np.exp(-(np.abs(d) / .013) ** 1.5) + np.where(d < 0, np.exp(d / .13), np.exp(-d / .018)) * (.10 + 1.5 * ridge(at(n2, gt / 6.2832 * 3, (gr - R * .55) * .55 + j * .4), 5)))
            foot = CY + np.sqrt(np.clip((R * 232) ** 2 - (fx - CX) ** 2, 0, None)) * TILT; h = (foot - fy) / (52 * lit + 4)  # (its crest stands up a little)
            e += lit * .55 * np.where((h > 0) & (h < 1) & (np.abs(fx - CX) < R * 232), (1 - np.clip(h, 0, 1)) ** 2.6 * (.25 + 1.4 * ridge(at(n2, (fx - CX) / (R * 700), h * .12 + t * .5 + j * .3), 4)), 0)
        res.append(edges(tone(bloom(e, (2.5, .4), (10, .55))), 6, 6, 20, 6))
    return res
# ---- three comets around the character: 36 cells of 341x341, a third of a turn
def orbit():
    M, Z, S = 36, 341, 2; rng = np.random.default_rng(6); res = []; dust = [(rng.random(), rng.normal(0, 7), rng.normal(0, 9), rng.random()) for _ in range(34)]
    for i in range(M):
        im = np.zeros((Z * S, Z * S), np.float32)
        def dot(x, y, s, g):
            x, y, s = x * S, y * S, s * S; k = int(s * 3.5) + 2; xa, ya = int(x), int(y)
            if k < xa < Z * S - k and k < ya < Z * S - k: yy, xx = np.mgrid[ya - k:ya + k + 1, xa - k:xa + k + 1]; im[ya - k:ya + k + 1, xa - k:xa + k + 1] += g * np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (2 * s * s))
        for c in range(3):
            def path(turn):  # (one closed way for all three, tilted, waving up and down)
                n = .5 + .5 * np.sin(turn); return 170.5 + np.cos(turn) * 137, 172 + np.sin(turn) * 40 + 46 * np.sin(turn * 2 + .6), n
            head = 2 * np.pi * (c + i / M) / 3
            for k in range(210):
                q = k / 210; x, y, n = path(head - q * 1.75); g = (1 - q) ** 2.1 * (.25 + .75 * n) * (.35 + .65 * min(1, abs(x - 170.5) / 70))
                for w in (-1, 0, 1): dot(x, y + w * 5.5 * np.sin(q * 9 + c + 1.5 * w) * q ** .6, (2.3 if w == 0 else 1.0) * (1 - .75 * q) * (.65 + .5 * n), g * (.17 if w == 0 else .22))
            for p, ox, oy, z in dust:
                x, y, n = path(head - .1 - p * 1.8); dot(x + ox * p * 1.6, y + oy * p * 1.6 + 10 * p, .8 + .5 * z, (1 - p) ** 1.3 * (.2 + .8 * n) * 1.1)
            x, y, n = path(head); dot(x, y, 3.4 * (.65 + .5 * n), 3.2 * (.35 + .65 * n)); dot(x, y, 10 * (.65 + .5 * n), .55 * (.3 + .7 * n))
        im = im.reshape(Z, S, Z, S).mean((1, 3)); res.append(edges(tone(bloom(im * 1.25, (4, .5), (13, .6))), 6, 6, 6, 6))
    return res
def dial():  # three rings that turn against each other, and the shine that runs around them; each a picture of 1024
    Z = 1024; k = 2; y, x = np.mgrid[0:Z * k, 0:Z * k].astype(np.float32) / k; x, y = (x - 511.75) / 490, (y - 511.75) / 490; r, th = np.hypot(x, y), np.arctan2(y, x)
    down = lambda a: a.reshape(Z, k, Z, k).mean((1, 3)); tick = lambda n, w: (np.abs(np.mod(th / (2 * np.pi) * n + .5, 1) - .5) < w)
    outer = line(r, .955, .0034) + .5 * line(r, .925, .002) + .9 * band(r, th, .835, .915, glyphs(4, 8) * 3, 0) + .5 * line(r, .822, .002) + .55 * tick(144, .09) * (r > .958) * (r < .974)
    mid = .8 * line(r, .79, .0028) + .5 * tick(72, .07) * (r > .765) * (r < .785) + .8 * np.maximum(0, np.sin(th * 3)) ** .3 * line(r, .745, .006) + sum(np.exp(-(np.hypot(x - .79 * np.cos(p), y - .79 * np.sin(p)) / .014) ** 2) * 1.4 for p in np.arange(6) * np.pi / 3)
    q = np.mod(-th / (2 * np.pi), .5) * 2; sweep = q ** 4 * smooth(1, .9, q) * 1.5 * (np.exp(-(np.abs(r - .955) / .012) ** 1.4) + .30 * np.exp(-((r - .88) / .06) ** 2) + .5 * line(r, .79, .008))
    return [tone(bloom(down(a) * g, (3, .7), (12, .9), (34, .7))) * smooth(1.04, .99, down(r)) for a, g in ((outer, 1.7), (mid, 1.7), (sweep, 1.3))]

def dxt5(a):  # white, with the light in the alpha: 16 greys' worth of steps in every 4x4 block
    h, w = a.shape; q = a.reshape(h // 4, 4, w // 4, 4).swapaxes(1, 2).reshape(-1, 16).astype(np.int32); hi, lo = q.max(1), q.min(1); d = np.maximum(hi - lo, 1)
    k = np.rint((q - lo[:, None]) * 7 / d[:, None]).astype(np.uint64); code = np.array([1, 7, 6, 5, 4, 3, 2, 0], np.uint64)[k]; code[hi == lo] = 0
    bits = (code << (np.arange(16, dtype=np.uint64) * np.uint64(3))).sum(1, dtype=np.uint64); out = np.zeros((len(q), 16), np.uint8)
    out[:, 0], out[:, 1] = hi, lo
    for n in range(6): out[:, 2 + n] = (bits >> np.uint64(8 * n)) & np.uint64(255)
    out[:, 8:12] = 255; return out.tobytes()
def save(name, a):  # a BLP as the game's own are: DXT5 with all smaller sizes
    import struct
    a = a.astype(np.float32); h, w = a.shape; parts = []; ww, hh = w, h
    while True:
        p = np.pad(np.rint(a).astype(np.uint8), ((0, -a.shape[0] % 4), (0, -a.shape[1] % 4)), mode="edge"); parts.append(dxt5(p))
        if ww == hh == 1: break
        if hh > 1: a = (a[0::2] + a[1::2]) / 2; hh //= 2
        if ww > 1: a = (a[:, 0::2] + a[:, 1::2]) / 2; ww //= 2
    pos, offs = 1172, []
    for p in parts: offs.append(pos); pos += len(p)
    n = 16 - len(parts); head = b"BLP2" + struct.pack("<I4B2I", 1, 2, 8, 7, 1, w, h) + struct.pack("<16I", *offs, *[0] * n) + struct.pack("<16I", *map(len, parts), *[0] * n)
    open(name, "wb").write(head.ljust(1172, b"\0") + b"".join(parts))
def sheet(f):  # all the frames on one picture of 2048, row by row
    f = np.asarray(f); n, h, w = f.shape; s = np.zeros((2048, 2048), np.uint8); c = 2048 // w
    for i in range(n): y, x = i // c * h, i % c * w; s[y:y + h, x:x + w] = f[i]
    return s
if __name__ == "__main__":
    MEDIA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "media", "ui", "fx_")
    for name in sys.argv[1:]:
        f = (np.stack(globals()[name]()).clip(0, 1) * 255).astype(np.uint8); np.save(os.path.join(OUT, "fx_%s.npy" % name), f)
        if name == "dial":
            for k in range(3): save(MEDIA + "dial%d.blp" % (k + 1), f[k])
        else: save(MEDIA + name + ".blp", sheet(f))
