-- The game's character window. Load bags.lua and loot.lua first. G.gear[slot id] = { link name, quality, level, now, most }.
return function(G)
	local W = G.W
	local function note(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	local function call(name) return function(...) note(name, ...) end end
	local frame = W.CreateFrame("Frame", "CharacterFrame", UIParent)
	CharacterFrame = frame
	frame:Hide()
	local pages = {}
	for _, name in ipairs({ "PaperDollFrame", "ReputationFrame", "SkillsFrame", "PVPRankFrame", "TokenFrame", "StatisticsFrame" }) do
		pages[name] = W.CreateFrame("Frame", name, frame)
		_G[name] = pages[name]
		pages[name]:Hide()
	end
	function G.character(name)
		for other, page in pairs(pages) do if other ~= name then page:Hide() end end
		pages[name]:Show()
		frame:Show()
		G.tick()
	end
	function HideUIPanel(f) assert(not InCombatLockdown(), "blocked in combat") note("hide") f:Hide() end
	local ids = { HeadSlot = 1, NeckSlot = 2, ShoulderSlot = 3, ShirtSlot = 4, ChestSlot = 5, WaistSlot = 6, LegsSlot = 7, FeetSlot = 8, WristSlot = 9, HandsSlot = 10,
		Finger0Slot = 11, Finger1Slot = 12, Trinket0Slot = 13, Trinket1Slot = 14, BackSlot = 15, MainHandSlot = 16, SecondaryHandSlot = 17, RangedSlot = 18, TabardSlot = 19, AmmoSlot = 0 }
	for name in pairs(ids) do _G[name:upper()] = name end
	G.gear = {}
	C_PaperDollInfo = { IsRangedSlotShown = function() return G.ranged == true end, AmmoNeeded = function() return false end, CursorCanGoInSlot = function() return true end,
		GetInventorySlotInfo = function(name) return assert(ids[name], name), 900 + ids[name], false end }
	local function of(slot, i) local g = G.gear[slot] return g and g[i] end
	function GetInventoryItemLink(_, slot) local g = G.gear[slot] return g and (g.charm and "item:" .. slot .. ":" .. g.charm .. ":" or "") .. "[" .. g[1] .. "]" end
	function GetInventoryItemQuality(_, slot) return of(slot, 2) end
	function GetInventoryItemTexture(_, slot) return G.gear[slot] and 500 + slot end
	function GetInventoryItemDurability(slot) return of(slot, 4), of(slot, 5) end
	C_Item.GetDetailedItemLevelInfo = function(link) for _, g in pairs(G.gear) do if link:find("[" .. g[1] .. "]", 1, true) then return g[3] end end return 40 end
	function GetAverageItemLevel() return 60, 59.5, 60 end
	ItemLocation = { CreateFromEquipmentSlot = function(_, id) return { id = id } end }
	function ClearCursor() G.cursor = false end
	-- where a thing is worn: by its place in G.places (name -> INVTYPE), else a chest
	G.places = {}
	C_Item.GetItemInfoInstant = function(link) return 1, "", "", G.places[tostring(link):match("%[(.-)%]")] or "INVTYPE_CHEST" end
	-- G.oil: something waits for the thing it goes on (then the game refuses this to addons)
	local take = call("slot")
	function PickupInventoryItem(id) assert(not G.oil, "blocked: only for the Blizzard UI") return take(id) end
	function SpellIsTargeting() return G.oil == true end
	function SpellCanTargetItem() return G.oil == true end
	function SpellCanTargetItemID() return false end
	C_Container.PickupContainerItem = function(bag, slot) G.cursor = true note("pickup", bag, slot) end
	G.fits = {}
	function GetInventoryItemsForSlot(id, into) for k, v in pairs(G.fits[id] or {}) do into[k] = v end end
	function EquipmentManager_GetLocationData(at) if at > 100000 then return { isPlayer = true, slot = at - 100000 } elseif at >= 10000 then return { isBank = true, isBags = true, bag = 6, slot = at - 10000 } end if at < 100 then return { isPlayer = true, slot = at } end return { isPlayer = true, isBags = true, bag = math.floor(at / 100) - 1, slot = at % 100 } end
	GameTooltip.SetInventoryItem = function(_, _, slot) if G.gear[slot] then G.tip[1] = G.gear[slot][1] return true end return false end
	-- the game's windows stand where their size says: 16 from the edge, whatever the size
	function UpdateUIPanelPositions(f) f.placed = 16 / f:GetScale() end
	frame:HookScript("OnShow", function() frame.placed = 16 / frame:GetScale() end)
	G.money = G.money or 0
	G.tokens = {}
	C_CurrencyInfo.GetCurrencyListSize = function() return #G.tokens end
	C_CurrencyInfo.GetCurrencyListInfo = function(i) return G.tokens[i] end
	C_CurrencyInfo.GetCurrencyListLink = function(i) return "[token " .. i .. "]" end
	C_CurrencyInfo.ExpandCurrencyList = function(i, open) note("tokens", i, tostring(open)) end
	function GameTooltip:SetCurrencyToken(i) G.tip = { "token " .. i } end
	-- statistics: G.categories[id] = { name, parent, { { name, quantity } } }
	G.categories = { [10] = { "Charakter", -1, { { "Tode", "12" }, { "Gold", "3g" }, { "Nichts", "--" } } }, [20] = { "Kampf", 10, { { "Siege", "4500" } } }, [30] = { "Reisen", -1, { { "Fluege", "7" } } } }
	function GetStatisticsCategoryList() return { 10, 20, 30 } end
	function GetCategoryInfo(id) return G.categories[id][1], G.categories[id][2] end
	function GetCategoryNumAchievements(id) return #G.categories[id][3] end
	function GetStatistic(id, i) return G.categories[id][3][i][2], false, id * 100 + i end
	function GetAchievementInfo(stat)
		if not G.categories[math.floor(stat / 100)] then return stat, "Feat" end
		return stat, G.categories[math.floor(stat / 100)][3][stat % 100][1]
	end
	-- sets: G.sets[id] = { name, worn, all, on, lost }
	MAX_EQUIPMENT_SETS_PER_PLAYER = 3
	G.sets, G.ignored = {}, {}
	local function changed() W.fireEvent("EQUIPMENT_SETS_CHANGED") end
	C_EquipmentSet = {
		GetEquipmentSetIDs = function() local ids = {} for id in pairs(G.sets) do ids[#ids + 1] = id end return ids end,
		GetEquipmentSetInfo = function(id) local s = G.sets[id] return s[1], s.icon or 77, id, s[2] == true, s[3] or 10, s[4] or 0, 0, s[5] or 0, 0 end,
		GetEquipmentSetID = function(name) for id, s in pairs(G.sets) do if s[1] == name then return id end end end,
		GetNumEquipmentSets = function() local n = 0 for _ in pairs(G.sets) do n = n + 1 end return n end,
		EquipmentSetContainsLockedItems = function() return G.locked == true end,
		UseEquipmentSet = call("wear"), PickupEquipmentSet = call("hold"),
		ClearIgnoredSlotsForSave = function() G.ignored = {} end, IgnoreSlotForSave = function(slot) G.ignored[slot] = true end,
		GetIgnoredSlots = function(id) return G.sets[id].ignored or {} end,
		-- parts[slot] = { item, place }: from 100000 worn, from 100 in a bag, from 10000 in the bank, -1 missing
		GetItemIDs = function(id) local t = {} for slot, p in pairs(G.sets[id].parts or {}) do t[slot] = p[1] end return t end,
		GetItemLocations = function(id) local t = {} for slot, p in pairs(G.sets[id].parts or {}) do t[slot] = p[2] end return t end,
		ModifyEquipmentSet = function(id, name, icon) note("change", id, name, tostring(icon)) G.sets[id][1], G.sets[id].icon = name, icon or G.sets[id].icon changed() end,
		SaveEquipmentSet = function(id) note("save", id, tostring(G.ignored[4])) changed() end,
		DeleteEquipmentSet = function(id) note("delete", id) G.sets[id] = nil changed() end,
		CreateEquipmentSet = function(name, icon) note("create", name, icon) G.sets[9] = { name, true } changed() end,
	}
	function UnitCastingInfo() return nil end
	-- the figures: G.figures[name] = value; a function there raises, as a secret one does
	STAT_FORMAT = "%s:"
	G.figures = { HEALTH = 4615, POWER = 4600, SPELLPOWER = 0, ARMOR = 2870 }
	PAPERDOLL_STATINFO = {}
	for name in pairs(G.figures) do
		PAPERDOLL_STATINFO[name] = { updateFunc = function(row, unit)
			assert(unit == "player" or unit == "pet")
			local v = G.figures[name]
			if type(v) == "function" then v() end
			row.Label:SetText(STAT_FORMAT:format(name))
			row.Value:SetText(v)
			row.tooltip = name
			return v
		end }
	end
	PAPERDOLL_STATCATEGORIES = { { categoryName = "General", unit = "player", stats = { { stat = "HEALTH" }, { stat = "POWER" } } },
		{ categoryName = "Modifiers", unit = "player", stats = { { stat = "SPELLPOWER", hideAt = 0 } } }, { categoryName = "Defense", unit = "player", stats = { { stat = "ARMOR" } } },
		{ categoryName = "Pet", unit = "pet", stats = { { stat = "HEALTH" } } } }
	function PaperDollStatTooltip(row) G.tip = { row.tooltip } end
	-- standing and skills
	MAX_REPUTATION_REACTION = 8
	function GetText(key) return key end
	function UnitSex() return 2 end
	function UnitLevel() return 60 end
	G.factions = {}
	C_Reputation = { GetFactionDataByID = function() end, GetNumFactions = function() return #G.factions end, GetFactionDataByIndex = function(i) return G.factions[i] end,
		ExpandFactionHeader = call("expand"), CollapseFactionHeader = call("collapse"), SetWatchedFactionByIndex = call("watch") }
	C_GossipInfo.GetFriendshipReputation = function() return { friendshipFactionID = 0 } end
	G.skills = {}
	C_SkillInfo = { GetNumSkillLines = function() return #G.skills end, GetSkillLineInfo = function(i) return G.skills[i] end, ExpandSkillHeader = call("skill open"), CollapseSkillHeader = call("skill close") }
	EQUIPMENT_SET_IGNORED_SLOT = 1
	IsShiftKeyDown = IsShiftKeyDown or function() return false end
	G.items = {} -- [id] = { name, quality }
	local info, quality = C_Item.GetItemInfo, C_Item.GetItemQualityByID -- (of the bags: what is not in G.items)
	C_Item.GetItemInfo = function(it) local t = G.items[it] if t then return t[1], "[" .. t[1] .. "]", t[2] end if G.things[it] then return info(it) end end
	C_Item.GetItemIconByID = function(it) return type(it) == "number" and 9000 + it or 9000 end
	C_Item.GetItemQualityByID = function(it) for _, t in pairs(G.items) do if it == "[" .. t[1] .. "]" then return t[2] end end return quality(it) end
	function GetMacroItemIcons(into) for i = 1, 500 do into[#into + 1] = 20000 + i end end
	function GetLooseMacroItemIcons(into) into[#into + 1] = "Loose_Thing" end
	function GetMacroIcons(into) for i = 1, 30 do into[#into + 1] = 30000 + i end end
	function GetLooseMacroIcons() end
	function GameTooltip:SetHyperlink(link) G.tip = { link } end
	-- what a thing worn is enchanted with: G.gear[slot].charm = number, .says = the line of its tooltip, .typed = the game marks it
	ENCHANTED_TOOLTIP_LINE = "Enchanted: %s"
	Enum.TooltipDataLineType = { None = 0, ItemEnchantmentPermanent = 15 }
	C_TooltipInfo = { GetInventoryItem = function(_, slot)
		local g = G.gear[slot]
		return { lines = { { leftText = g[1], type = 0 }, g.says and { leftText = g.says, type = g.typed and 15 or 0 } or nil } }
	end }
	C_Spell = C_Spell or {}
	C_Spell.RequestLoadSpellData = function() end
	C_Spell.GetSpellName = function(id) return ({ [20034] = "Enchant Weapon - Crusader", [13898] = "Something else" })[id] end
	C_Spell.GetSpellDescription = function(id) return "Often heals you." end
	-- titles: G.titles[i] = { name, wearable, known }
	PLAYER_TITLE_NONE = "No Title"
	G.titles, G.title = {}, -1
	function GetNumTitles() return #G.titles end
	function GetTitleName(i) return G.titles[i][1], G.titles[i][2] end
	function IsTitleKnown(i) return G.titles[i][3] == true end
	function GetCurrentTitle() return G.title end
	function SetCurrentTitle(i) G.title = i W.fireEvent("UNIT_NAME_UPDATE", "player") end
	PVP_RANK_0_NAME, PVP_RANK_NUMBER_AND_TITLE = "Unranked", "Rank %d: %s"
	Enum.PvPRanks = { Rank_1 = 5 }
	function UnitFactionGroup() return "Horde" end
	C_MajorFactions = { GetMajorFactionProgressionInfo = function(id) return id == 2800 and G.rank or nil end,
		GetRenownRewardsForLevel = function(_, level) return level == 5 and { { icon = 7, description = "Ein Umhang" } } or {} end }
	C_SeasonInfo = { GetTimeUntilCurrentPVPSeasonEnd = function() return 86400 end }
	function SecondsToTime() return "1 Day" end
	UnitExists = UnitExists or function(unit) return unit ~= "pet" or G.pet == true end
	dofile((debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "")) .. "worldmap.lua")(G)
	dofile((debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "")) .. "people.lua")(G)
	dofile((debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "")) .. "crafts.lua")(G)
	dofile((debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "")) .. "market.lua")(G)
	dofile((debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "")) .. "trainer.lua")(G)
end
