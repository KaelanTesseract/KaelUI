-- What a profession still lacks to its highest skill: the ranks and who teaches them, and what adds to the skill (worn things, enchantments).
-- Gathered by hand for WoW Forever 1.60.1: bonuses from the game's data and tooltips, places from players' guides. "unsure" where those disagree.
local _, M = ...
local K = KaelUI
local L = K.L

local HEAD, FEET, HANDS, BACK, MAIN = 1, 8, 10, 15, 16
local CAP = 300

-- ---- ranks -------------------------------------------------------------------------------------------------------------------------------
-- [the most so far] = what the next rank asks for: skill, character level
local STEPS = { [75] = { skill = 50, level = 10, name = "Journeyman" }, [150] = { skill = 125, level = 20, name = "Expert" }, [225] = { skill = 200, level = 35, name = "Artisan" } }

-- Who teaches it: { name, map, x, y } for both sides, or A = the Alliance's, H = the Horde's; how: a sentence instead of "Taught by".
local TEACHERS = {
	[171] = { [150] = { A = { "Ainetil", 1457, 0.549, 0.240 }, H = { "Doctor Herbert Halsey", 1458, 0.478, 0.732 } },
		[225] = { A = { "Kylanna Windwhisper", 1444, 0.326, 0.438 }, H = { "Rogvar", 1435, 0.485, 0.558 } } },
	[164] = { [150] = { A = { "Bengus Deepforge", 1455, 0.526, 0.408 }, H = { "Saru Steelfury", 1454, 0.824, 0.236 } }, [225] = { "Brikk Keencraft", 1434, 0.290, 0.756 } },
	[333] = { [150] = { A = { "Kitta Firewind", 1429, 0.649, 0.706 }, H = { "Hgarth", 1442, 0.492, 0.571 } },
		[225] = { "Annora", 1418, 0.653, 0.426, how = function() return L["Annora teaches it, inside Uldaman. The back door is the quickest way."] end } },
	[202] = { [150] = { A = { "Springspindle Fizzlegear", 1455, 0.687, 0.434 }, H = { "Roxxik", 1454, 0.762, 0.252 } }, [225] = { "Buzzek Bracketswing", 1446, 0.523, 0.277 } },
	[165] = { [150] = { A = { "Telonis", 1457, 0.644, 0.215 }, H = { "Una", 1456, 0.417, 0.427 } },
		[225] = { A = { "Drakk Stonehand", 1425, 0.134, 0.433 }, H = { "Hahrana Ironhide", 1444, 0.744, 0.430 } } },
	[197] = { [150] = { A = { "Georgio Bolero", 1453, 0.432, 0.736 }, H = { "Magar", 1454, 0.634, 0.500 } },
		[225] = { A = { "Timothy Worthington", 1445, 0.662, 0.516 }, H = { "Daryl Stack", 1424, 0.636, 0.208 } } },
	[186] = { any = { A = { "Geofram Bouldertoe", 1455, 0.506, 0.272 }, H = { "Makaru", 1454 } } },
	[182] = { any = { A = { "Tannysa", 1453, 0.544, 0.840 }, H = { "Jandi", 1454, 0.556, 0.396 } } },
	[393] = { any = { A = { "Balthus Stoneflayer", 1455 }, H = { "Thuwd", 1454 } } },
	[185] = { [150] = { A = { "Shandrina", 1440 }, H = { "Wulan", 1443 }, book = true }, [225] = { "Dirge Quikcleave", 1446, quest = true } },
	[129] = { [150] = { A = { "Deneb Walker", 1417 }, H = { "Balai Lok'Wein", 1445 }, book = true },
		[225] = { A = { "Doctor Gustaf VanHowzen", 1445 }, H = { "Doctor Gregory Victor", 1417 }, quest = true, skill = 225 } },
	[356] = { [150] = { "Old Man Heming", 1434, 0.274, 0.770, book = true }, [225] = { "Nat Pagle", 1445, 0.586, 0.600, quest = true, skill = 225 } },
}
local LOOSE = { [186] = true, [182] = true, [393] = true } -- (the guides disagree on the character level)

