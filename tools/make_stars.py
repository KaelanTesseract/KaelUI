"""Draws the pictures of the design "Star chart": media/ui/stars_*.tga, card_sky, card_stars and the classes' constellations. Needs Pillow."""
import math
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from make_steel import OUT, S, WHITE, done, flat, grey, less, ramp, scaled

SILVER = (201, 210, 220)


def scoop(size, inset, c, pad=0):
    """A mask: a rectangle whose corners curve inwards around its (outer) corner points."""
    m = Image.new("L", (size * S, size * S), 0)
    d = ImageDraw.Draw(m)
    a, b = (pad + inset) * S, (size - pad - inset) * S
    d.rectangle((a, a, b - 1, b - 1), fill=255)
    r = c * S
    for x in (pad * S, (size - pad) * S):
        for y in (pad * S, (size - pad) * S):
            d.ellipse((x - r - inset * S, y - r - inset * S, x + r + inset * S, y + r + inset * S), fill=0)
    return m


def star_points(x, y, r, waist=0.2):
    return [(x + (r if i % 2 == 0 else r * waist) * math.sin(i * math.pi / 4), y - (r if i % 2 == 0 else r * waist) * math.cos(i * math.pi / 4)) for i in range(8)]


def star(mask, x, y, r, scale=S):
    ImageDraw.Draw(mask).polygon([(a * scale, b * scale) for a, b in star_points(x, y, r)], fill=255)


# ---- grounds: white, to be coloured -------------------------------------------------------------------------------------------
done("card_stars", flat(64), scoop(64, 0.5, 9), 64)
done("card_sky", flat(64), scoop(64, 0.5, 13), 64)


# ---- the frame's lines: the picture reaches 6 beyond the card, for the stars in its corners ---------------------------------------
def rim(name, size, c, corners, r):
    n = size * S
    pad = 6
    dark = less(scoop(size, -0.6, c, pad), scoop(size, 2.2, c, pad))
    line = less(scoop(size, 0, c, pad), scoop(size, 1.35, c, pad))
    second = less(scoop(size, 5, c, pad), scoop(size, 6, c, pad))
    colour = flat(size, v=(0, 0, 0))
    slant = Image.new("RGB", (size, size))
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * size - 2)
            stops = [(0, 240), (0.3, 150), (0.62, 98), (1, 186)]
            for (a, va), (b, vb) in zip(stops, stops[1:]):
                if a <= t <= b:
                    slant.putpixel((x, y), grey(va + (vb - va) * (t - a) / (b - a), 1.1))
                    break
    slant = slant.resize((n, n), Image.BICUBIC)
    colour.paste(slant, (0, 0), line)
    colour.paste(flat(size, v=SILVER), (0, 0), second)
    mask = ImageChops.lighter(ImageChops.lighter(scaled(dark, 0.5), line), scaled(second, 0.17))
    sparks = Image.new("L", (n, n), 0)
    for x, y in corners:
        star(sparks, pad + 3 if x == 0 else size - pad - 3, pad + 3 if y == 0 else size - pad - 3, r)
    halo = scaled(sparks.filter(ImageFilter.GaussianBlur(1.6 * S)), 0.55)
    colour.paste(flat(size, v=(224, 233, 243)), (0, 0), halo)
    colour.paste(flat(size, v=(240, 245, 250)), (0, 0), sparks)
    done(name, colour, ImageChops.lighter(mask, ImageChops.lighter(halo, sparks)), size)


rim("stars_rim", 128, 13, ((1, 0), (1, 1), (0, 1)), 7.5)
rim("stars_edge", 64, 9, ((0, 0), (1, 0), (1, 1), (0, 1)), 5.5)

# ---- the sky: dust that repeats, and a shimmer -----------------------------------------------------------------------------------------
random.seed(11)
size = 512
dust = Image.new("L", (size * 4, size * 4), 0)
d = ImageDraw.Draw(dust)
for i in range(270):
    x, y = random.random() * size, random.random() * size
    r, light = random.choice((0.45, 0.45, 0.6, 0.6, 0.85)), int(random.uniform(24, 125))
    for ox in (-size, 0, size):
        for oy in (-size, 0, size):
            d.ellipse(((x + ox - r) * 4, (y + oy - r) * 4, (x + ox + r) * 4, (y + oy + r) * 4), fill=light)
dust = dust.resize((size, size), Image.BOX)
Image.merge("RGBA", [Image.new("L", dust.size, 255)] * 3 + [dust]).save(OUT / "stars_dust.tga", compression=None)
size = 128
shine = Image.new("L", (size, size))
for y in range(size):
    for x in range(size):
        t = min(1, math.hypot((x / size - 0.62) / 0.6 if x / size < 0.62 else (x / size - 0.62) / 0.9, y / size / 0.98))
        edge = min(1, (1 - x / size) * 9)
        shine.putpixel((x, y), int(255 * (1 - t) ** 1.7 * edge + random.random()))
