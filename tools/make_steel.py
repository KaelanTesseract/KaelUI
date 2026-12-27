"""Draws the pictures of the design "Steel and seal": media/ui/steel_*.tga and the classes' signs. Needs Pillow."""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "media" / "ui"
S = 8  # drawn larger, then scaled down: smooth edges
WHITE, DARK = (255, 255, 255), (3, 3, 4)


def grey(v, blue=1.07):
    return (int(v), int(min(255, v * (1 + (blue - 1) / 2))), int(min(255, v * blue)))


def ramp(w, h, stops):
    """A picture w x h whose colour runs from top to bottom: stops [(place 0-1, brightness)]."""
    column = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        for (a, va), (b, vb) in zip(stops, stops[1:]):
            if a <= t <= b:
                column.putpixel((0, y), grey(va + (vb - va) * (t - a) / max(1e-6, b - a)))
                break
    return column.resize((w, h))


def cut(size, inset, c, corners="abcd", h=None):
    """A mask: a rectangle with cut corners (a top left, b top right, c bottom right, d bottom left), sizes in final pixels."""
    w, h = size, h or size
    m = Image.new("L", (w * S, h * S), 0)
    l, t, r, b = inset, inset, w - inset, h - inset
    k = {x: (c if x in corners else 0) for x in "abcd"}
    points = [(l + k["a"], t), (r - k["b"], t), (r, t + k["b"]), (r, b - k["c"]), (r - k["c"], b), (l + k["d"], b), (l, b - k["d"]), (l, t + k["a"])]
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in points], fill=255)
    return m


def less(a, b):
    return ImageChops.subtract(a, b)


def scaled(mask, share):
    return mask.point(lambda v: int(v * share))