-- What stands between a profession and its next rank; nil at the last one.
function M.NextRank(own)
	local step = STEPS[own.most]
	if not step then return end
	local side = UnitFactionGroup("player") == "Alliance" and "A" or "H"
	local all = TEACHERS[own.line] or {}
	local entry = all[own.most] or all.any
	local who = entry and (entry[side] or entry[1] and entry)
	local skill = entry and entry.skill or step.skill
	local rank = { name = L[step.name], skill = skill, level = not LOOSE[own.line] and step.level or nil, ready = own.rank >= skill }
	if who then
		rank.who, rank.map, rank.x, rank.y = who[1], who[2], who[3], who[4]
		local info = C_Map.GetMapInfo(rank.map)
		local text = entry.quest and L["A quest from %s (%s)."] or entry.book and L["A book sold by %s (%s)."] or L["Taught by %s (%s)."]
		rank.from = who.how and who.how() or text:format(rank.who, info and info.name or "?")
	else
		rank.from = L["Any trainer of this profession teaches it."]
	end
	return rank
end

-- ---- what adds to the skill ------------------------------------------------------------------------------------------------------------------
local function Engineer()
	for _, own in ipairs(M.Professions()) do if own.line == 202 then return true end end
	return false
end
local function Alliance() return UnitFactionGroup("player") == "Alliance" end

-- worn: the item that brings it; spell: the enchantment's, with mark = its number in the item's link; picture: the item shown for it.
-- from, unsure: functions, so that the words are in the language chosen by then. less: smaller ones of the same place, which count until then. brief: helps for a while only and doesn't count.
local function Fed(text) return L["For 15 minutes, after 10 seconds of eating."] .. " " .. text end
-- What to eat for fishing, the best last: { item, what it adds, character level, where it comes from }.
local FISH = {
	{ 5476, 5, 5, function() return Fed(L["Cooking 50, the recipe from Laird, Darkshore."]) end },
	{ 4593, 8, 15, function() return Fed(L["Cooking 100, the recipe from Catherine Leland, Stormwind, or Naal Mistrunner, Thunder Bluff."]) end },
	{ 4594, 12, 25, function() return Fed(L["Cooking 175, the recipe from Tansy Puddlefizz, Ironforge, or Shankys, Orgrimmar."]) end },
	{ 13930, 18, 35, function() return Fed(L["Cooking 225, the recipe from Kelsey Yance, Stranglethorn Vale."]) end },
	{ 8957, 18, 45, function() return Fed(L["Cooking 210, the recipe from the cooking trainer."]) end },
}
local GEAR = {
	[393] = {
		{ worn = 12709, slot = MAIN, plus = 10, less = { [269716] = 3 }, from = function() return L["Drops from The Beast, Upper Blackrock Spire."] end, unsure = function() return L["Two guides say it isn't in the game yet, three databases list it."] end },
		{ spell = 1248528, mark = 8210, picture = 249516, slot = HANDS, plus = 10, less = { [865] = 5 }, from = function() return L["An enchanter's work. The formula drops from Spitelash Myrmidons, Azshara."] end },
		{ worn = 273054, slot = HANDS, plus = 4, from = function() return L["Drops from Lyn the Ignored, City of Dalaran. He only comes to those with the Tome of Dalaran (Black Tome, Shadowfang Keep)."] end },
	},
	[186] = {
		{ worn = 10542, slot = HEAD, plus = 5, less = { [275028] = 4 }, from = function() return L["Made by goblin engineers for themselves, to wear from Engineering 205 on."] end, when = function() return Engineer() or not Alliance() end },
		{ worn = 275028, slot = HEAD, plus = 4, from = function() return L["The Alliance's quest \"A Miner Problem\", Riverglades."] end, when = function() return Alliance() and not Engineer() end },
		{ spell = 13841, mark = 906, picture = 11203, slot = HANDS, plus = 5, less = { [844] = 2 }, from = function() return L["An enchanter's work. The formula drops from Venture Co. Strip Miners, Stranglethorn Vale."] end },
		{ worn = 5444, slot = BACK, plus = 2, from = function() return L["Drops from Miner Johnson, a rare one in The Deadmines."] end },
	},
	[182] = {
		{ worn = 7349, slot = HANDS, plus = 5, from = function() return L["Made by leatherworkers. The pattern drops from Shadethicket Raincallers, Ashenvale."] end },
		{ spell = 13868, mark = 909, picture = 11205, slot = HANDS, plus = 5, less = { [845] = 2 }, from = function() return L["An enchanter's work. The formula drops from Swampwalkers and Tangled Horrors, Swamp of Sorrows."] end },
		{ worn = 10841, brief = true, plus = 15, from = function() return L["For 15 minutes, after 10 seconds of drinking. Made by cooks, to drink from level 25 on."] end, unsure = function() return L["One database says the cooking trainer teaches it, another doesn't know."] end },
	},
	[356] = {
		{ worn = 19970, slot = MAIN, plus = 35, less = { [12225] = 3, [6365] = 5, [6367] = 20, [19022] = 25 }, from = function() return L["From the fishing contest in Stranglethorn Vale."] end },
		{ worn = 19971, mark = 2603, slot = MAIN, plus = 5, from = function() return L["From the fishing contest in Stranglethorn Vale."] end },
		{ worn = 19972, slot = HEAD, plus = 5, from = function() return L["From the fishing contest in Stranglethorn Vale."] end },
		{ worn = 19969, slot = FEET, plus = 5, from = function() return L["From the fishing contest in Stranglethorn Vale."] end },
		{ spell = 13620, mark = 846, picture = 11152, slot = HANDS, plus = 2, from = function() return L["An enchanter's work. The formula drops in the Hillsbrad Foothills."] end },
		{ worn = 6533, brief = true, plus = 100, from = function() return L["A lure for 5 minutes, from skill 100 on: from fishing vendors or engineers."] end },
		{ foods = FISH, brief = true },
		{ worn = 286732, brief = true, plus = 30, from = function() return L["For 30 minutes. From the quest \"Bottles and Baubles\"."] end },
	},
}

