"""Writes KaelUI_Windows/PlanData.lua: every recipe a trainer teaches or a vendor sells for money, with what it takes, makes and costs.

python -I tools/crafts/make_recipes.py <folder>

The folder holds the game's own tables as db_<Table>.csv (wago.tools: ItemSparse, Item, ItemEffect, ItemXItemEffect, SkillLineAbility,
SpellReagents, SpellEffect, SpellCooldowns, SpellTotems) and, in eg/, the trainers.json, vendors.json and npcs.json of every build of the EG Link
dataset (CC BY 4.0, https://github.com/JIVESCORP/eg-link-output-wowf), each named <game>_<build>_<file>.
"""
import collections
import csv
import json
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
LINES = [171, 164, 333, 202, 165, 197, 185, 129]
SLOW = 600000  # (a recipe that has to rest longer is nothing to level with)
HEAD = """-- Every recipe a trainer teaches or a vendor sells for money: what it takes, makes and costs. For the plan in Plan.lua.
-- The recipes are the game's own numbers. Who teaches and sells what, and for how much: data from Efficient Games (https://efficient.games),
-- licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/); changed: only the professions, all builds together.
-- Written by tools/crafts/make_recipes.py.
local _, M = ...

function M.LoadPlanData()
	local D = {}
"""


def table(name):
    with open(root / f"db_{name}.csv", encoding="utf8", newline="") as file:
        return list(csv.DictReader(file))


def builds(name):
    paths = root.glob(f"eg/*_{name}.json")
    for path in sorted(paths, key=lambda p: (int(re.search(r"1\.60\.1\.(\d+)", p.name)[1]), p.name)):
        yield json.loads(path.read_text(encoding="utf8"))[name]


def fee(costs):  # (honored and better pay a tenth less)
    found = [round(cost / (1 if int(standing) <= 5 else 0.9)) for standing, cost in (costs or {}).items() if cost]
    return max(found) if found else None


items = {int(r["ID"]): r for r in table("ItemSparse")}
kinds = {int(r["ID"]): r for r in table("Item")}
reagents = {}
for r in table("SpellReagents"):
    reagents[int(r["SpellID"])] = [(int(r[f"Reagent_{i}"]), int(r[f"ReagentCount_{i}"])) for i in range(8) if int(r[f"Reagent_{i}"]) > 0]
slow = {int(r["SpellID"]) for r in table("SpellCooldowns") if max(int(r["RecoveryTime"]), int(r["CategoryRecoveryTime"])) > SLOW}
ability, every = {}, set()
for r in table("SkillLineAbility"):
    line, spell = int(r["SkillLine"]), int(r["Spell"])
    if line in LINES and reagents.get(spell):
        every.add(spell)
    if line in LINES and reagents.get(spell) and spell not in slow and int(r["TrivialSkillLineRankHigh"]) > 1:
        ability[spell] = (line, int(r["TrivialSkillLineRankLow"]), int(r["TrivialSkillLineRankHigh"]), int(r["AcquireMethod"]))
makes, triggers = {}, collections.defaultdict(set)
for r in table("SpellEffect"):
    spell = int(r["SpellID"])
    if r["Effect"] == "24" and spell in every:
        makes[spell] = (int(r["EffectItemType"]), max(1, round(float(r["EffectBasePointsF"]))))
    elif r["Effect"] == "36" and int(r["EffectTriggerSpell"]) in ability:
        triggers[spell].add(int(r["EffectTriggerSpell"]))
effects = {int(r["ID"]): int(r["SpellID"]) for r in table("ItemEffect")}
teaches = collections.defaultdict(set)
for r in table("ItemXItemEffect"):
    spell = effects.get(int(r["ItemEffectID"]))
    if spell in ability and kinds.get(int(r["ItemID"]), {}).get("ClassID") == "9":
        teaches[int(r["ItemID"])].add(spell)
    teaches[int(r["ItemID"])] |= triggers.get(spell, set())
tools = {}
of_kind = collections.defaultdict(list)
for i, r in items.items():
    if int(r["TotemCategoryID"]):
        of_kind[int(r["TotemCategoryID"])].append(i)
for r in table("SpellTotems"):
    spell, kind = int(r["SpellID"]), int(r["RequiredTotemCategoryID_0"])
    if spell in ability and (int(r["Totem_0"]) or of_kind.get(kind)):
        tools[spell] = int(r["Totem_0"]) or min(of_kind[kind])

people, sides = {}, collections.defaultdict(set)
for npcs in builds("npcs"):
    for n, own in npcs.items():
        side = own.get("side") or []
        sides[int(n)] |= set(side if isinstance(side, list) else [side])


def meet(n, own):
    place = next((p for p in own.get("positions") or () if p.get("uiMap") and 0 < p["mapX"] < 1), None)
    old = people.get(n)
    if place or not old:
        people[n] = (own["name"], place or old and old[1])


taught = collections.defaultdict(dict)  # spell -> { rank, fee, people }
for trainers in builds("trainers"):
    for n, own in trainers.items():
        meet(int(n), own)
        for s in own.get("services", {}).values():
            for spell in {s["spellId"]} | triggers.get(s["spellId"], set()):
                if spell in ability and s.get("skill") and not s.get("abilities"):  # (a specialist teaches only his own)
                    one = taught[spell]
                    one["rank"] = s.get("skillRank") or one.get("rank") or 1
                    one["fee"] = fee(s.get("costs")) or one.get("fee")
                    one.setdefault("people", set()).add(int(n))
