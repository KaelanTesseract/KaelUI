"""Writes KaelUI_Tooltips/SkinList.lua: the creatures that can be skinned.

python -I tools/skins/make_skins.py <folder with loot.json, creature_details.enUS.json of every build of the EG Link dataset (CC BY 4.0)>
"""
import collections
import json
import pathlib
import sys

SKINNING = {"8613", "8617", "8618", "10768"}  # (the spell of each rank)
BEAST, DRAGONKIN = 1, 2
HEAD = """-- The creatures that can be skinned: those players were seen skinning, and beasts and dragonkin that look the same.
-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
-- Changed: only which creatures were skinned, all builds together. Written by tools/skins/make_skins.py.
local _, M = ...

M.SKINS = {}
for id in ([[
"""
root = pathlib.Path(sys.argv[1])
seen = set()
for path in root.glob("*_loot.json"):
    for key in json.loads(path.read_text(encoding="utf8"))["sources"]:
        parts = key.split("|")
        if parts[0].startswith("npc:") and any(p.startswith("spell:") and p[6:] in SKINNING for p in parts):
            seen.add(int(parts[0][4:]))
known = {}
for path in root.glob("*details.enUS.json"):
    for block in json.loads(path.read_text(encoding="utf8")).values():
        if isinstance(block, dict):
            known.update({int(k): v for k, v in block.items() if k.isdigit() and isinstance(v, dict) and "displays" in v})
looks = collections.defaultdict(set)
for n, own in known.items():
    for d in own["displays"]:
        looks[d["displayId"]].add(n)
same = set()
for n in seen & known.keys():
    for d in known[n]["displays"]:
        same |= {m for m in looks[d["displayId"]] if known[m].get("type") in (BEAST, DRAGONKIN) and known[m].get("type") == known[n].get("type")}
every, lines, line = sorted(seen | same), [], ""
for n in every:
    if len(line) + len(str(n)) > 150:
        lines.append(line.rstrip())
        line = ""
    line += f"{n} "
lines.append(line.rstrip())
path = pathlib.Path(__file__).resolve().parents[2] / "KaelUI_Tooltips" / "SkinList.lua"
path.write_bytes((HEAD + "\n".join(lines) + '\n]]):gmatch("%d+") do M.SKINS[tonumber(id)] = true end\n').encode())
print(len(seen), "seen,", len(every), "in all")
