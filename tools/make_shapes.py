"""Draws media/ui/*.tga: white shapes on transparent ground, coloured in the game. Needs Pillow."""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "media" / "ui"
S = 8  # drawn larger, then scaled down: smooth edges


def save(name, w, h, draw):
    mask = Image.new("L", (w * S, h * S), 0)
    draw(ImageDraw.Draw(mask))
    img = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    img.putalpha(mask.resize((w, h), Image.LANCZOS))
    img.save(OUT / f"{name}.tga", compression=None)


def box(*v):
    return tuple(x * S for x in v)


def rounded(size, radius):
    return lambda d: d.rounded_rectangle(box(0, 0, size, size - 1 / S), radius * S, fill=255)


def lines(d, *segments, width=4.5):
    for x1, y1, x2, y2 in segments:
        d.line(box(x1, y1, x2, y2), fill=255, width=int(width * S))
        for x, y in ((x1, y1), (x2, y2)):
            r = width / 2
            d.ellipse(box(x - r, y - r, x + r, y + r), fill=255)


def addons(d):
    for x in (10, 36):
        for y in (10, 36):
            d.rounded_rectangle(box(x, y, x + 18, y + 18), 4 * S, outline=255, width=int(4.5 * S))


def characters(d):
    d.ellipse(box(21, 8, 43, 30), outline=255, width=int(4.5 * S))
    d.arc(box(9, 37, 55, 83), 180, 360, fill=255, width=int(4.5 * S))
    lines(d, (11.2, 56, 52.8, 56))


def general(d):
    lines(d, (9, 20, 55, 20), (9, 44, 55, 44))
    for x, y in ((42, 20), (22, 44)):
        d.ellipse(box(x - 9, y - 9, x + 9, y + 9), fill=0)
        d.ellipse(box(x - 7, y - 7, x + 7, y + 7), outline=255, width=int(4.5 * S))


def bubble(d):
    d.rounded_rectangle(box(6, 10, 58, 46), 11 * S, outline=255, width=int(5 * S))
    d.polygon(box(17, 43, 17, 59, 33, 43), fill=255)
    for x in (21, 32, 43):
        d.ellipse(box(x - 3.2, 28 - 3.2, x + 3.2, 28 + 3.2), fill=255)


def speaker(d):
    d.polygon(box(6, 23, 17, 23, 32, 10, 32, 54, 17, 41, 6, 41), fill=255)
    for r in (12, 22):
        d.arc(box(34 - r, 32 - r, 34 + r, 32 + r), -48, 48, fill=255, width=int(5 * S))


def haze(size=256, soft=120):
    """A dark patch with soft edges, for the chat."""
    img = Image.new("RGBA", (size, size))
    def edge(v):
        return min(1, min(v, size - 1 - v) / soft)
    for y in range(size):
        for x in range(size):
            far = ((1 - edge(x)) ** 2 + (1 - edge(y)) ** 2) ** 0.5
            t = max(0, 1 - far)
            img.putpixel((x, y), (255, 255, 255, round(255 * t * t * (3 - 2 * t))))
    img.save(OUT / "haze.tga", compression=None)


def haze_corner(size=256):
    """The chat's haze out of the lower left corner: dark there, gone at the opposite edges."""
    img = Image.new("RGBA", (size, size))
    for y in range(size):
        for x in range(size):
            r = min(1, ((x / (size - 1)) ** 2 + ((size - 1 - y) / (size - 1)) ** 2) ** 0.5)
            a = 1 - r / 0.45 * 0.12 if r < 0.45 else 0.88 * (1 - (r - 0.45) / 0.55)
            img.putpixel((x, y), (255, 255, 255, round(255 * a)))
    img.save(OUT / "haze_corner.tga", compression=None)


def ring(d):
    d.rounded_rectangle(box(0, 0, 64 - 1 / S, 64 - 1 / S), 9 * S, outline=255, width=int(3 * S))


def slot(d):
    d.rounded_rectangle(box(1, 1, 63, 63), 8 * S, fill=255)


def oval(d, x, y, r, r2=None, width=4.5):
    d.ellipse(box(x - r, y - (r2 or r), x + r, y + (r2 or r)), outline=255, width=int(width * S))


def frame(d, x1, y1, x2, y2, radius=4):
    d.rounded_rectangle(box(x1, y1, x2, y2), radius * S, outline=255, width=int(4.5 * S))


def path(d, *points):
    lines(d, *((*a, *b) for a, b in zip(points, points[1:])))