Image.merge("RGBA", [Image.new("L", shine.size, 255)] * 3 + [shine]).save(OUT / "stars_shine.tga", compression=None)

# ---- buttons and fields: 32 high, round ends ----------------------------------------------------------------------------------------------
n = 32 * S
def pill(inset):
    m = Image.new("L", (n, n), 0)
    ImageDraw.Draw(m).rounded_rectangle((inset * S, inset * S, n - 1 - inset * S, n - 1 - inset * S), (12 - inset) * S, fill=255)
    return m
line = less(pill(0), pill(1.1))
done("stars_button", flat(32, v=(196, 206, 217)), ImageChops.lighter(scaled(line, 0.5), scaled(pill(1), 0.055)), 32)
colour = flat(32, v=(0, 0, 0))
colour.paste(flat(32, v=(170, 182, 196)), (0, 0), line)
done("stars_well", colour, ImageChops.lighter(scaled(line, 0.36), scaled(pill(1), 0.4)), 32)
colour = ramp(n, n, [(0, 190), (0.5, 124), (1, 84)])
colour.paste(WHITE, (0, 0), line)
done("stars_lit", colour, ImageChops.lighter(line, scaled(pill(1), 0.86)), 32)

# ---- the edge around a thing: its corners as dark as the ground; and the line that takes the colour of its quality --------------------------
def round_(inset, r):
    m = Image.new("L", (n, n), 0)
    ImageDraw.Draw(m).rounded_rectangle((inset * S, inset * S, n - 1 - inset * S, n - 1 - inset * S), max(1, r - inset) * S, fill=255)
    return m
whole = Image.new("L", (n, n), 255)
colour = flat(32, v=(13, 15, 19))
line = less(round_(0.4, 7), round_(1.4, 7))
colour.paste(flat(32, v=(98, 107, 118)), (0, 0), line)
done("stars_slot", colour, ImageChops.lighter(less(whole, round_(0.4, 7)), scaled(line, 0.8)), 32)
line = less(round_(0.4, 7), round_(1.9, 7))
inner = scaled(less(round_(1.5, 7), round_(4, 7)).filter(ImageFilter.GaussianBlur(1.6 * S)), 0.5)
inner = ImageChops.multiply(inner, round_(1.5, 7))
done("stars_line", flat(32), ImageChops.lighter(line, inner), 32)

# ---- single stars: under a chosen word; at a new thing (at the top right of a picture that reaches 6 beyond it) --------------------------------
def spark(name, size, x, y, r):
    m = Image.new("L", (size * S, size * S), 0)
    star(m, x, y, r)
    done(name, flat(size), ImageChops.lighter(m, scaled(m.filter(ImageFilter.GaussianBlur(r * S / 4)), 0.6)), size)
spark("stars_spark", 32, 16, 16, 14)
spark("stars_new", 64, 53, 11, 10.5)

# ---- the orbit: a dark disc with its ring, and the moon to be coloured ---------------------------------------------------------------------------
size, m = 128, 64
def disc(x, y, r):
    k = Image.new("L", (size * S, size * S), 0)
    ImageDraw.Draw(k).ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), fill=255)
    return k
body, ring = disc(m, m, 48), less(disc(m, m, 48), disc(m, m, 45.4))
colour = flat(size, v=(11, 13, 17))
colour.paste(ramp(size * S, size * S, [(0, 225), (0.5, 130), (1, 165)]), (0, 0), ring)
dots = Image.new("L", (size * S, size * S), 0)
d = ImageDraw.Draw(dots)
for i in range(64):
    a = i * math.pi / 32
    x, y = m + 57 * math.cos(a), m + 57 * math.sin(a)
    d.ellipse(((x - 0.9) * S, (y - 0.9) * S, (x + 0.9) * S, (y + 0.9) * S), fill=95)
colour.paste(flat(size, v=SILVER), (0, 0), dots.point(lambda v: 255 if v else 0))
done("stars_ring", colour, ImageChops.lighter(body, dots), size)
o = m + 48 * math.sqrt(0.5)
moon = disc(o, 2 * m - o, 7)
halo = scaled(disc(o, 2 * m - o, 10).filter(ImageFilter.GaussianBlur(5 * S)), 0.75)
done("stars_moon", flat(size), ImageChops.lighter(ImageChops.lighter(moon, halo), scaled(disc(m, m, 45), 0.13)), size)