-- The best food the character may eat already (the smallest for those who may eat none), as one of the things above; what is in the bags goes first.
local function Food(foods)
	local level, best = UnitLevel("player"), foods[1]
	for _, food in ipairs(foods) do
		if level >= food[3] and (food[2] > best[2] or (C_Item.GetItemCount(best[1]) or 0) == 0) then best = food end
	end
	return { worn = best[1], brief = true, plus = best[2], from = best[4] }
end

local function Has(gear)
	if gear.brief then return 0, (C_Item.GetItemCount(gear.worn) or 0) > 0 end
	if gear.mark then
		local link = GetInventoryItemLink("player", gear.slot)
		local mark = link and tonumber(link:match("item:%d+:(%d+)"))
		if mark == gear.mark then return gear.plus end
		return mark and gear.less and gear.less[mark] or 0, gear.worn ~= nil and (C_Item.GetItemCount(gear.worn) or 0) > 0
	end
	local item = GetInventoryItemID("player", gear.slot)
	if item == gear.worn then return gear.plus end
	return item and gear.less and gear.less[item] or 0, (C_Item.GetItemCount(gear.worn) or 0) > 0
end

-- { rank, cap, now, top, plus, all, step, missing, got, brief }: now and top with what is worn; the lists hold { gear, has, bag }.
function M.MostOf(own)
	local most = { rank = own.rank, cap = CAP, plus = 0, all = 0, step = M.NextRank(own), missing = {}, got = {}, brief = {} }
	for _, gear in ipairs(GEAR[own.line] or {}) do
		if not gear.when or gear.when() then
			if gear.foods then gear = Food(gear.foods) end
			local has, bag = Has(gear)
			local entry = { gear = gear, has = has, bag = bag }
			if gear.brief then most.brief[#most.brief + 1] = entry
			else
				most.plus, most.all = most.plus + has, most.all + gear.plus
				local list = has >= gear.plus and most.got or most.missing
				list[#list + 1] = entry
			end
		end
	end
	most.now, most.top = own.rank + most.plus, CAP + most.all
	return most
end
