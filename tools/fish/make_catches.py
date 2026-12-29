"""Writes KaelUI_Fishing/Catches.lua from the loot files of the EG Link dataset (CC BY 4.0, https://github.com/JIVESCORP/eg-link-output-wowf).

python -I tools/fish/make_catches.py <folder with the builds' loot.json files>
"""
import collections
import json
import pathlib
import sys

HEAD = """-- What was caught where: for each map how many catches were seen, and how often each thing was among them;
-- and the places on each map where somebody caught something, as keys of Spots.lua.
-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
-- Changed: only the fishing catches, added up over all builds, places close together as one. Written by tools/fish/make_catches.py.
local _, F = ...

F.CATCHES = {
"""

NEAR, TALL = 0.012, 1.5  # (as in Spots.lua)
places = collections.defaultdict(list)
windows, drops = collections.Counter(), collections.defaultdict(collections.Counter)
for path in sorted(pathlib.Path(sys.argv[1]).glob("*.json")):
    sources = json.loads(path.read_text(encoding="utf8")).get("sources", {})
    for key, source in sources.items():
        if key.startswith("fishing:"):
            place = int(key.split("|")[0].split(":")[1])
            windows[place] += source["windows"]
            for item, one in source["items"].items():
                drops[place][int(item)] += one["drops"]
            for p in source.get("positions") or ():
                if p.get("uiMap") == place and 0 < p["mapX"] < 1 and 0 < p["mapY"] < 1:
                    x, y = p["mapX"], p["mapY"]
                    if all((a - x) ** 2 + ((b - y) / TALL) ** 2 > NEAR**2 for a, b in places[place]):
                        places[place].append((x, y))
lines = []
for place in sorted(windows):
    items = ", ".join(f"[{item}] = {count}" for item, count in sorted(drops[place].items(), key=lambda x: (-x[1], x[0])))
    lines.append(f"\t[{place}] = {{ seen = {windows[place]}, items = {{ {items} }} }},\n")
out = pathlib.Path(__file__).resolve().parents[2] / "KaelUI_Fishing" / "Catches.lua"
spots = []
for place in sorted(places):
    keys = sorted(int(x * 1000 + 0.5) * 1001 + int(y * 1000 + 0.5) for x, y in places[place])
    spots.append(f"\t[{place}] = {{ {', '.join(map(str, keys))} }},\n")
out.write_bytes((HEAD + "".join(lines) + "}\n\nF.PLACES = {\n" + "".join(spots) + "}\n").encode())
print(len(lines), "maps,", sum(windows.values()), "catches,", sum(map(len, places.values())), "places")
