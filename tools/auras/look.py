# Puts the frames together as the game does, for a look: python look.py <out.png> <look> ...
import sys, os, numpy as np
from PIL import Image
OUT = os.environ.get("FX_OUT", "."); C = dict(flames=(1, .45, .13), halo=(.35, .65, 1), arcs=(.62, .42, 1), sparks=(1, .72, .28), floor=(.35, .65, 1), waves=(.3, .9, .65), orbit=(.62, .42, 1), dial=(1, .72, .28))
def scene(name, hero, i):
    a = np.load(os.path.join(OUT, "fx_%s.npy" % name)).astype(np.float32) / 255; n = len(a); c = np.array(C[name]); c2 = c ** .45
    im = np.zeros((620, 560, 3), np.float32) + np.array([.10, .115, .12]); im += np.linspace(.05, 0, 620)[:, None, None]
    def add(p, cx, cy, w, h):
        q = np.asarray(Image.fromarray((p * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255; y, x = int(cy - h / 2), int(cx - w / 2)
        im[y:y + h, x:x + w] += q[..., None] * c * .8 + q[..., None] * c2 * .8 * .55
    h = np.asarray(hero).astype(np.float32) / 255; y, x = 500 - h.shape[0], 280 - h.shape[1] // 2; s = im[y:y + h.shape[0], x:x + h.shape[1]]; s[:] = s * (1 - h[..., 3:]) + h[..., :3] * h[..., 3:]
    if a.shape[2] == 256: add(a[i % n], 280 + 132, 270, 264, 528); add(a[(i + 13) % n][:, ::-1], 280 - 132, 270, 264, 528)
    elif a.shape[2] == 512: add(a[i % n], 280, 485 - 48, 500, 250)
    elif name == "dial":
        for k, sp in enumerate((-9, 14, -60)): add(np.asarray(Image.fromarray((a[k] * 255).astype(np.uint8)).rotate(sp * i / 8)).astype(np.float32) / 255, 280, 310, 500, 500)
    else: add(a[i % n], 280, 310, 500, 500)
    return (im.clip(0, 1) * 255).astype(np.uint8)
hero = Image.open(os.environ["HERO"]).convert("RGBA"); hero = hero.resize((int(hero.width * 370 / hero.height), 370), Image.LANCZOS)
Image.fromarray(np.concatenate([np.concatenate([scene(n, hero, i) for i in (0, 11)], 0) for n in sys.argv[2:]], 1)).save(sys.argv[1])
