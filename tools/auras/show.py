# The addon's own drawing of every look, from the finished files: python tools/auras/show.py <out.png> <seconds> ... (HERO: a picture of a character)
import sys, os, subprocess, functools, numpy as np
from PIL import Image
KINDS = dict(flames=(.85, .42, .16), arcs=(.55, .38, .85), halo=(.25, .52, .9), sparks=(.9, .7, .3), floor=(.25, .52, .9), waves=(.3, .72, .42), orbit=(.55, .38, .85), runes=(.9, .7, .3))
Z = 1.25; W, H = 540, 600
@functools.lru_cache(None)
def blp(n): return Image.open("media/ui/%s.blp" % n).convert("RGBA").split()[3]
def scene(key, t):
    im = np.zeros((H, W, 3), np.float32) + np.array([.13, .15, .13]); im += np.linspace(.07, 0, H)[:, None, None]; cy = 310
    h = Image.open(os.environ["HERO"]).convert("RGBA"); h = h.resize((int(h.width * 300 * Z / h.height), int(300 * Z)), Image.LANCZOS); h = np.asarray(h).astype(np.float32) / 255
    y, x = int(cy + 145 * Z) - h.shape[0], W // 2 - h.shape[1] // 2; s = im[y:y + h.shape[0], x:x + h.shape[1]]; s[:] = s * (1 - h[..., 3:]) + h[..., :3] * h[..., 3:]
    for l in subprocess.run(["luajit", "tools/auras/parts.lua", key, str(t), *map(str, KINDS[key])], capture_output=True, text=True, check=True).stdout.splitlines():
        n, *v = l.split("\t"); w, hh, px, py, l_, r_, t_, b_, a, turn, r, g, b = map(float, v); p = blp(n); s = p.size[0]
        q = p.crop([round(c * s) for c in (min(l_, r_), t_, max(l_, r_), b_)])
        if r_ < l_: q = q.transpose(Image.FLIP_LEFT_RIGHT)
        q = q.resize((round(w * Z), round(hh * Z)), Image.BICUBIC).rotate(np.degrees(turn), Image.BICUBIC); L = Image.new("L", (W, H)); L.paste(q, (round(W / 2 + px * Z - q.width / 2), round(cy - py * Z - q.height / 2)))
        im = np.minimum(1, im + np.asarray(L).astype(np.float32)[..., None] / 255 * np.array([r, g, b]) * a * .8)  # (0.8: the strength set at first)
    return (im.clip(0, 1) * 255).astype(np.uint8)
ks = list(KINDS); ts = [float(t) for t in sys.argv[2:]]
rows = [np.concatenate([scene(k, t) for k in part], 1) for t in ts for part in (ks[:4], ks[4:])]
Image.fromarray(np.concatenate(rows)).save(sys.argv[1])
