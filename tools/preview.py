"""Draws tools/preview.lua's output: python tools/preview.py <list> <background> <picture>"""
import os
import sys
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont
# (stand-ins for the game's own letters: KAELUI_LOCALE as for preview.lua)
SCRIPT = {"ruRU": "arial.ttf", "koKR": "malgun.ttf", "zhCN": "msyh.ttc", "zhTW": "msjh.ttc"}.get(os.environ.get("KAELUI_LOCALE"))
FACES = {"x": "BarlowCondensed-ExtraLight.ttf", "l": "BarlowCondensed-Light.ttf", "r": "BarlowCondensed-Regular.ttf"}

ROOT = Path(__file__).resolve().parent.parent
src, background, target = sys.argv[1:]
im = Image.open(background).convert("RGB").resize((1920, 1080))


def shape(name, w, h):
    path = ROOT / "media/ui" / f"{name}.tga"
    m = Image.open(path if path.exists() else ROOT / "media" / f"{name}.tga").convert("RGBA").split()[3]
    c = {"card": 16, "card_steel": 16, "card_plate": 16, "card_stars": 16, "card_sky": 16, "card_ink": 16, "card_inked": 16, "card_glass": 16, "card_glassed": 16, "button_ink": 10, "button_glass": 10, "card_deco": 16, "card_decos": 16, "card_comic": 16, "button_deco": 10, "card_neon": 16, "card_neons": 16, "card_pixel": 16, "card_pixels": 16, "card_plan": 16, "button_pixel": 10, "button_plan": 10, "button": 10, "button_steel": 10, "tip_flat": 5, "tip_haze": 40}.get(name)
    if not c:
        return m.resize((w, h), Image.LANCZOS)
    out, s = Image.new("L", (w, h), 255), m.size[0]
    e = min(c, w // 2, h // 2)
    for x, sx, dx, tx in ((0, 0, e, c), (e, c, w - 2 * e, s - 2 * c), (w - e, s - c, e, c)):
        for y, sy, dy, ty in ((0, 0, e, c), (e, c, h - 2 * e, s - 2 * c), (h - e, s - c, e, c)):
            if dx > 0 and dy > 0:
                out.paste(m.crop((sx, sy, sx + tx, sy + ty)).resize((dx, dy), Image.LANCZOS), (x, y))
    return out


def coloured(name, w, h):
    """A picture with colours of its own (the design "Steel and seal"), its edges kept."""
    pic = Image.open(ROOT / "media/ui" / f"{name}.tga").convert("RGBA")
    c = {"steel_edge": 16, "steel_rim": 26, "steel_head": 14, "steel_button": 9, "steel_lit": 9, "steel_well": 6, "steel_slot": 8,
         "stars_edge": 22, "stars_rim": 30, "stars_button": 12, "stars_lit": 12, "stars_well": 12, "stars_slot": 9, "stars_line": 9, "glass_button": 5, "glass_well": 5,
         "deco_rim": 22, "deco_edge": 16, "deco_button": 6, "deco_lit": 6, "deco_well": 4, "comic_rim": 30, "comic_rim_tint": 30, "comic_edge": 20, "comic_edge_tint": 20,
         "comic_button": 8, "comic_lit": 8, "comic_well": 7,
         "neon_rim": 74, "neon_rim_tint": 74, "neon_edge": 32, "neon_edge_tint": 32, "neon_button": 9, "neon_lit": 18, "neon_well": 9, "pixel_rim": 24, "pixel_edge": 18,
         "pixel_button": 9, "pixel_lit": 9, "pixel_well": 9, "plan_rim": 30, "plan_edge": 20, "plan_button": 4, "plan_well": 4}.get(name)
    if name == "plan_grid" or name.startswith("pixel_head") or name == "pixel_dither":  # (repeated; the bar keeps its top and foot)
        out = Image.new("RGBA", (w, h))
        if name.startswith("pixel_head"):
            tall = Image.new("RGBA", (48, h))
            tall.paste(pic.crop((0, 12, 48, 36)).resize((48, h), Image.NEAREST), (0, 0))
            tall.paste(pic.crop((0, 0, 48, 12)), (0, 0))
            tall.paste(pic.crop((0, 36, 48, 48)), (0, h - 12))
            pic = tall
        for x in range(0, w, pic.width):
            for y in range(0, h, pic.height):
                out.paste(pic, (x, y))
        return out
    if name == "deco_rays":  # (a part of it: one of its points is two of ours)
        return pic.crop((7, 7, 7 + w // 2, 7 + h // 2)).resize((w, h), Image.LANCZOS)
    tiled = {"ink_rim": 48, "ink_edge": 32, "glass_rim": 40, "glass_rim_tint": 40, "glass_edge": 24, "glass_edge_tint": 24}.get(name)
    if tiled:
        out, n, m = Image.new("RGBA", (w, h)), pic.width, min(tiled, w // 2, h // 2)
        p = n - 2 * tiled
        for at in range(m, w - m, p):
            long = min(p, w - m - at)
            out.paste(pic.crop((tiled, 0, tiled + long, m)), (at, 0))
            out.paste(pic.crop((tiled, n - m, tiled + long, n)), (at, h - m))
        for at in range(m, h - m, p):
            long = min(p, h - m - at)
            out.paste(pic.crop((0, tiled, m, tiled + long)), (0, at))
            out.paste(pic.crop((n - m, tiled, n, tiled + long)), (w - m, at))
        for x, sx in ((0, 0), (w - m, n - m)):
            for y, sy in ((0, 0), (h - m, n - m)):
                out.paste(pic.crop((sx, sy, sx + m, sy + m)), (x, y))
        return out
    if name in ("glass_head", "glass_head_tint"):
        out = Image.new("RGBA", (w, h))
        for x in range(0, w, 512):
            out.paste(pic, (x, 0))
        return out
    if name == "stars_dust":  # (repeated)
        out = Image.new("RGBA", (w, h))
        for x in range(0, w, 512):
            for y in range(0, h, 512):
                out.paste(pic, (x, y))
        return out
    if not c:
        return pic.resize((w, h), Image.LANCZOS)
    out, (sw, sh) = Image.new("RGBA", (w, h)), pic.size
    e = min(c, w // 2, h // 2)
    for x, sx, dx, tx in ((0, 0, e, c), (e, c, w - 2 * e, sw - 2 * c), (w - e, sw - c, e, c)):
        for y, sy, dy, ty in ((0, 0, e, c), (e, c, h - 2 * e, sh - 2 * c), (h - e, sh - c, e, c)):
            if dx > 0 and dy > 0:
                out.paste(pic.crop((sx, sy, sx + tx, sy + ty)).resize((dx, dy), Image.LANCZOS if (dx, dy) != (tx, ty) else Image.NEAREST), (x, y))
    return out


camps = 0
for line in open(src, encoding="utf8"):
    kind, l, t, r, b, what, color, text = line.rstrip("\n").split("\t")
    l, t, r, b = (round(float(v)) for v in (l, t, r, b))
    col = [float(v) for v in (color or "1,1,1").split(",")] + [1]
    rgb, a = tuple(int(v * 255) for v in col[:3]), col[3]
    if kind == "line":
        x0, y0, x1, y1 = (float(v) for v in line.split("\t")[1:5])
        m = Image.new("L", im.size, 0)
        ImageDraw.Draw(m).line((x0, y0, x1, y1), fill=int(255 * a), width=max(1, round(float(what))))
        im.paste(rgb, (0, 0), m)
        continue
    if kind == "shade":
        w, h, a2 = max(1, r - l), max(1, b - t), float(text.split(",")[3])
        m = Image.linear_gradient("L") if what == "VERTICAL" else Image.linear_gradient("L").rotate(90)
        near, far = (a2, a) if what == "VERTICAL" else (a, a2)
        im.paste(rgb, (l, t), m.resize((w, h)).point(lambda v: int(255 * (near + (far - near) * v / 255))))
        continue
    if kind == "tile":
        ml, mt, mr, mb = (round(float(v)) for v in text.split(","))
        full = Image.new("L", im.size, 0)
        full.paste(shape("soft_edge", mr - ml, mb - mt), (ml, mt))
        part = Image.new("L", im.size, 0)
        part.paste(int(255 * a), (l, t, r, b))
        shade = 1 if (int(what) + int(what) // 4) % 2 else 0.85
        im.paste(tuple(int(v * shade) for v in rgb), (0, 0), ImageChops.multiply(full, part))
        continue
    if kind == "tex" and (what == "figure" or what.startswith("away_")): # (pictures with colours of their own)
        w, h = max(1, r - l), max(1, b - t)
        if what == "figure" and w > 1500: # (the camp: tools can't draw the game's models, a picture made of them stands for each)
            n = {k: v for k, v in enumerate(("trees", "props", None, "fire"))}[camps]
            camps += 1
            pic = Image.open(background.replace("meter/bgfull", "casc/r_" + n)).convert("RGBA") if n else None
            if n:
                im.paste(pic, (0, 0), pic)
                continue
            pic = Image.open(background.replace("bgfull", "../afk/hero")).convert("RGBA")
            pic = pic.resize((round(pic.width * 608 / pic.height), 608), Image.LANCZOS)
            im.paste(pic, (1131 - pic.width // 2, 952 - 608), pic)
            continue
        if what == "figure": # (a stand-in for the character, as large as the scene would show it)
            tall = round(h / 1.5)
            pic = Image.open(background.replace("bgfull", "../afk/hero")).convert("RGBA")
            pic = pic.resize((round(pic.width * tall / pic.height), tall), Image.LANCZOS)
            im.paste(pic, ((l + r - pic.width) // 2, b - round(tall * 0.12) - tall), pic)
            continue
        pic = Image.open(ROOT / "media/ui" / f"{what}.tga").convert("RGBA").resize((w, h), Image.LANCZOS)
        pic = Image.merge("RGBA", [band.point(lambda v, k=k: int(v * k)) for band, k in zip(pic.split(), (*col[:3], a))])
        if what == "away_light": # (light is added to what is there)
            whole = Image.new("RGB", im.size)
            whole.paste(pic.convert("RGB").point(lambda v: int(v * a)), (l, t))
            im = ImageChops.add(im, whole)
            continue
        im.paste(pic, (l, t), pic)
        continue
    if kind == "tex" and (what.startswith(("steel_", "stars_", "sky_", "ink_", "glass_", "deco_", "comic_", "neon_", "pixel_", "plan_")) or what.startswith("jib")):
        w, h = max(1, r - l), max(1, b - t)
        if what.startswith("jib"):  # (another addon's class sign: a picture of it in the scratch folder)
            _, own, x1, y1, x2, y2 = what.split(":")
            pic = Image.open(Path(background).parent.parent / "noble" / f"jib_{own}.png")
            pic = pic.crop(tuple(int(float(v) * pic.width) for v in (x1, y1, x2, y2))).resize((w, h), Image.LANCZOS)
        else:
            pic = coloured(what, w, h)
        cr, cg, cb, ca = pic.split()
        cr, cg, cb = (band.point(lambda v, k=k: v * k // 255) for band, k in zip((cr, cg, cb), rgb))
        im.paste(Image.merge("RGB", (cr, cg, cb)), (l, t), ca.point(lambda v: int(v * a)))
    elif kind == "tex":
        w, h = max(1, r - l), max(1, b - t)
        if what == "grad":
            m, rgb = Image.linear_gradient("L").rotate(90).resize((w, h)), (0x0F, 0x10, 0x12)
            a = 0.94
        else:
            m = shape(what, w, h) if what and what not in ("WHITE8X8", "RaidTargetingIcons") else Image.new("L", (w, h), 255)
        if text.startswith("round"): # (cut to a circle)
            ml, mt, mr, mb = (float(v) for v in text[5:].split(","))
            cut = Image.new("L", (w, h), 0)
            ImageDraw.Draw(cut).ellipse((ml - l, mt - t, mr - l, mb - t), fill=255)
            m = ImageChops.multiply(m.convert("L"), cut)
        elif text:
            m = m.rotate(float(text) * 57.2958, Image.BICUBIC)
        im.paste(rgb, (l, t), m.point(lambda v: int(v * a)))
    else:
        size = int("".join(c for c in what if c.isdigit()))
        f, d = ImageFont.truetype(SCRIPT or str(ROOT / "media/fonts" / next((n for k, n in FACES.items() if k in what), "BarlowCondensed-Medium.ttf")) if "f" not in what else str(Path(background).parent.parent / "noble/f615960.ttf"), size), ImageDraw.Draw(im)
        out = [""]
        for word in text.split(" "):
            if word == "\v": # (a line break)
                out.append("")
                continue
            trial = (out[-1] + " " + word).strip()
            if "W" in what and f.getlength(trial) > r - l:
                out.append(word)
            else:
                out[-1] = trial
        n = f.getlength(out[0])
        x = r - n if "R" in what else (l + r - n) / 2 if "C" in what else l
        if a < 1:
            under = im.getpixel((max(0, min(1919, (l + r) // 2)), max(0, min(1079, (t + b) // 2))))
            rgb = tuple(int(u + (v - u) * a) for u, v in zip(under, rgb))
        d.multiline_text((x, (t + b) / 2 if len(out) == 1 else t), "\n".join(out), rgb, f, anchor="lm" if len(out) == 1 else "la", spacing=3)
im.save(target)