# ---- the constellations: 256 x 256, white, to be coloured ----------------------------------------------------------------------------------------------
# class: { x, y, size of each star } and which are joined.
SIGNS = {
    "shaman": ([(148, 18, 5), (92, 92, 4), (54, 134, 6.5), (112, 138, 3.5), (92, 186, 4), (72, 240, 5.5), (138, 164, 4), (186, 106, 6), (134, 102, 3.5), (166, 54, 3)],
               [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), (8, 9), (9, 0)]),
    "warrior": ([(40, 30, 6), (104, 100, 3.5), (164, 166, 4.5), (222, 226, 5.5), (216, 30, 6), (152, 100, 3.5), (92, 166, 4.5), (34, 226, 5.5), (128, 128, 4), (190, 142, 3.5), (140, 192, 3.5), (66, 142, 3.5), (116, 192, 3.5)],
                [(0, 1), (1, 8), (8, 2), (2, 3), (4, 5), (5, 8), (8, 6), (6, 7), (9, 2), (2, 10), (11, 6), (6, 12)]),
    "paladin": ([(48, 40, 6), (128, 28, 4), (208, 40, 6), (214, 104, 4), (150, 112, 4), (106, 112, 4), (42, 104, 4), (128, 170, 3.5), (128, 238, 6.5)],
                [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 0), (5, 7), (4, 7), (7, 8)]),
    "hunter": ([(96, 20, 6), (158, 58, 4), (188, 128, 5.5), (158, 198, 4), (96, 236, 6), (90, 128, 3.5), (28, 128, 5), (236, 128, 6.5), (214, 106, 3), (214, 150, 3)],
               [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 0), (6, 5), (5, 2), (2, 7), (8, 7), (7, 9)]),
    "rogue": ([(128, 12, 6.5), (152, 58, 3.5), (146, 148, 4), (110, 148, 4), (104, 58, 3.5), (66, 156, 5), (190, 156, 5), (128, 176, 3.5), (128, 240, 6)],
              [(0, 1), (1, 2), (2, 3), (3, 4), (4, 0), (5, 3), (2, 6), (3, 7), (2, 7), (7, 8)]),
    "priest": ([(128, 14, 6.5), (128, 88, 5.5), (58, 88, 5), (198, 88, 5), (128, 162, 3.5), (128, 242, 6.5), (76, 36, 3.5), (180, 36, 3.5), (76, 142, 3.5), (180, 142, 3.5)],
               [(0, 1), (2, 1), (1, 3), (1, 4), (4, 5), (6, 1), (7, 1), (8, 1), (9, 1)]),
    "mage": ([(128, 12, 6), (228, 70, 5), (228, 186, 5), (128, 244, 6), (28, 186, 5), (28, 70, 5), (128, 128, 6.5), (128, 66, 3.5), (182, 97, 3.5), (182, 159, 3.5), (128, 190, 3.5), (74, 159, 3.5), (74, 97, 3.5)],
             [(6, 7), (7, 0), (6, 8), (8, 1), (6, 9), (9, 2), (6, 10), (10, 3), (6, 11), (11, 4), (6, 12), (12, 5), (7, 8), (8, 9), (9, 10), (10, 11), (11, 12), (12, 7)]),
    "warlock": ([(134, 10, 6.5), (176, 74, 4), (208, 142, 5), (190, 206, 4), (128, 242, 6), (66, 206, 4), (48, 142, 5), (80, 92, 4), (102, 126, 3), (128, 176, 6), (96, 170, 3), (160, 170, 3)],
                [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), (8, 0), (10, 9), (9, 11)]),
    "druid": ([(128, 128, 5), (184, 164, 4.5), (176, 222, 4), (128, 236, 5.5), (80, 222, 4), (72, 164, 4.5), (34, 116, 6), (92, 48, 6), (164, 48, 6), (222, 116, 6)],
              [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 0), (5, 6), (0, 7), (0, 8), (1, 9)]),
}
Z, size = 4, 256
for name, (places, joined) in SIGNS.items():
    k, lines = Image.new("L", (size * Z, size * Z), 0), Image.new("L", (size * Z, size * Z), 0)
    d = ImageDraw.Draw(lines)
    for a, b in joined:
        (x1, y1, r1), (x2, y2, r2) = places[a], places[b]
        far = math.hypot(x2 - x1, y2 - y1)
        u, v = (x2 - x1) / far, (y2 - y1) / far
        g1, g2 = min(r1 + 5, far / 3), min(r2 + 5, far / 3)
        d.line(((x1 + u * g1) * Z, (y1 + v * g1) * Z, (x2 - u * g2) * Z, (y2 - v * g2) * Z), fill=140, width=int(1.3 * Z))
    for x, y, r in places:
        star(k, x, y, min(r * 2.2, 12), Z)
    halo = scaled(k.filter(ImageFilter.GaussianBlur(5 * Z)), 0.9)
    alpha = ImageChops.lighter(ImageChops.lighter(k, halo), lines).resize((size, size), Image.BOX)
    Image.merge("RGBA", [Image.new("L", alpha.size, 255)] * 3 + [alpha]).save(OUT / f"sky_{name}.tga", compression=None)
