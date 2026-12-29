-- The waters: the skill each zone asks for, what bites there (as others saw it, and as this account caught it), and the log of the catches.
local _, F = ...
local K = KaelUI

-- { from this skill on one can cast, from this on nothing gets away, its maps }
local TIERS = {
	{ 1, 25, { 1453, 1455, 1457, 1454, 1456, 1458, 1426, 1429, 1438, 1411, 1412, 1420, 2521, 1439, 1432, 1421, 1413, 1436 } },
	{ 51, 150, { 1440, 1431, 1424, 1433, 1442, 1437 } },
	{ 126, 225, { 1416, 1417, 1443, 1445, 2548, 1434, 1435, 1441 } },
	{ 201, 300, { 1447, 1444, 1448, 1450, 1446, 1425, 1449, 1422 } },
	{ 326, 425, { 1428, 1430, 1423, 2482, 1451, 1452 } },
}
local SAME = { [2665] = 2521 } -- (a second map of the same place)

F.zones = {} -- map -> { map, least, sure }
F.order = {}
for _, tier in ipairs(TIERS) do
	for _, map in ipairs(tier[3]) do
		F.zones[map] = { map = map, least = tier[1], sure = tier[2] }
		F.order[#F.order + 1] = F.zones[map]
	end
end

function F.ZoneName(map)
	local info = C_Map.GetMapInfo(map)
	return info and info.name or ""
end

-- The zone someone stands in, also from a map of a part of it. Nothing in a dungeon.
function F.Here()
	local map = C_Map.GetBestMapForUnit("player")
	for _ = 1, 5 do
		if not map then return end
		map = SAME[map] or map
		if F.zones[map] then return map end
		local info = C_Map.GetMapInfo(map)
		if not info then return end
		if info.mapType == Enum.UIMapType.Zone then return map end
		map = info.parentMapID ~= 0 and info.parentMapID or nil
	end
end

-- ---- the skill --------------------------------------------------------------------------------------------------------------
-- The profession has two spells of the same name: one casts, the other opens its window. So by number, the highest rank first.
local CASTS = { 18248, 7732, 7731, 7620 }
local casts = {}
for _, id in ipairs(CASTS) do casts[id] = true end
F.CASTS = casts
local function CastSpell(count, offset)
	for i = 1, count do
		local spell = C_SpellBook.GetSpellBookItemInfo(offset + i, Enum.SpellBookSpellBank.Player)
		if spell and casts[spell.spellID] then return spell.spellID end
	end
	for _, id in ipairs(CASTS) do if C_SpellBook.IsSpellKnown(id) then return id end end
	return CASTS[#CASTS]
end

-- { rank, most, all: with pole, lure and food, name: of the skill, spell: what casts }, or nothing for one who never learned it.
function F.Skill()
	local _, _, _, index = GetProfessions()
	if not index then return end
	local name, _, rank, most, count, offset, _, more = GetProfessionInfo(index)
	return { rank = rank, most = most, all = rank + (more or 0), name = name, spell = CastSpell(count or 0, offset or 0) }
end

-- "none": can't even cast; "some": now and then nothing; "all": every cast brings something.
function F.Fits(zone, skill)
	return skill < zone.least and "none" or skill < zone.sure and "some" or "all"
end

-- The zones worth going to: castable, and none below the best one where nothing gets away.
function F.Best(skill)
	local floor, good = 0, {}
	for _, zone in ipairs(F.order) do if zone.sure <= skill then floor = math.max(floor, zone.sure) end end
	for _, zone in ipairs(F.order) do good[zone.map] = skill >= zone.least and zone.sure >= floor end
	return good
end

-- ---- the log ----------------------------------------------------------------------------------------------------------------
-- For the whole account: map -> { casts, seen, items = { id = catches } }
function F.Log(map, new)
	local log = K:GetShared("FishLog")
	if new and not log[map] then log[map] = { casts = 0, seen = 0, items = {} } end
	return log[map]
end

-- What bites there: { id, count, share, own }, the most frequent first; how many catches this rests on, how many of them are own ones,
-- and how many guild and group told of.
function F.Catches(map)
	local others, own, theirs = F.CATCHES[map], F.Log(map), F.TheirCatches(map)
	local all = (others and others.seen or 0) + (own and own.seen or 0) + theirs.seen
	local counts, list = {}, {}
	for _, source in pairs({ others or false, own or false, theirs }) do
		for id, count in pairs(source and source.items or {}) do counts[id] = (counts[id] or 0) + count end
	end
	for id, count in pairs(counts) do list[#list + 1] = { id = id, count = count, share = count / math.max(1, all), own = own and own.items[id] or 0 } end
	table.sort(list, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		return a.id < b.id
	end)
	return list, all, own and own.seen or 0, theirs.seen
end

-- A thing's name; asked for where the game doesn't know it yet (it comes with ITEM_DATA_LOAD_RESULT).
local asked = {}
function F.ItemName(id)
	local name = C_Item.GetItemNameByID(id)
	if not name and not asked[id] then
		asked[id] = true
		C_Item.RequestLoadItemDataByID(id)
	end
	return name or "…"
end

-- ---- what it brings --------------------------------------------------------------------------------------------------------------
local CUT = 0.95 -- (what the auction house leaves of a sale)

-- What one of it brings: copper, and when an auction showed it (nil: that is what a vendor pays). Nothing where neither is known.
function F.WorthOf(id)
	local price, when
	if K.AuctionPrice then price, when = K:AuctionPrice(id) end
	local vendor = select(11, C_Item.GetItemInfo(id)) or 0
	if price and price * CUT > vendor then return price, when end
	if vendor > 0 then return vendor end
end

-- What a catch brings there on average, after the auction house's cut; and on how many catches that rests.
function F.WaterWorth(map)
	local list, all = F.Catches(map)
	local worth = 0
	for _, one in ipairs(list) do
		local price, when = F.WorthOf(one.id)
		worth = worth + (price or 0) * (when and CUT or 1) * one.share
	end
	return worth, all
end
