"""Writes KaelUI_QoL/BossLooks.lua: which look (display) the boss of each encounter has. From the creature and encounter files of the EG Link
dataset (CC BY 4.0, https://github.com/JIVESCORP/eg-link-output-wowf) and the game's table DungeonEncounter (CSV from wago.tools).

python -I tools/bosses/make_looks.py <folder with *creature_details*.json and *encounters.json> <DungeonEncounter.csv>
"""
import collections
import csv
import json
import pathlib
import sys

HEAD = """-- The look (display) of the boss of each encounter. In dungeons and raids the game keeps from addons who a boss is.
-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
-- Changed: only the bosses' looks, matched with the game's encounters. Written by tools/bosses/make_looks.py.
local _, Q = ...

"""
folder = pathlib.Path(sys.argv[1])
known, fought = {}, collections.defaultdict(collections.Counter)
for path in sorted(folder.glob("*creature_details*.json")):  # (the newest build has the last word)
    known.update(json.loads(path.read_text(encoding="utf8"))["creatures"])
for path in sorted(folder.glob("*encounters.json")):
    for fight, it in json.loads(path.read_text(encoding="utf8"))["encounters"].items():
        for npc in it.get("bosses") or ():
            fought[fight][str(npc)] += 1
named = collections.defaultdict(list)
for npc, it in known.items():
    if it.get("name") and it.get("displays"):
        named[it["name"].lower()].append(npc)
RANK = {3: 3, 1: 2, 2: 1}  # (a boss before an elite before a rare one)
looks = {}
with open(sys.argv[2], encoding="utf8", newline="") as table:
    for row in csv.DictReader(table):
        fight, same = row["ID"], named.get(row["Name_lang"].lower(), [])
        seen = [n for n, _ in fought[fight].most_common() if n in known and known[n].get("displays")]
        pick = [n for n in seen if n in same] or sorted(same, key=lambda n: -RANK.get(known[n]["classification"], 0)) or seen
        if pick:
            looks[int(fight)] = max(known[pick[0]]["displays"], key=lambda d: d["probability"])["displayId"]
path = pathlib.Path(__file__).resolve().parents[2] / "KaelUI_QoL" / "BossLooks.lua"
path.write_bytes((HEAD + "Q.BOSS_LOOKS = {\n" + "".join(f"\t[{i}] = {looks[i]},\n" for i in sorted(looks)) + "}\n").encode())
print(len(looks), "bosses")
