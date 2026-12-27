"""Writes KaelUI_Fishing/Catches.lua from the loot files of the EG Link dataset (CC BY 4.0, https://github.com/JIVESCORP/eg-link-output-wowf).

python -I tools/fish/make_catches.py <folder with the builds' loot.json files>
"""
import collections
import json
import pathlib
import sys

HEAD = """-- What was caught where: for each map how many catches were seen, and how often each thing was among them.
-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
-- Changed: only the fishing catches, added up over all builds. Written by tools/fish/make_catches.py.
local _, F = ...

F.CATCHES = {
"""

windows, drops = collections.Counter(), collections.defaultdict(collections.Counter)
for path in sorted(pathlib.Path(sys.argv[1]).glob("*.json")):
    sources = json.loads(path.read_text(encoding="utf8")).get("sources", {})
    for key, source in sources.items():
        if key.startswith("fishing:"):
            place = int(key.split("|")[0].split(":")[1])
            windows[place] += source["windows"]
            for item, one in source["items"].items():
                drops[place][int(item)] += one["drops"]
lines = []
for place in sorted(windows):
    items = ", ".join(f"[{item}] = {count}" for item, count in sorted(drops[place].items(), key=lambda x: (-x[1], x[0])))
    lines.append(f"\t[{place}] = {{ seen = {windows[place]}, items = {{ {items} }} }},\n")
out = pathlib.Path(__file__).resolve().parents[2] / "KaelUI_Fishing" / "Catches.lua"
out.write_bytes((HEAD + "".join(lines) + "}\n").encode())
print(len(lines), "maps,", sum(windows.values()), "catches")