def done(name, colour, mask, w, h=None):
    h = h or w
    # Premultiplied while it shrinks, so that no dark or bright seam comes from what is clear.
    colour = colour.convert("RGB")
    black = Image.composite(colour, Image.new("RGB", colour.size), mask).resize((w, h), Image.BOX)
    alpha = mask.resize((w, h), Image.BOX)
    out = Image.new("RGBA", (w, h))
    p, q, a = out.load(), black.load(), alpha.load()
    for y in range(h):
        for x in range(w):
            v = a[x, y]
            p[x, y] = tuple(min(255, c * 255 // v) for c in q[x, y]) + (v,) if v else (128, 128, 128, 0)
    out.save(OUT / f"{name}.tga", compression=None)


def flat(w, h=None, v=WHITE):
    return Image.new("RGB", (w * S, (h or w) * S), v)


# ---- grounds: white, to be coloured -------------------------------------------------------------------------------------------
done("card_steel", flat(64), cut(64, 0.5, 9), 64)
done("card_plate", flat(64), cut(64, 1, 14), 64)
done("button_steel", flat(32), cut(32, 0, 6, "ac"), 32)


# ---- the frame's rim ------------------------------------------------------------------------------------------------------------
def rim(name, size, c, band, gems):
    n = size * S
    outer, metal = cut(size, 0, c), cut(size, 1, c - 0.4)
    inner, hollow = cut(size, 1 + band, c - band * 0.55), cut(size, 2 + band, c - band * 0.6 - 0.4)
    colour = flat(size, v=DARK)
    steel = ramp(n, n, [(0, 196), (0.03, 150), (0.12, 116), (0.3, 88), (0.7, 52), (0.92, 60), (0.97, 78), (1, 40)])
    colour.paste(steel, (0, 0), less(metal, inner))
    shine = less(metal, cut(size, 2, c - 0.8))  # (a fine light along the outer edge)
    colour.paste(ramp(n, n, [(0, 235), (0.2, 150), (0.8, 84), (1, 100)]), (0, 0), scaled(shine, 0.7))
    mask = less(outer, hollow)
    if gems:  # a fine second line, and cut studs where the corners are cut
        line = less(cut(size, 5 + band, c - band * 0.6 - 2), cut(size, 6 + band, c - band * 0.6 - 2.4))
        colour.paste(flat(size, v=(170, 178, 187)), (0, 0), line)
        mask = ImageChops.lighter(mask, scaled(line, 0.13))
        draw, m = ImageDraw.Draw(colour), ImageDraw.Draw(mask)
        o = c / 2 + 1.5
        for x, y in ((size - o, o), (size - o, size - o), (o, size - o)):
            for r, fills in ((8, (DARK,) * 4), (6.4, (grey(205), grey(112), grey(52), grey(142)))):
                tips = [(x, y - r), (x + r, y), (x, y + r), (x - r, y)]
                order = ((3, 0), (0, 1), (1, 2), (2, 3))
                for (i, j), fill in zip(order, fills):
                    draw.polygon([(a * S, b * S) for a, b in ((x, y), tips[i], tips[j])], fill=fill)
                m.polygon([(a * S, b * S) for a, b in tips], fill=255)
    done(name, colour, mask, size)


rim("steel_rim", 128, 14, 4, True)
rim("steel_edge", 64, 9, 2, False)

# ---- the plate at the top: 40 high ------------------------------------------------------------------------------------------------
w, h = 64, 40
colour = ramp(w * S, h * S, [(0, 74), (0.12, 58), (0.5, 38), (0.93, 24), (1, 22)])
draw = ImageDraw.Draw(colour)
draw.rectangle((0, (h - 2) * S, w * S, h * S), fill=DARK)
mask = cut(w, 0, 11, "ab", h)
done("steel_head", colour, mask, w, h)

# ---- buttons: 32 high ----------------------------------------------------------------------------------------------------------------
def plate(name, edge, ground, size=32, c=6):
    n = size * S
    colour = flat(size, v=DARK)
    colour.paste(ramp(n, n, edge), (0, 0), cut(size, 1, c - 0.4, "ac"))
    colour.paste(ramp(n, n, ground), (0, 0), cut(size, 2, c - 0.8, "ac"))
    done(name, colour, cut(size, 0, c, "ac"), size)


plate("steel_button", [(0, 158), (0.45, 74), (1, 46)], [(0, 70), (0.55, 42), (1, 30)])
plate("steel_lit", [(0, 255), (0.45, 205), (1, 130)], [(0, 150), (0.55, 104), (1, 78)])  # (takes the class's colour)

# ---- a sunken field ----------------------------------------------------------------------------------------------------------------------
n = 32 * S
colour = ramp(n, n, [(0, 0), (0.12, 3), (0.35, 9), (1, 14)])
draw = ImageDraw.Draw(colour)
draw.rectangle((0, n - S, n, n), fill=grey(60))
draw.rectangle((0, 0, S - 1, n - S), fill=DARK)
draw.rectangle((n - S, 0, n, n - S), fill=DARK)
done("steel_well", colour, scaled(Image.new("L", (n, n), 255), 0.86), 32)

# ---- the edge around a thing: what is outside its cut corners is as dark as the ground -----------------------------------------------------
size, c = 32, 4.5
colour = flat(size, v=(17, 18, 21))
colour.paste(ramp(n, n, [(0, 132), (0.4, 72), (1, 62)]), (0, 0), cut(size, 0, c, "ac"))
colour.paste(flat(size, v=DARK), (0, 0), cut(size, 1.4, c - 0.7, "ac"))
hole = cut(size, 2.4, c - 1.2, "ac")
whole = Image.new("L", (n, n), 255)
done("steel_slot", colour, less(whole, hole), size)

# ---- light above the line of a thing's quality ------------------------------------------------------------------------------------------------
light = Image.new("L", (8, 32))
for y in range(32):
    for x in range(8):
        light.putpixel((x, y), int(255 * (y / 31) ** 2.2))
Image.merge("RGBA", [Image.new("L", (8, 32), 255)] * 3 + [light]).save(OUT / "steel_glow.tga", compression=None)

# ---- the seal ------------------------------------------------------------------------------------------------------------------------------------
size, m = 128, 64
def diamond(r):
    k = Image.new("L", (size * S, size * S), 0)
    ImageDraw.Draw(k).polygon([(m * S, (m - r) * S), ((m + r) * S, m * S), (m * S, (m + r) * S), ((m - r) * S, m * S)], fill=255)
    return k
colour = flat(size, v=DARK)
draw = ImageDraw.Draw(colour)
R = 56
for tip, fill in (((-1, -1), grey(214)), ((1, -1), grey(166)), ((1, 1), grey(54)), ((-1, 1), grey(96))):
    draw.polygon([(m * S, m * S), ((m + tip[0] * R) * S, m * S), (m * S, (m + tip[1] * R) * S)], fill=fill)
colour.paste(DARK, (0, 0), diamond(R - 10))
whole = diamond(R + 5)
shadow = Image.new("L", whole.size, 0)
shadow.paste(diamond(R + 6), (0, 3 * S))
shadow = scaled(shadow.filter(ImageFilter.GaussianBlur(2 * S)), 0.6)
done("steel_seal", colour, ImageChops.lighter(whole, shadow), size)
colour = ramp(size * S, size * S, [(0, 160), (0.499, 118), (0.5, 72), (1, 46)])
rand = less(diamond(R - 13), diamond(R - 15.5))
colour.paste(grey(214, 1), (0, 0), rand)
done("steel_gem", colour, diamond(R - 13), size)


# ---- a sign for each class, white, 64 x 64 -----------------------------------------------------------------------------------------------------------
def sign(name, draw_it):
    k = Image.new("L", (64 * S, 64 * S), 0)
    draw_it(ImageDraw.Draw(k), k)
    done("class_" + name, flat(64), k, 64)


def P(d, *v, fill=255):
    d.polygon([(v[i] * S, v[i + 1] * S) for i in range(0, len(v), 2)], fill=fill)


def L(d, *v, w=5, fill=255):
    pts = [(v[i] * S, v[i + 1] * S) for i in range(0, len(v), 2)]
    d.line(pts, fill=fill, width=int(w * S), joint="curve")
    for x, y in (pts[0], pts[-1]):
        d.ellipse((x - w * S / 2, y - w * S / 2, x + w * S / 2, y + w * S / 2), fill=fill)


def O(d, x, y, r, r2=None, fill=255):
    d.ellipse(((x - r) * S, (y - (r2 or r)) * S, (x + r) * S, (y + (r2 or r)) * S), fill=fill)


def warrior(d, k):  # two crossed swords
    for f in (1, -1):
        X = lambda x: 32 + f * (x - 32)
        P(d, X(12), 6, X(20), 8, X(44), 38, X(39), 43, X(11), 16)
        L(d, X(35), 47, X(48), 34, w=4.5)
        L(d, X(44), 43, X(54), 54, w=6)


def paladin(d, k):  # a hammer
    P(d, 12, 10, 52, 10, 56, 16, 56, 24, 52, 30, 12, 30, 8, 24, 8, 16)
    P(d, 28, 30, 36, 30, 36, 58, 28, 58)


def hunter(d, k):  # bow and arrow
    d.arc((-6 * S, 4 * S, 46 * S, 60 * S), -78, 78, fill=255, width=6 * S)
    L(d, 25, 6, 25, 58, w=2.5)
    L(d, 8, 32, 54, 32, w=4)
    P(d, 50, 23, 62, 32, 50, 41)


def rogue(d, k):  # a dagger
    P(d, 32, 3, 39, 12, 37, 40, 27, 40, 25, 12)
    P(d, 16, 39, 48, 39, 48, 45, 16, 45)
    P(d, 28.5, 45, 35.5, 45, 35.5, 56, 28.5, 56)
    O(d, 32, 58, 5)


def priest(d, k):  # a cross with rays
    P(d, 27.5, 5, 36.5, 5, 36.5, 59, 27.5, 59)
    P(d, 13, 18, 51, 18, 51, 27, 13, 27)
    for f in (1, -1):
        L(d, 32 + f * 11, 34, 32 + f * 19, 42, w=3.5)
        L(d, 32 + f * 11, 11, 32 + f * 16, 6, w=3.5)


def shaman(d, k):  # lightning
    P(d, 38, 3, 13, 36, 28, 36, 22, 61, 51, 25, 35, 25)


def mage(d, k):  # a crystal of ice
    import math
    for i in range(6):
        a = math.pi / 3 * i + math.pi / 6
        at = lambda r, t=0: (32 + r * math.cos(a + t), 32 + r * math.sin(a + t))
        L(d, 32, 32, *at(27), w=4.5)
        for t in (-0.42, 0.42):
            L(d, *at(14), *at(23, t), w=3.5)


def warlock(d, k):  # a flame with an eye
    P(d, 33, 2, 44, 17, 52, 34, 49, 48, 40, 58, 32, 60, 24, 58, 15, 48, 12, 35, 19, 23, 23, 31, 29, 19)
    P(d, 18, 42, 32, 33, 46, 42, 32, 51, fill=0)
    O(d, 32, 42, 5)


def druid(d, k):  # a paw
    O(d, 32, 43, 15, 12.5)
    for x, y in ((12, 29), (24, 15), (40, 15), (52, 29)):
        O(d, x, y, 6.2, 8)


for own in (warrior, paladin, hunter, rogue, priest, shaman, mage, warlock, druid):
    sign(own.__name__, own)