MENU = {
    "character": lambda d: characters(d),
    "profession": lambda d: (path(d, (12, 52), (36, 28)), path(d, (26, 14), (50, 38)), path(d, (32, 8), (56, 32)), path(d, (26, 14), (32, 8)), path(d, (50, 38), (56, 32))),
    "spellbook": lambda d: (frame(d, 11, 9, 53, 55), path(d, (22, 11), (22, 53)), path(d, (32, 23), (43, 23))),
    "talent": lambda d: (path(d, (32, 12), (32, 32), (15, 50)), path(d, (32, 32), (49, 50)), *[d.ellipse(box(x - 6, y - 6, x + 6, y + 6), fill=255) for x, y in ((32, 12), (15, 50), (49, 50))]),
    "legacy": lambda d: path(d, (32, 8), (39, 25), (57, 26), (43, 38), (48, 56), (32, 46), (16, 56), (21, 38), (7, 26), (25, 25), (32, 8)),
    "quest": lambda d: (lines(d, (32, 10, 32, 38), width=7), d.ellipse(box(27, 47, 37, 57), fill=255)),
    "housing": lambda d: (path(d, (8, 32), (32, 10), (56, 32)), path(d, (15, 28), (15, 54), (49, 54), (49, 28))),
    "guild": lambda d: path(d, (15, 9), (49, 9), (49, 55), (32, 43), (15, 55), (15, 9)),
    "group": lambda d: (oval(d, 32, 32, 23), path(d, (32, 9), (32, 20)), path(d, (32, 44), (32, 55)), path(d, (9, 32), (20, 32)), path(d, (44, 32), (55, 32))),
    "collections": lambda d: (frame(d, 9, 24, 55, 54), path(d, (15, 15), (49, 15)), path(d, (26, 39), (38, 39))),
    "journal": lambda d: (path(d, (32, 16), (32, 54), (9, 48), (9, 10), (32, 16), (55, 10), (55, 48), (32, 54))),
    "help": lambda d: (d.arc(box(19, 9, 45, 35), 170, 90, fill=255, width=int(5 * S)), path(d, (32, 33), (32, 41)), d.ellipse(box(28, 49, 36, 57), fill=255)),
    "store": lambda d: (path(d, (6, 12), (15, 12), (22, 40), (48, 40), (54, 20), (17, 20)), d.ellipse(box(21, 47, 30, 56), fill=255), d.ellipse(box(41, 47, 50, 56), fill=255)),
    "menu": lambda d: lines(d, (10, 16, 54, 16), (10, 32, 54, 32), (10, 48, 54, 48)),
    "bag": lambda d: (frame(d, 10, 22, 54, 56, 7), d.arc(box(21, 7, 43, 37), 180, 360, fill=255, width=int(4.5 * S))),
}


def bars(d):
    for x in (6, 24, 42):
        for y in (14, 34):
            d.rounded_rectangle(box(x, y, x + 15, y + 15), 3 * S, outline=255, width=int(4 * S))


OUT.mkdir(parents=True, exist_ok=True)
haze()
haze_corner()
def map_shade(size=256, radius=10):
    mask = Image.new("L", (size * 4,) * 2, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), radius * 4, fill=255)
    mask = mask.resize((size, size), Image.LANCZOS)
    white = Image.new("L", (size, size), 255)
    Image.merge("RGBA", (white, white, white, mask)).save(OUT / "map_mask.tga", compression=None)
    fall = Image.new("L", (1, size))
    for y in range(size):
        part = max(0, (y / (size - 1) - 0.74) / 0.26)
        rim = max(0, 0.45 * (1 - y / (size * 0.2)))
        fall.putpixel((0, y), round(255 * max(part ** 0.8, rim)))
    alpha = ImageChops.multiply(mask, fall.resize((size, size)))
    Image.merge("RGBA", (white, white, white, alpha)).save(OUT / "map_shade.tga", compression=None)


def haze_side(size=128):
    def ease(v):
        v = max(0, min(v, 1))
        return v * v * (3 - 2 * v)
    alpha = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            u, v = x / (size - 1), y / (size - 1)
            alpha.putpixel((x, y), round(255 * ease(u / 0.6) * ease(v / 0.12) * ease((1 - v) / 0.16)))
    white = Image.new("L", (size, size), 255)
    Image.merge("RGBA", (white, white, white, alpha)).save(OUT / "haze_side.tga", compression=None)


