"""Writes KaelUI_QoL/RareList.lua from the creature files of the EG Link dataset (CC BY 4.0, https://github.com/JIVESCORP/eg-link-output-wowf)
and the game's table of maps (UiMapAssignment as CSV from wago.tools).

python -I tools/rares/make_rares.py <folder with the builds' *creature_details*.json, *creatures.json and *loot.json> <UiMapAssignment.csv>
"""
import collections
import csv
import json
import pathlib
import sys

HEAD = """-- The rares: { name, look (display), elite, places as { map, x, y } in percent }; and which map shows which area.
-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
-- Changed: only the rares, their most common look, and their places from all builds, thinned out. Written by tools/rares/make_rares.py.
local _, Q = ...

"""
RARE_ELITE, RARE, NEAR = 2, 4, 4  # (NEAR: percent of the map; closer places count as one)

folder = pathlib.Path(sys.argv[1])
rares, places = {}, collections.defaultdict(list)


def load(path):
    return json.loads(path.read_text(encoding="utf8"))


def note(npc, found):
    for p in found or ():
        if p.get("uiMap") and "mapX" in p:
            spot = (p["uiMap"], round(p["mapX"] * 100, 1), round(p["mapY"] * 100, 1))
            if all(s[0] != spot[0] or (s[1] - spot[1]) ** 2 + (s[2] - spot[2]) ** 2 > NEAR**2 for s in places[npc]):
                places[npc].append(spot)


for path in sorted(folder.glob("*creature_details*.json")):  # (the newest build has the last word)
    for npc, it in load(path)["creatures"].items():
        rares[npc] = it
rares = {npc: it for npc, it in rares.items() if it["classification"] in (RARE_ELITE, RARE) and it.get("displays") and "DNT" not in it["name"]}
for path in sorted(folder.glob("*creatures.json")):
    for npc, it in load(path)["creatures"].items():
        if npc in rares:
            note(npc, it.get("positions"))
for path in sorted(folder.glob("*loot.json")):
    for key, it in load(path)["sources"].items():
        kind, _, npc = key.split("|")[0].partition(":")
        if kind == "npc" and npc in rares:
            note(npc, it.get("positions"))

out = [HEAD, "Q.RARES = {\n"]
for npc in sorted(rares, key=int):
    it = rares[npc]
    look = max(it["displays"], key=lambda d: d["probability"])["displayId"]
    spots = ", ".join("{ %d, %g, %g }" % s for s in sorted(places[npc]))
    out.append("\t[%s] = { %s, %d, %s%s },\n" % (npc, json.dumps(it["name"], ensure_ascii=False), look, "true" if it["classification"] == RARE_ELITE else "false", f", {{ {spots} }}" if spots else ""))
out.append("}\n\nQ.AREAS = {")
with open(sys.argv[2], encoding="utf8", newline="") as table:
    areas = {int(r["AreaID"]): int(r["UiMapID"]) for r in csv.DictReader(table) if r["AreaID"] != "0"}
out.append("".join(f" [{a}] = {m}," for a, m in sorted(areas.items())) + " }\n")
path = pathlib.Path(__file__).resolve().parents[2] / "KaelUI_QoL" / "RareList.lua"
path.write_bytes("".join(out).encode())
print(len(rares), "rares,", sum(1 for n in rares if places[n]), "with places,", len(areas), "areas")
