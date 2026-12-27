-- The recipes not learned yet, and where they come from. The list is not ours: it is read, while the game runs, from the free data addon
-- "Glowey's Recipes: Data" (GPL-3.0) when that is installed. Without it only what the game itself tells is shown.
local _, M = ...
local K = KaelUI
local L = K.L

local DATA = "DaylightRecipes_Data"
local STANDINGS = 8
local data, tried -- its tables; whether we looked for them
local parts, all = nil, {} -- (kept until something is learned)
local made = {} -- [line] = parts

local function Load()
	if data or tried or InCombatLockdown() then return data end
	tried = true
	if not DaylightRecipesData and C_AddOns.DoesAddOnExist(DATA) then
		C_AddOns.EnableAddOn(DATA, UnitGUID("player")) -- (it holds data only and loads when asked for)
		C_AddOns.LoadAddOn(DATA)
	end
	if DaylightRecipesData and DaylightRecipesData.format == 1 then data = DaylightRecipesData.tables end
	return data
end

M.LoadRecipeData = Load

local function Get(name, key) return key and data[name] and data[name][key] end
function M.RecipeData(name, key) return data and Get(name, key) end

-- ---- where from -------------------------------------------------------------------------------------------------------------------------
local function Npc(id) return Get("CorrectionNpcs", id) or Get("Npcs", id) or Get("PolestarNpcs", id) end

local function Ours(npc) -- (nobody of the other side teaches or sells)
	local side = npc[2]
	return not side or side == (UnitFactionGroup("player") == "Alliance" and "A" or "H")
end

local function Named(kind, id)
	local fixed, names = Get("CorrectionNames", kind), Get("PolestarNames", kind)
	return fixed and fixed[id] or names and names[id]
end