map_shade()
haze_side()
save("tab_chat", 64, 64, lambda d: [d.rounded_rectangle(box(9, 13, 55, 43), 9 * S, outline=255, width=int(5 * S)), d.polygon(box(18, 41, 32, 41, 18, 55), fill=255)])
save("tab_meter", 64, 64, lambda d: [d.rounded_rectangle(box(x, top, x + 9, 52), 3 * S, fill=255) for x, top in ((12, 32), (27, 12), (42, 22))])
save("tab_plates", 64, 64, lambda d: [d.rounded_rectangle(box(9, 34, 55, 45), 4 * S, fill=255), d.rounded_rectangle(box(9, 20, 37, 26), 3 * S, fill=255)])
# A soft light around a bag slot of 48 in a picture of 64.
glow = Image.new("L", (64 * S, 64 * S), 0)
ImageDraw.Draw(glow).rounded_rectangle(box(7, 7, 57, 57), 7 * S, outline=255, width=3 * S)
glow = ImageChops.lighter(glow.filter(ImageFilter.GaussianBlur(2.6 * S)).point(lambda v: min(255, v * 2)), glow.filter(ImageFilter.GaussianBlur(0.5 * S)).point(lambda v: v * 7 // 10))
picture = Image.new("RGBA", (64, 64), (255, 255, 255, 0))
picture.putalpha(glow.resize((64, 64), Image.LANCZOS))
picture.save(OUT / "bag_glow.tga", compression=None)
def shield(d):
    edge = [(32, 7), (54, 15), (54, 32), (50, 43), (42, 52), (32, 58), (22, 52), (14, 43), (10, 32), (10, 15), (32, 7)]
    lines(d, *[(*a, *b) for a, b in zip(edge, edge[1:])], width=5)


save("map_gear", 64, 64, shield)
save("map_pet", 64, 64, lambda d: [d.ellipse(box(*b), fill=255) for b in ((19, 31, 45, 55), (7, 23, 18, 37), (19, 9, 30, 25), (34, 9, 45, 25), (46, 23, 57, 37))])
save("map_toy", 64, 64, lambda d: [lines(d, (32, 7, 32, 18), width=6), d.rounded_rectangle(box(7, 19, 57, 31), 6 * S, fill=255), d.polygon(box(12, 35, 52, 35, 34, 58, 30, 58), fill=255)])
save("map_book", 64, 64, lambda d: [lines(d, (32, 17, 32, 53), width=5), lines(d, (32, 17, 22, 12), (22, 12, 7, 12), (7, 12, 7, 47), (7, 47, 22, 47), (22, 47, 32, 53), (32, 17, 42, 12), (42, 12, 57, 12), (57, 12, 57, 47), (57, 47, 42, 47), (42, 47, 32, 53), width=5)])
save("map_fish", 64, 64, lambda d: [d.ellipse(box(31, 5, 45, 19), outline=255, width=int(5 * S)), lines(d, (38, 18, 38, 42), width=6), d.arc(box(12, 28, 41, 57), 0, 180, fill=255, width=int(6 * S)), lines(d, (15, 42, 15, 32), width=6), lines(d, (15, 31, 25, 39), width=5)])
save("map_rare", 64, 64, lambda d: [d.polygon(box(32, 5, 40, 24, 59, 32, 40, 40, 32, 59, 24, 40, 5, 32, 24, 24), fill=255)])
save("map_layer", 64, 64, lambda d: [d.polygon(box(32, 7, 58, 21, 32, 35, 6, 21), fill=255), lines(d, (7, 32, 32, 45), (32, 45, 57, 32), (7, 43, 32, 56), (32, 56, 57, 43), width=5)])
save("map_mount", 64, 64, lambda d: [d.arc(box(11, 8, 53, 50), 128, 412, fill=255, width=int(6 * S)), lines(d, (18, 44, 12, 56), (46, 44, 52, 56), width=6)])
save("map_friends", 64, 64, characters)
save("map_gold", 64, 64, lambda d: [d.ellipse(box(6, 20, 42, 56), outline=255, width=int(5 * S)), d.arc(box(22, 8, 58, 44), 195, 75, fill=255, width=int(5 * S))])
save("tab_qol", 64, 64, lambda d: [d.polygon(box(*[v for i in range(8) for v in (cx + (r if i % 2 == 0 else r * 0.34) * __import__("math").sin(i * 0.7853982), cy - (r if i % 2 == 0 else r * 0.34) * __import__("math").cos(i * 0.7853982))]), fill=255) for cx, cy, r in ((26, 36, 23), (50, 14, 11))])
save("tab_restock", 64, 64, lambda d: [d.rounded_rectangle(box(10, 30, 54, 56), 6 * S, outline=255, width=int(5 * S)), lines(d, (32, 6, 32, 42), (22, 32, 32, 43), (42, 32, 32, 43), width=5)])


# ---- flights: soft pictures, and things in the air ----
def soft(name, size, value):
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    img.putalpha(Image.frombytes("L", (size, size), bytes(max(0, min(255, round(255 * value((x + 0.5) / size * 2 - 1, (y + 0.5) / size * 2 - 1)))) for y in range(size) for x in range(size))))
    img.save(OUT / f"{name}.tga", compression=None)


def fall(x):
    x = max(0, min(1, x))
    return x * x * (3 - 2 * x)


soft("glow", 128, lambda x, y: fall(1 - (x * x + y * y) ** 0.5) ** 1.8)
soft("vignette", 256, lambda x, y: fall(((x * x + y * y) ** 0.5 - 0.42) / 0.95))
soft("soft_edge", 256, lambda x, y: fall((1 - abs(x)) / 0.28) * fall((1 - abs(y)) / 0.3))
puffs = [(-0.4, 0.05, 0.75), (-0.12, -0.14, 0.8), (0.22, -0.05, 0.8), (0.45, 0.1, 0.65), (0.05, 0.16, 0.85)]


def puff(x, y):
    rest = 1
    for cx, cy, r in puffs:
        rest *= 1 - 0.42 * fall(1 - (((x - cx) ** 2 + ((y - cy) * 1.4) ** 2) ** 0.5) / r)
    return (1 - rest) * fall((1 - (x * x + y * y) ** 0.5) / 0.6)


soft("cloud", 256, puff)


def curve(*points):  # (a point, then pairs: where it bends, where it goes)
    out, start = [], points[0]
    for i in range(1, len(points), 2):
        bend, end = points[i], points[i + 1]
        for n in range(13):
            t = n / 12
            out.append(tuple(((1 - t) ** 2 * a + 2 * (1 - t) * t * b + t * t * c) * S for a, b, c in zip(start, bend, end)))
        start = end
    return out


def bird(up):  # (flying to the right; up: where the wings are, from 1 to -1)
    def draw(d):
        d.polygon(curve((112, 63), (92, 54), (72, 58), (52, 58), (30, 66), (22, 68), (14, 76), (52, 78), (112, 63)), fill=255)
        d.polygon(curve((112, 63), (121, 62), (122, 68), (114, 66), (106, 66)), fill=255)
        for root, tip, k in (((84, 60), (34, 64 - 52 * up), 1), ((80, 62), (52, 64 - 58 * up), 0.8)):
            d.polygon(curve(root, (78, 62 - 46 * up * k), tip, (52, 62 - 24 * up * k), (56, 64), (70, 68), root), fill=255)
    return draw


for i, up in enumerate((1, 0.45, -0.2, -0.75)):
    save(f"bird_{i + 1}", 128, 128, bird(up))
save("feather", 128, 128, lambda d: (d.polygon(curve((22, 66), (58, 36), (110, 58), (66, 88), (22, 66)), fill=255), lines(d, (8, 70, 40, 64), width=2.5)))
save("ring", 64, 64, lambda d: d.ellipse(box(4, 4, 60, 60), outline=255, width=int(6 * S)))
save("radar_disc", 256, 256, lambda d: d.ellipse(box(1, 1, 255, 255), fill=255))
save("radar_ring", 256, 256, lambda d: d.ellipse(box(1, 1, 255, 255), outline=255, width=int(2.6 * S)))
save("radar_me", 64, 64, lambda d: d.polygon(box(32, 5, 54, 57, 32, 46, 10, 57), fill=255))
save("wedge", 64, 64, lambda d: d.polygon(box(32, 8, 58, 54, 6, 54), fill=255))
save("tick", 64, 64, lambda d: lines(d, (12, 34, 26, 48), (26, 48, 52, 18), width=9))
save("tab_flight", 64, 64, lambda d: [lines(d, (8, 52, 56, 52), width=4.5), d.polygon(box(6, 30, 16, 28, 24, 33, 38, 27, 22, 12, 30, 10, 50, 22, 58, 19, 60, 24, 54, 29, 22, 42, 12, 40), fill=255)])
save("tab_bags", 64, 64, lambda d: [d.rounded_rectangle(box(12, 24, 52, 54), 8 * S, outline=255, width=int(5 * S)), d.arc(box(21, 9, 43, 39), 180, 360, fill=255, width=int(5 * S)), lines(d, (25, 37, 39, 37), width=5)])
save("tab_windows", 64, 64, lambda d: [d.rounded_rectangle(box(9, 12, 55, 52), 7 * S, outline=255, width=int(5 * S)), lines(d, (12, 25, 52, 25), width=5)])
save("bag_groups", 64, 64, lambda d: [d.rounded_rectangle(box(x, y, x + 12, y + 12), 3 * S, fill=255) for x, y in ((8, 16), (24, 16), (40, 16), (8, 44), (24, 44))] + [d.rounded_rectangle(box(8, y, 34, y + 4), 2 * S, fill=255) for y in (7, 35)])
save("bag_bags", 64, 64, lambda d: [d.rounded_rectangle(box(x, y, x + 22, y + 18), 5 * S, outline=255, width=int(4.5 * S)) or d.arc(box(x + 5, y - 7, x + 17, y + 9), 180, 360, fill=255, width=int(4 * S)) for x in (7, 35) for y in (12, 40)])
save("bag_all", 64, 64, lambda d: [d.rounded_rectangle(box(x, y, x + 12, y + 12), 3 * S, fill=255) for x in (8, 26, 44) for y in (8, 26, 44)])
save("bag_sort", 64, 64, lambda d: lines(d, (20, 10, 20, 54), (20, 54, 10, 43), (20, 54, 30, 43), (44, 54, 44, 10), (44, 10, 34, 21), (44, 10, 54, 21), width=5))
save("bag_bank", 64, 64, lambda d: [d.polygon(box(32, 6, 58, 22, 6, 22), fill=255)] + [d.rounded_rectangle(box(x, 27, x + 6, 46), 1 * S, fill=255) for x in (12, 29, 46)] + [d.rounded_rectangle(box(6, 50, 58, 57), 2 * S, fill=255)])
save("bag_dust", 64, 64, lambda d: [d.polygon(box(cx, cy - r, cx + r * 0.24, cy - r * 0.24, cx + r, cy, cx + r * 0.24, cy + r * 0.24, cx, cy + r, cx - r * 0.24, cy + r * 0.24, cx - r, cy, cx - r * 0.24, cy - r * 0.24), fill=255) for cx, cy, r in ((26, 36, 22), (49, 15, 11), (52, 50, 7))])
save("bag_key", 64, 64, lambda d: [d.ellipse(box(8, 20, 32, 44), outline=255, width=int(5.5 * S)), lines(d, (32, 32, 56, 32), (54, 32, 54, 43), (44, 32, 44, 41), width=5.5)])
save("blank", 8, 8, lambda d: None)
save("map_addons", 64, 64, lambda d: [d.rounded_rectangle(box(x, y, x + 17, y + 17), 4 * S, outline=255, width=int(4.5 * S)) for x in (12, 35) for y in (12, 35)])
for name in ("map_mail", "tab_mail"):
    save(name, 64, 64, lambda d: lines(d, (10, 17, 54, 17), (54, 17, 54, 47), (54, 47, 10, 47), (10, 47, 10, 17), (10, 18, 32, 36), (32, 36, 54, 18)))
save("map_track", 64, 64, lambda d: (d.ellipse(box(12, 12, 42, 42), outline=255, width=int(4.5 * S)), lines(d, (39, 39, 53, 53), width=6)))
save("map_calendar", 64, 64, lambda d: lines(d, (12, 16, 52, 16), (52, 16, 52, 52), (52, 52, 12, 52), (12, 52, 12, 16), (12, 27, 52, 27), (22, 10, 22, 17), (42, 10, 42, 17)))
save("arrow", 64, 64, lambda d: lines(d, (14, 24, 32, 42), (32, 42, 50, 24), width=6))
save("slot_ring", 64, 64, ring)
save("slot_mask", 64, 64, slot)
save("tab_bars", 64, 64, bars)
for name, draw in MENU.items():
    save("menu_" + name, 64, 64, draw)
save("chat_down", 64, 64, lambda d: lines(d, (14, 14, 32, 32), (32, 32, 50, 14), (14, 50, 50, 50), width=6))
save("chat_menu", 64, 64, bubble)
save("chat_voice", 64, 64, speaker)
save("card", 64, 64, rounded(64, 14))
save("card_soft", 64, 64, rounded(64, 6))
save("card_square", 64, 64, rounded(64, 0))
save("button_soft", 32, 32, rounded(32, 4))
save("button_square", 32, 32, rounded(32, 0))
save("tip_flat", 32, 32, rounded(32, 3))


def tip_haze(size=128, soft=40): # (a dark patch whose edge fades out; soft is its corner in Widgets.lua)
    def fall(v):
        v = min(1, max(0, v / soft))
        return v * v * (3 - 2 * v)
    alpha = Image.new("L", (size, size))
    alpha.putdata([int(255 * fall(min(x, size - 1 - x)) * fall(min(y, size - 1 - y))) for y in range(size) for x in range(size)])
    white = Image.new("L", (size, size), 255)
    Image.merge("RGBA", (white, white, white, alpha)).save(OUT / "tip_haze.tga", compression=None)


tip_haze()
save("tab_remind", 64, 64, lambda d: [d.pieslice(box(16, 10, 48, 42), 180, 360, fill=255), d.rectangle(box(16, 26, 48, 42), fill=255), d.rounded_rectangle(box(9, 41, 55, 48), 3 * S, fill=255), d.pieslice(box(26, 44, 38, 57), 0, 180, fill=255)])
save("tab_look", 64, 64, lambda d: [d.ellipse(box(9, 9, 55, 55), outline=255, width=int(5 * S)), d.pieslice(box(9, 9, 55, 55), 90, 270, fill=255)])
save("tab_profiles", 64, 64, lambda d: [d.rounded_rectangle(box(9, 20, 44, 55), 6 * S, outline=255, width=int(5 * S)), lines(d, (22, 11, 50, 11), (53, 14, 53, 42), width=5)])


def bar(name, light):
    img = Image.new("RGBA", (32, 32))
    for y in range(32):
        v = round(255 * light(y / 31))
        for x in range(32):
            img.putpixel((x, y), (v, v, v, 255))
    img.save(OUT / f"{name}.tga", compression=None)


bar("bar_soft", lambda y: 1 - 0.32 * y)
bar("bar_gloss", lambda y: 1 - 0.1 * y if y < 0.5 else 0.72 + 0.12 * (y - 0.5) * 2)
save("tab_auras", 64, 64, lambda d: [d.rounded_rectangle(box(9, 12, 29, 32), 4 * S, fill=255), d.rounded_rectangle(box(35, 12, 55, 32), 4 * S, fill=255), lines(d, (11, 41, 27, 41), (37, 41, 46, 41), width=5)])
save("button", 32, 32, rounded(32, 8))
save("pill", 64, 32, lambda d: d.rounded_rectangle(box(0, 0, 64 - 1 / S, 32 - 1 / S), 16 * S, fill=255))
save("dot", 32, 32, lambda d: d.ellipse(box(0, 0, 32 - 1 / S, 32 - 1 / S), fill=255))
def moon(d):
    d.ellipse(box(8, 8, 56, 56), fill=255)
    d.ellipse(box(23, 1, 65, 43), fill=0)


def swords(d):
    for m in (lambda x: x, lambda x: 64 - x):
        lines(d, (m(8), 8, m(54), 54), width=7)
        lines(d, (m(33), 53, m(53), 33), width=7)


save("state_rest", 64, 64, moon)
save("state_fight", 64, 64, swords)
save("role_tank", 64, 64, lambda d: d.polygon(box(32, 5, 56, 13, 54, 34, 45, 49, 32, 59, 19, 49, 10, 34, 8, 13), fill=255))
save("star", 64, 64, lambda d: d.polygon(box(*[v for i in range(10) for v in (32 + (28 if i % 2 == 0 else 12) * __import__("math").sin(i * 0.6283185), 34 - (28 if i % 2 == 0 else 12) * __import__("math").cos(i * 0.6283185))]), fill=255))
save("role_damage", 64, 64, lambda d: [lines(d, (54, 10, 24, 40), width=9), lines(d, (14, 32, 32, 50), (20, 44, 9, 55), width=7)])
save("role_healer", 64, 64, lambda d: [d.rounded_rectangle(box(23, 7, 41, 57), 4 * S, fill=255), d.rounded_rectangle(box(7, 23, 57, 41), 4 * S, fill=255)])
def mouse(d):
    d.rounded_rectangle(box(15, 6, 49, 58), 17 * S, fill=255)
    d.rounded_rectangle(box(20, 11, 44, 53), 12 * S, fill=0)
    d.rounded_rectangle(box(29, 17, 35, 29), 3 * S, fill=255)


save("tab_clicks", 64, 64, mouse)
save("tab_supplies", 64, 64, lambda d: [lines(d, (24, 9, 40, 9), (27, 9, 27, 25), (37, 9, 37, 25), (27, 25, 12, 50), (37, 25, 52, 50), (12, 54, 52, 54), width=5), d.polygon(box(21, 38, 43, 38, 51, 52, 13, 52), fill=255)])
save("tab_group", 64, 64, lambda d: [d.rounded_rectangle(box(x, y, x + 20, y + 14), 3 * S, fill=255) for x in (10, 34) for y in (9, 26, 43)])
save("tab_addons", 64, 64, addons)
save("tab_characters", 64, 64, characters)
save("tab_general", 64, 64, general)
save("close", 64, 64, lambda d: lines(d, (19, 19, 45, 45), (45, 19, 19, 45)))
save("tab_procs", 64, 64, lambda d: [d.ellipse(box(26, 12, 38, 24), fill=255), d.rounded_rectangle(box(23, 28, 41, 52), 8 * S, fill=255), d.arc(box(6, 8, 58, 60), 120, 240, fill=255, width=int(5 * S)), d.arc(box(6, 8, 58, 60), -60, 60, fill=255, width=int(5 * S))])
save("tab_skins", 64, 64, lambda d: [d.rounded_rectangle(box(7, 7, 43, 39), 6 * S, outline=255, width=int(5 * S)), d.rounded_rectangle(box(23, 25, 57, 57), 6 * S, fill=255)])


def eye(d):
    from math import pi, sin
    upper = [(5 + 54 * i / 40, 32 - 17 * sin(pi * i / 40)) for i in range(41)]
    edge = upper + [(x, 64 - y) for x, y in reversed(upper)]
    lines(d, *[(*a, *b) for a, b in zip(edge, edge[1:])], width=5)
    d.ellipse(box(23, 23, 41, 41), fill=255)


save("map_eye", 64, 64, eye)
save("quest_open", 64, 64, lambda d: d.ellipse(box(14, 14, 50, 50), outline=255, width=int(5 * S)))
save("quest_on", 64, 64, lambda d: [d.ellipse(box(14, 14, 50, 50), outline=255, width=int(5 * S)), d.ellipse(box(25, 25, 39, 39), fill=255)])
save("quest_done", 64, 64, lambda d: lines(d, (13, 34, 26, 47), (26, 47, 51, 19), width=7))


# ---- the aura around the character (KaelUI_Procs) ----------------------------------------------------------------------
def field(name, w, h, value):
    """Like soft, but not only square: value(x, y) for -1 to 1 both ways."""
    img = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    img.putalpha(Image.frombytes("L", (w, h), bytes(max(0, min(255, round(255 * value((x + 0.5) / w * 2 - 1, (y + 0.5) / h * 2 - 1)))) for y in range(h) for x in range(w))))
    img.save(OUT / f"{name}.tga", compression=None)


def bell(x, wide):
    from math import exp
    return exp(-(x / wide) ** 2)


def halo(x, y):  # an empty middle, bright at its edge, fading outwards
    r = (x * x + y * y) ** 0.5
    glow = bell(r - 0.62, 0.07 if r < 0.62 else 0.17)
    return (glow * 0.8 + bell(r - 0.62, 0.02) * 0.2) * fall((1 - r) / 0.2)


def ring_glow(x, y):
    r = (x * x + y * y) ** 0.5
    return (bell(r - 0.8, 0.018) * 0.85 + bell(r - 0.8, 0.09) * 0.35) * fall((1 - r) / 0.08)


def runes(x, y):  # two fine circles, between them marks as on a dial
    from math import atan2, pi
    r, turn = (x * x + y * y) ** 0.5, atan2(y, x) / (2 * pi)
    v = bell(r - 0.9, 0.012) + bell(r - 0.7, 0.008) * 0.8 + bell(r - 0.8, 0.16) * 0.12
    small, big = abs((turn * 48) % 1 - 0.5) / 48 * 2 * pi * r, abs((turn * 8) % 1 - 0.5) / 8 * 2 * pi * r
    if 0.7 < r < 0.77:
        v += bell(small, 0.008) * 0.7
    v += bell(max(0, big + abs(r - 0.8) - 0.045), 0.012)  # a diamond
    return min(1, v) * fall((1 - r) / 0.05)


def arc(x, y):  # the left one of two; thick in its middle, thin at both ends
    from math import atan2, pi
    px, py = (x - 1.35) / 2, y
    r, a = (px * px + py * py) ** 0.5, atan2(py, -px)
    ends = fall(1 - abs(a) / 1.05)
    off = r - 0.93
    body = bell(off, 0.012 + 0.035 * ends) + bell(off if off > 0 else off * 1.6, 0.13) * 0.4 + bell(off + 0.11, 0.008 + 0.012 * ends) * 0.5
    return body * ends ** 0.8 * fall((1 - abs(x)) / 0.12)


def wisp(x, y):  # a flame: broad below, its tip swings to the side
    from math import sin
    up = (1 - y) / 2
    middle = 0.32 * sin(up * 4.2) * up
    wide = 0.42 * (1 - up) ** 0.75 * fall(up / 0.16) + 0.015
    return (bell(x - middle, wide) * 0.75 + bell(x - middle, wide * 0.35) * 0.25) * fall((1 - up) / 0.35) * fall(up / 0.4) * fall((1 - abs(x)) / 0.2)




# ---- the totem radar ----------------------------------------------------------------------------------------------------
def bent(*points):  # like curve, with two bends: a point, then triples (bend, bend, where it goes)
    out, start = [], points[0]
    for i in range(1, len(points), 3):
        a, b, end = points[i:i + 3]
        for n in range(17):
            t = n / 16
            out.append(tuple(((1 - t) ** 3 * p + 3 * (1 - t) ** 2 * t * q + 3 * (1 - t) * t * t * u + t ** 3 * v) * S for p, q, u, v in zip(start, a, b, end)))
        start = end
    return out


def wind(d):
    lines(d, (10, 25, 40, 25), (10, 37, 46, 37), (10, 49, 30, 49), width=5)
    for x, y, r, a, b in ((40, 17, 8, 180, 90), (46, 45, 8, 270, 180)):
        d.arc(box(x - r - 2.5, y - r - 2.5, x + r + 2.5, y + r + 2.5), a, b + (360 if b < a else 0), fill=255, width=int(5 * S))


save("totem_fire", 64, 64, lambda d: (d.polygon(bent((33, 6), (36, 19), (52, 26), (52, 41), (52, 52), (43, 59), (32, 59), (21, 59), (12, 52), (12, 41), (12, 32), (18, 28), (21, 20),
    (23, 26), (26, 29), (29, 29), (27, 20), (28, 12), (33, 6)), fill=255)))
save("totem_earth", 64, 64, lambda d: d.polygon(box(5, 52, 24, 16, 33, 32, 41, 21, 59, 52), fill=255))
save("totem_water", 64, 64, lambda d: d.polygon(bent((32, 5), (42, 21), (51, 30), (51, 41), (51, 52), (43, 60), (32, 60), (21, 60), (13, 52), (13, 41), (13, 30), (22, 21), (32, 5)), fill=255))
save("totem_air", 64, 64, wind)
save("radar_rhomb", 64, 64, lambda d: d.polygon(box(32, 3, 61, 32, 32, 61, 3, 32), fill=255))
save("radar_rhomb_line", 64, 64, lambda d: lines(d, (32, 4, 60, 32), (60, 32, 32, 60), (32, 60, 4, 32), (4, 32, 32, 4), width=3.6))
save("radar_piece", 64, 64, lambda d: d.rectangle(box(2, 19, 62, 45), fill=255))


def around(x, y):  # clockwise from above, 0 to 2 pi; how far from the middle
    from math import atan2, pi
    return atan2(x, -y) % (2 * pi), (x * x + y * y) ** 0.5


def marks(x, y):  # a compass card: a mark every five degrees, longer every thirty, longest at the four winds
    from math import pi, sin
    a, r = around(x, y)
    step = pi / 36
    n = round(a / step) % 72
    long, strong = (0.09, 1) if n % 18 == 0 else (0.06, 0.6) if n % 6 == 0 else (0.032, 0.32)
    off = abs(sin(a - n * step)) * r
    return strong * fall((0.0105 - off) / 0.008) * fall((r - 0.985 + long) / 0.01) * fall((0.99 - r) / 0.01)


def dashes(x, y):
    from math import pi
    a, r = around(x, y)
    part = a / (2 * pi) * 60 % 1
    return fall(1.5 - abs(r - 0.982) / 0.009) * fall((0.27 - abs(part - 0.5)) / 0.06 + 0.5)


def sweep(x, y):  # the beam, and what it leaves behind it
    from math import pi, sin
    a, r = around(x, y)
    behind = (2 * pi - a) % (2 * pi)
    trail = max(0, 1 - behind / (pi / 2)) ** 1.6 * 0.42
    beam = fall(1.4 - abs(sin(a)) * r / 0.007) * 0.9 if y < 0 else 0
    return max(trail, beam) * fall((0.99 - r) / 0.012)


def scale(x, y):  # two rings and a cross
    r = (x * x + y * y) ** 0.5
    ring = max(fall(1.4 - abs(r - at) / 0.0075) for at in (1 / 3, 2 / 3))
    cross = max(fall(1.4 - abs(v) / 0.006) for v in (x, y)) * 0.6
    return max(ring, cross) * fall((0.99 - r) / 0.012)


def round_field(name, value):
    field(name, 256, 256, lambda x, y: value((x * x + y * y) ** 0.5))


field("radar_marks", 512, 512, marks)
field("radar_dash", 512, 512, dashes)
field("radar_sweep", 512, 512, sweep)
field("radar_scale", 512, 512, scale)
round_field("radar_glass", lambda r: (0.62 + 0.28 * fall((r - 0.35) / 0.65)) * fall((0.992 - r) / 0.012))
round_field("radar_area", lambda r: (0.2 + 0.8 * fall((r - 0.45) / 0.55) ** 1.5) * fall((0.992 - r) / 0.012))
round_field("radar_pool", lambda r: (0.35 + 0.65 * fall(1 - r / 0.8)) * fall((1 - r) / 0.1))
round_field("radar_shadow", lambda r: fall((1 - r) / 0.72))
