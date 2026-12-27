-- More about oneself: what the things worn are enchanted with, the titles, the rank among players, what belongs to an equipment
-- set and where it is, and the pictures a set can have.
local _, M = ...
local K = KaelUI
local L = K.L

-- ---- enchantments -----------------------------------------------------------------------------------------------------------------
-- Some are only known by a name. What they do is said by the spell that put them there: { enchantment = spell }.
local NAMED = { [803] = 13898, [912] = 13915, [1894] = 20029, [1898] = 20032, [1899] = 20033, [1900] = 20034 }
local before = ENCHANTED_TOOLTIP_LINE:gsub("%%s.*", "") -- ("Enchanted: ")
local known = {} -- (by link: the enchantment is part of it)

local function Bare(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local function Read(id, unit)
	local data = C_TooltipInfo.GetInventoryItem(unit, id)
	for _, line in ipairs(data and data.lines or {}) do
		local text = line.leftText
		if text and not issecretvalue(text) and not issecretvalue(line.type) then
			text = Bare(text)
			local named = text:sub(1, #before) == before
			if named then text = text:sub(#before + 1) end
			if (named or line.type == Enum.TooltipDataLineType.ItemEnchantmentPermanent) and text ~= "" then return text end
		end
	end
end

-- Its words ("+7 Stamina"), and the spell behind it if the words are only a name. nil: not enchanted.
function M.Enchantment(id, link, unit)
	local enchantment = tonumber(link:match("item:%d+:(%d+)") or 0)
	if enchantment == 0 then return end
	local spell = NAMED[enchantment]
	if not known[link] then
		known[link] = Read(id, unit)
		if spell then C_Spell.RequestLoadSpellData(spell) end
	end
	local text = known[link]
	if not text then return L["Enchanted"] end -- (its words are not here yet)
	local name = spell and C_Spell.GetSpellName(spell)
	return K.ShortEnchantment(text), name and name:find(text, 1, true) and spell or nil
end

function M.EnchantmentTip(own)
	if not own.spell then return end
	local says = C_Spell.GetSpellDescription(own.spell)
	if says and says ~= "" then return says end
end

-- ---- titles -----------------------------------------------------------------------------------------------------------------------
function M.Titles()
	local now, list = GetCurrentTitle(), {}
	for i = 1, GetNumTitles() do
		local name, wearable = GetTitleName(i)
		if IsTitleKnown(i) and name and wearable then
			list[#list + 1] = { name = strtrim(name), says = i == now and L["Worn"] or "", marked = i == now, hint = L["Click: wear this title"], act = function() SetCurrentTitle(i) end }
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	local none = true
	for _, own in ipairs(list) do none = none and not own.marked end
	table.insert(list, 1, { name = PLAYER_TITLE_NONE, says = none and L["Worn"] or "", marked = none, act = function() SetCurrentTitle(-1) end })
	return list
end

-- ---- the rank among players ---------------------------------------------------------------------------------------------------------
local RANKS = 2800 -- (the game keeps it as a faction)

local function RankName(rank)
	if rank <= 0 then return PVP_RANK_0_NAME end
	local side = UnitFactionGroup("player") == "Alliance" and 1 or 0
	return PVP_RANK_NUMBER_AND_TITLE:format(rank, GetText("PVP_RANK_" .. Enum.PvPRanks.Rank_1 + rank - 1 .. "_" .. side, UnitSex("player")))
end

function M.Rank()
	local info = C_MajorFactions.GetMajorFactionProgressionInfo(RANKS)
	if not info then return { { name = L["Your rank is not known yet"], says = "", quiet = true } } end
	local rank, need = info.renownLevel, info.renownLevelThreshold
	local list = { { name = RankName(rank), says = ("%s / %s"):format(BreakUpLargeNumbers(info.renownReputationEarned), BreakUpLargeNumbers(need)), part = need > 0 and info.renownReputationEarned / need or 1, color = "rep" } }
	local function Add(name, says) list[#list + 1] = { name = name, says = says } end
	if info.currentWeekProgressiveMaxLevel > 0 then Add(L["Highest rank this week"], info.currentWeekProgressiveMaxLevel) end
	Add(L["Highest rank this season"], info.maxLevel)
	local left = C_SeasonInfo.GetTimeUntilCurrentPVPSeasonEnd()
	if left > 0 then Add(L["The season ends in"], SecondsToTime(left, true)) end
	for next = rank + 1, info.maxLevel do
		local rewards = C_MajorFactions.GetRenownRewardsForLevel(RANKS, next)
		if #rewards > 0 then
			list[#list + 1] = { header = L["For rank %d"]:format(next) }
			for _, reward in ipairs(rewards) do
				local says = reward.description or reward.name
				if says then list[#list + 1] = { name = says, says = "", icon = reward.icon, tip = reward.name ~= says and reward.name or nil } end
			end
			break
		end
	end
	return list
end

-- ---- what belongs to a set --------------------------------------------------------------------------------------------------------------
local PLACES = { "HeadSlot", "NeckSlot", "ShoulderSlot", "BackSlot", "ChestSlot", "ShirtSlot", "TabardSlot", "WristSlot", "HandsSlot", "WaistSlot",
	"LegsSlot", "FeetSlot", "Finger0Slot", "Finger1Slot", "Trinket0Slot", "Trinket1Slot", "MainHandSlot", "SecondaryHandSlot", "RangedSlot" }
local ORDER = { missing = 1, bank = 2, bags = 3, off = 4, worn = 5, alone = 6 }

-- What needs a hand comes first: { id, label, state, item, name, quality, texture, link, bag, slot }. state: "missing", "bank", "bags",
-- "off" (the place is bare in the set, but something is worn there), "worn", or "alone" (the set does not touch the place).
function M.Parts(set)
	local items, places, ignored = C_EquipmentSet.GetItemIDs(set), C_EquipmentSet.GetItemLocations(set), C_EquipmentSet.GetIgnoredSlots(set)
	local list = {}
	for i, slot in ipairs(PLACES) do
		local id = C_PaperDollInfo.GetInventorySlotInfo(slot)
		local item, place = items[id], places[id]
		local own = { id = id, at = i, label = _G[slot:upper()] or slot }
		if ignored[id] or place == EQUIPMENT_SET_IGNORED_SLOT then
			own.state = "alone"
		elseif not item or item <= 1 then -- (nothing in the set)
			own.state = GetInventoryItemLink("player", id) and "off" or nil
			own.link = GetInventoryItemLink("player", id)
		else
			own.item = item
			local at = place and place > EQUIPMENT_SET_IGNORED_SLOT and EquipmentManager_GetLocationData(place)
			if not at then
				own.state = "missing"
			elseif at.isBank then
				own.state = "bank"
			elseif at.isBags then
				local info = C_Container.GetContainerItemInfo(at.bag, at.slot)
				own.state, own.bag, own.slot, own.link = "bags", at.bag, at.slot, info and info.hyperlink
			else
				own.state, own.worn = "worn", at.slot
				own.link = GetInventoryItemLink("player", at.slot)
			end
		end
		if own.state then
			local thing = own.item or own.link
			if thing then
				local name, link = C_Item.GetItemInfo(thing)
				own.link = own.link or link
				own.name = own.link and own.link:match("%[(.-)%]") or name
				own.quality, own.texture = C_Item.GetItemQualityByID(own.link or thing), C_Item.GetItemIconByID(thing)
			end
			list[#list + 1] = own
		end
	end
	table.sort(list, function(a, b)
		if ORDER[a.state] ~= ORDER[b.state] then return ORDER[a.state] < ORDER[b.state] end
		return a.at < b.at
	end)
	return list
end

-- ---- pictures for a set ------------------------------------------------------------------------------------------------------------------
-- kind: "own" (of the set and of what is worn), "things" or "spells" (all the game has).
function M.Icons(kind, set)
	local list = {}
	if kind == "things" then
		GetLooseMacroItemIcons(list)
		GetMacroItemIcons(list)
	elseif kind == "spells" then
		GetLooseMacroIcons(list)
		GetMacroIcons(list)
	else
		local seen = {}
		local function Add(icon)
			if icon and not seen[icon] then
				seen[icon] = true
				list[#list + 1] = icon
			end
		end
		for _, own in ipairs(M.Parts(set)) do if own.state ~= "off" then Add(own.texture) end end
		for id = 1, 19 do Add(GetInventoryItemTexture("player", id)) end
	end
	return list
end

function M.Icon(icon) return tonumber(icon) or icon:find("\\") and icon or "Interface\\Icons\\" .. icon end

function M.ChangeSet(id, name, icon)
	local other = C_EquipmentSet.GetEquipmentSetID(name)
	if other and other ~= id then return false end
	C_EquipmentSet.ModifyEquipmentSet(id, name, icon)
	return true
end