local function Add(list, kind, id, more)
	local npc = Npc(id)
	if not npc or not Ours(npc) or list[kind .. id] then return end
	list[kind .. id] = true
	local place = npc[3]
	list[#list + 1] = { kind = kind, name = npc[1], zone = place and place[1], map = place and place[2], x = place and place[3], y = place and place[4], more = more }
end

local function Quest(list, id)
	local quest = Get("Quests", id)
	local name = C_QuestLog.GetTitleForQuestID(id) or quest and quest[1] or Named("quest", id)
	local side = Get("QuestSides", id)
	if not name or side and side ~= (UnitFactionGroup("player") == "Alliance" and "A" or "H") then return end
	local npc = Npc(Get("QuestGivers", id))
	local place = npc and npc[3]
	list[#list + 1] = { kind = L["Quest"], name = name, zone = place and place[1], map = place and place[2], x = place and place[3], y = place and place[4] }
end

local function Row(list, own)
	local kind, id = own[1], own[2]
	if kind == "v" then Add(list, L["Vendor"], id)
	elseif kind == "d" then Add(list, L["Dropped by"], id, own[3] and own[3] > 0 and ("%.1f %%"):format(own[3]) or nil)
	elseif kind == "g" then Add(list, L["Given by"], id)
	elseif kind == "q" then Quest(list, id)
	elseif kind == "w" then list[#list + 1] = { kind = L["Found on"], name = L["enemies of level %d to %d"]:format(own[2] or 1, own[3] or 60) }
	elseif kind == "o" or kind == "n" then
		local name = Named(kind == "o" and "object" or "item", id) or kind == "n" and (C_Item.GetItemInfo(id))
		if name then list[#list + 1] = { kind = L["Inside"], name = name } end
	elseif kind == "r" then
		local name = Named("faction", id)
		if name then list[#list + 1] = { kind = L["Reputation"], name = name, more = own[3] and own[3] <= STANDINGS and _G["FACTION_STANDING_LABEL" .. own[3]] or nil } end
	end
end

local function Sources(id, item)
	local list = {}
	if Get("AutomaticRecipes", id) then list[1] = { kind = L["Trainer"], name = L["comes with the profession"] } end
	for _, own in ipairs(Get("Trainers", id) or {}) do Add(list, L["Trainer"], own[1], own[2] and own[2] > 0 and own[2] or nil) end
	for _, quest in ipairs(Get("AutomaticQuests", id) or {}) do Quest(list, quest) end
	if item then
		local gone = Get("CorrectionSources", item) or {}
		local function Gone(own) return gone.remove and gone.remove[own[1]] and gone.remove[own[1]][own[2]] end
		for _, npc in ipairs(Get("Sellers", item) or {}) do if not Gone({ "v", npc }) then Row(list, { "v", npc }) end end
		for _, quest in ipairs(Get("QuestRewards", item) or {}) do Quest(list, quest) end
		for _, own in ipairs(Get("PolestarSources", item) or {}) do if not Gone(own) then Row(list, own) end end
		for _, own in ipairs(gone.add or {}) do Row(list, own) end
		for _, own in ipairs(Get("Drops", item) or {}) do if not Gone({ "d", own[1] }) then Row(list, { "d", own[1], own[2] }) end end
		local need = Get("PolestarRep", item)
		if need then Row(list, { "r", need[1], need[2] }) end
	end
	return list
end

-- The ones near come first, then those with a place on the map.
function M.SourcesOf(recipe)
	if not data then
		local text = C_TradeSkillUI.GetRecipeSourceText(recipe.id)
		return text and text ~= "" and { { kind = "", name = text } } or {}
	end
	local list, here = Sources(recipe.id, recipe.item), GetRealZoneText()
	for i, own in ipairs(list) do own.order = (own.zone == here and 0 or own.map and 1000 or 2000) + i end
	table.sort(list, function(a, b) return a.order < b.order end)
	return list
end

-- ---- the list -----------------------------------------------------------------------------------------------------------------------------
local function Make(id, own)
	local item = own[5] or Get("PolestarTeach", id)
	local spell = C_Spell.GetSpellInfo(id)
	local thing = own[4] and own[4][1]
	local recipe = { id = id, missing = true, name = spell and spell.name or Get("RecipeNames", id) or "?", icon = thing and C_Item.GetItemIconByID(thing) or spell and spell.iconID, item = item, skill = own[2][1],
		range = own[2], own = { needs = {}, item = thing or nil, least = own[4] and own[4][2] or 1, most = own[4] and own[4][2] or 1 } }
	for i = 1, #own[3], 2 do recipe.own.needs[#recipe.own.needs + 1] = { item = own[3][i], count = own[3][i + 1] } end
	return recipe
end

local function FromGame()
	local list = {}
	for _, id in ipairs((C_TradeSkillUI.GetAllRecipeIDs or C_TradeSkillUI.GetFilteredRecipeIDs)()) do
		local info = C_TradeSkillUI.GetRecipeInfo(id)
		if info and not info.learned and not info.isDummyRecipe then
			list[#list + 1] = M.PlainRecipe(id, info)
		end
	end
	return list
end

function M.ReadMissing(line, skill)
	if made[line] and made[line].skill == skill then return end
	all = {}
	local now, later, lost = { name = L["You can learn these now"], entries = {} }, { name = L["Your skill is too low yet"], entries = {} }, { name = L["Nobody knows where from"], entries = {} }
	local list = {}
	if Load() then
		for id, own in pairs(data.Recipes) do
			if own[1] == line then
				local info, meta = C_TradeSkillUI.GetRecipeInfo(id), Get("RecipeMeta", id)
				if not (info and info.learned) and not M.FindCraft(id) and not (meta and meta.knownOnly) and not IsPlayerSpell(id) then list[#list + 1] = Make(id, own) end
			end
		end
	else list = FromGame() end
	for _, recipe in ipairs(list) do
		all[recipe.id], recipe.now = recipe, recipe.skill <= skill
		local part = #M.SourcesOf(recipe) == 0 and lost or recipe.skill <= skill and now or later
		part.entries[#part.entries + 1] = recipe
	end
	parts = {}
	for _, part in ipairs({ now, later, lost }) do
		table.sort(part.entries, function(a, b)
			if a.skill == b.skill then if a.name == b.name then return a.id < b.id end return a.name < b.name end
			return a.skill < b.skill
		end)
		if #part.entries > 0 then parts[#parts + 1] = part end
	end
	made = { [line] = { skill = skill } } -- (only the open one is kept)
end

function M.ForgetMissing() made = {} end
function M.FindMissing(id) return all[id] end

function M.MissingParts(words)
	if not words then return parts or {} end
	local found = {}
	for _, part in ipairs(parts or {}) do
		local own = { name = part.name, entries = {} }
		for _, recipe in ipairs(part.entries) do if recipe.name:lower():find(words, 1, true) then own.entries[#own.entries + 1] = recipe end end
		if #own.entries > 0 then found[#found + 1] = own end
	end
	return found
end

-- A pin on the map, followed by the arrow of the game.
function M.PinSource(own)
	if not own.map or not C_Map.CanSetUserWaypointOnMap(own.map) then return false end
	C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(own.map, own.x / 100, own.y / 100))
	C_SuperTrack.SetSuperTrackedUserWaypoint(true)
	return true
end