sold = collections.defaultdict(dict)  # item -> { limited, people, price }
for vendors in builds("vendors"):
    for n, own in vendors.items():
        meet(int(n), own)
        for e in own.get("entries", {}).values():
            if e.get("itemId") and not e.get("costItems") and fee(e.get("costs")):
                one = sold[e["itemId"]]
                one.setdefault("free", set())
                one.setdefault("few", set())
                one["few" if e.get("limited") else "free"].add(int(n))
                one["price"] = fee(e["costs"]) / max(1, e.get("stack") or 1)

recipes, goods, wanted, met = collections.defaultdict(list), set(), set(), set()
papers = collections.defaultdict(list)
for item, spells in teaches.items():
    own = items.get(item)
    if item in sold and own and own.get("RequiredAbility", "0") == "0":
        for spell in spells:
            papers[spell].append(item)
for spell, (line, low, high, how) in sorted(ability.items()):
    ways, rank = [], None
    if spell in taught:
        one = taught[spell]
        ways.append(f't = {{ {one["fee"] or 0}, {", ".join(map(str, sorted(one["people"])))} }}')
        rank, met = one["rank"], met | one["people"]
    for item in papers.get(spell, [])[:1]:
        one = sold[item]
        who = one["free"] or one["few"]
        need = int(items[item]["MinFactionID"])
        ways.append(f'v = {{ {round(one["price"])}, {", ".join(map(str, sorted(who)))} }}, paper = {item}' + ("" if one["free"] else ", few = true") + (f', rep = {{ {need}, {int(items[item]["MinReputation"]) + 1} }}' if need else ""))
        at = int(items[item]["RequiredSkillRank"]) or 1
        rank, met = min(rank, at) if rank else at, met | who
        if spell in taught and at != taught[spell]["rank"]:
            ways.append(f"at = {at}")
    if not ways:
        if how not in (1, 2):
            continue
        rank = 1
    made, count = makes.get(spell, (0, 0))
    if made and made not in items:
        continue
    takes = [(i, n) for i, n in reagents[spell]]
    if any(i not in items for i, _ in takes):
        continue
    wanted |= {i for i, _ in takes} | ({tools[spell]} if spell in tools else set())
    if made:
        goods.add(made)
    text = f"{spell}, {taught[spell]['rank'] if spell in taught else rank}, {low}, {high}, {{ {', '.join(f'{i}, {n}' for i, n in takes)} }}, {made}, {count}"
    if spell in tools:
        ways.append(f"tool = {tools[spell]}")
    recipes[line].append((rank, spell, "\t\t{ " + ", ".join([text] + ways) + " },\n"))

out = [HEAD]
out.append("\t-- { spell, skill to learn it, yellow from, grey from, { reagent, count, ... }, makes, how many, t = { fee, trainers... }, v = { price, vendors... } }\n\tD.recipes = {\n")
for line in LINES:
    out.append(f"\t[{line}] = {{\n" + "".join(text for _, _, text in sorted(recipes[line])) + "\t},\n")
out.append("\t}\n\t-- what is made: { vendor pays, quality, item level, disenchants (2 weapon, 4 armor), bound }\n\tD.goods = {\n")
for i in sorted(goods):
    own, kind = items[i], int(kinds[i]["ClassID"])
    broken = kind if kind in (2, 4) and int(own["OverallQualityID"]) in (2, 3, 4) and not int(own["Flags_0"]) & 0x8000 else 0
    out.append(f'\t[{i}] = {{ {own["SellPrice"]}, {own["OverallQualityID"]}, {own["ItemLevel"]}, {broken}, {1 if own["Bonding"] == "1" else 0} }},\n')
out.append("\t}\n\t-- what vendors always have, for one\n\tD.sold = { ")
out.append(", ".join(f"[{i}] = {sold[i]['price']:.6g}" for i in sorted(wanted) if sold.get(i, {}).get("free")))
out.append(" }\n\t-- what other recipes make (found, or out of reach): { spell, how many, reagent, count, ... }\n\tD.made = {\n")
planned = {int(text.split("{ ")[1].split(",")[0]) for line in LINES for _, _, text in recipes[line]}
for spell in sorted(every - planned):
    made, count = makes.get(spell, (0, 0))
    if made in items and made not in goods and all(i in items for i, _ in reagents[spell]):
        goods.add(made)
        out.append(f"\t[{made}] = {{ {spell}, {count}, {', '.join(f'{i}, {n}' for i, n in reagents[spell])} }},\n")
out.append("\t}\n\tD.people = {\n")
for n in sorted(met):
    name, place = people[n]
    side = sides[n]
    word = {frozenset(["Alliance"]): '"A"', frozenset(["Horde"]): '"H"'}.get(frozenset(side), "false")
    spot = f', {place["uiMap"]}, {place["mapX"]:.3f}, {place["mapY"]:.3f}' if place else ""
    out.append(f"\t[{n}] = {{ {json.dumps(name, ensure_ascii=False)}, {word}{spot} }},\n")
out.append("\t}\n\treturn D\nend\n")
path = pathlib.Path(__file__).resolve().parents[2] / "KaelUI_Windows" / "PlanData.lua"
path.write_bytes("".join(out).encode())
print({line: len(recipes[line]) for line in LINES}, len(goods), "goods", len(met), "people", path.stat().st_size, "bytes")
