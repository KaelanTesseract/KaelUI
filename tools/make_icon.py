"""The addon's symbol, media/icon.tga: python tools/make_icon.py [1-5]. With a folder instead: all five as PNG there."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

S, N = 4, 256 * 4  # (drawn four times as large)
DARK, EDGE, LIGHT, GREY = (15, 16, 18), (58, 62, 68), (242, 240, 234), (140, 148, 158)
BLUE, LILAC = (76, 141, 255), (180, 140, 240)


def p(*v):
    return [tuple(x * S for x in v[i:i + 2]) for i in range(0, len(v), 2)]


def ground():
    """A dark tile with round corners, a little lighter at the top, with a fine edge."""
    img = Image.new("RGBA", (N, N))
    shade = Image.linear_gradient("L").resize((N, N))
    tile = Image.composite(Image.new("RGB", (N, N), DARK), Image.new("RGB", (N, N), (44, 47, 52)), shade)
    mask = Image.new("L", (N, N))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, N - 1, N - 1), 52 * S, fill=255)
    img.paste(tile, mask=mask)
    ImageDraw.Draw(img).rounded_rectangle((2 * S, 2 * S, N - 1 - 2 * S, N - 1 - 2 * S), 50 * S, outline=EDGE, width=5 * S)
    return img, ImageDraw.Draw(img)


def bar(d, x1, y1, x2, y2, color, w):
    d.line(p(x1, y1, x2, y2), fill=color, width=w * S)
    for x, y in ((x1, y1), (x2, y2)):
        d.ellipse([(x - w / 2) * S, (y - w / 2) * S, (x + w / 2) * S, (y + w / 2) * S], fill=color)


def plain():  # a clear K
    img, d = ground()
    d.polygon(p(62, 52, 98, 52, 98, 204, 62, 204), fill=LIGHT)
    d.polygon(p(108, 128, 160, 52, 204, 52, 152, 128), fill=LIGHT)
    d.polygon(p(108, 128, 152, 128, 204, 204, 160, 204), fill=GREY)
    return img


def bars():  # a K of the displays' bars
    img, d = ground()
    bar(d, 74, 62, 74, 194, LIGHT, 28)
    bar(d, 116, 122, 182, 62, BLUE, 28)
    bar(d, 116, 134, 182, 194, LILAC, 28)
    return img


def bolt():  # a K whose arms are lightning
    img, d = ground()
    d.polygon(p(56, 50, 90, 50, 90, 206, 56, 206), fill=LIGHT)
    d.polygon(p(190, 40, 106, 134, 146, 134, 122, 216, 208, 112, 164, 112), fill=BLUE)
    return img


def screen():  # a small interface: map, bars, chat
    img, d = ground()
    r = lambda x, y, X, Y, c, q=6: d.rounded_rectangle([x * S, y * S, X * S, Y * S], q * S, fill=c)
    r(152, 48, 208, 104, LIGHT, 10)
    r(48, 60, 124, 76, LIGHT)
    r(48, 88, 104, 100, BLUE)
    r(48, 148, 92, 208, GREY, 10)
    for i in range(3):
        for j in range(2):
            r(108 + i * 36, 148 + j * 34, 134 + i * 36, 174 + j * 34, LIGHT if (i + j) % 2 == 0 else GREY, 7)
    return img


def seal():  # a hexagon with a K cut out
    img, d = ground()
    d.polygon(p(128, 26, 216, 77, 216, 179, 128, 230, 40, 179, 40, 77), fill=LIGHT)
    d.polygon(p(88, 74, 112, 74, 112, 182, 88, 182), fill=(26, 28, 31))
    d.polygon(p(118, 128, 150, 74, 180, 74, 148, 128), fill=(26, 28, 31))
    d.polygon(p(118, 128, 148, 128, 180, 182, 150, 182), fill=BLUE)
    return img


ALL = [plain, bars, bolt, screen, seal]


def small(img, size):
    return img.resize((size, size), Image.LANCZOS)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "1"
    if what.isdigit():
        small(ALL[int(what) - 1](), 64).save(Path(__file__).resolve().parent.parent / "media" / "icon.tga", compression=None)
    else:
        for i, draw in enumerate(ALL, 1):
            small(draw(), 256).save(Path(what) / f"{i}.png")
