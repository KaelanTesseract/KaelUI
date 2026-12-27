-- What is known about oneself: what is worn, the figures (worked out by the game's own sheet), the standing with others, skills.
local _, M = ...
local K = KaelUI
local L = K.L

local SLOTS = { "HeadSlot", "NeckSlot", "ShoulderSlot", "BackSlot", "ChestSlot", "ShirtSlot", "TabardSlot", "WristSlot",
	"HandsSlot", "WaistSlot", "LegsSlot", "FeetSlot", "Finger0Slot", "Finger1Slot", "Trinket0Slot", "Trinket1Slot",
	"MainHandSlot", "SecondaryHandSlot", "RangedSlot", "AmmoSlot" }
local SHOWY = { ShirtSlot = true, TabardSlot = true } -- (no level, and not missed when empty)
local CLASS_SKILLS = 7 -- (the game hides these as well)

-- Every place on the body, of oneself or of another player (unit): { id, slot, where = "left" | "right" | "hands", label, showy } and, if something is worn there, link,
-- name, quality, texture, level, part (how whole it is, 0 to 1), charm (what it is enchanted with), spell (that explains it).
function M.Worn(unit)
	local other = unit ~= nil
	unit = unit or "player"
	local list, now, full = {}, 0, 0
	for i, slot in ipairs(SLOTS) do
		local there = not (slot == "RangedSlot" and not C_PaperDollInfo.IsRangedSlotShown() or slot == "AmmoSlot" and not C_PaperDollInfo.AmmoNeeded())
		if other then there = slot ~= "AmmoSlot" end
		if there then
			local id, empty = C_PaperDollInfo.GetInventorySlotInfo(slot)
			local link = GetInventoryItemLink(unit, id)
			local own = { id = id, slot = slot, where = i <= 8 and "left" or i <= 16 and "right" or "hands", label = _G[slot:upper()] or slot, showy = SHOWY[slot], texture = empty }
			if link and not issecretvalue(link) then
				own.link, own.name = link, link:match("%[(.-)%]") or link
				own.quality, own.texture = GetInventoryItemQuality(unit, id), GetInventoryItemTexture(unit, id)
				own.level = not own.showy and slot ~= "AmmoSlot" and C_Item.GetDetailedItemLevelInfo(link) or nil
				own.charm, own.spell = M.Enchantment(id, link, unit)
				local current, most = GetInventoryItemDurability(id)
				if not other and current and most and most > 0 then
					own.part = current / most
					now, full = now + current, full + most
				end
			end
			list[#list + 1] = own
		end
	end
	return list, full > 0 and now / full or nil
end

-- ---- gear score -------------------------------------------------------------------------------------------------------------------------
-- The number players compare: the numbers of GearScoreLite (Mirrikat45) as TacoTip (MIT, kebabstorm) uses them for Classic. A score of
-- our own would be of no use, nobody else would have it.
local WEIGHT = { INVTYPE_HEAD = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1, INVTYPE_LEGS = 1, INVTYPE_SHOULDER = 0.75, INVTYPE_HAND = 0.75,
	INVTYPE_WAIST = 0.75, INVTYPE_FEET = 0.75, INVTYPE_NECK = 0.5625, INVTYPE_CLOAK = 0.5625, INVTYPE_WRIST = 0.5625, INVTYPE_FINGER = 0.5625,
	INVTYPE_TRINKET = 0.5625, INVTYPE_2HWEAPON = 2, INVTYPE_WEAPON = 1, INVTYPE_WEAPONMAINHAND = 1, INVTYPE_WEAPONOFFHAND = 1,
	INVTYPE_SHIELD = 1, INVTYPE_HOLDABLE = 1, INVTYPE_RANGED = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164, INVTYPE_THROWN = 0.3164, INVTYPE_RELIC = 0.3164 }
local STEP = 200 -- (every so many points the next quality's colour)

local function Score(quality, level, weight)
	local part = 1
	if quality == 5 then quality, part = 4, 1.3
	elseif quality < 2 then quality, part = 2, 0.005
	elseif quality == 7 then quality, level = 3, 187.05
	elseif quality > 5 then return 0 end
	local from, by
	if quality == 4 then
		if level < 100 then from, by = 0.25, 1.6275 elseif level < 168 then from, by = 26, 1.2 else from, by = 91.45, 0.65 end
	elseif quality == 3 then
		if level < 148 then from, by = 0.75, 1.8 else from, by = 81.375, 0.8125 end
	elseif level < 138 then from, by = 8, 2 else from, by = 73, 1 end
	return math.floor((level - from) / by * weight * 1.8618 * part)
end

-- worn: from M.Worn. The score and the quality whose colour it has; nothing while something isn't known yet.
function M.GearScore(worn, class)
	local hands, sum = {}, 0
	for _, own in ipairs(worn) do hands[own.slot] = own.link and own end
	local main, off, bow = hands.MainHandSlot, hands.SecondaryHandSlot, class == "HUNTER" and hands.RangedSlot
	for _, own in ipairs(worn) do
		if own.link and not own.showy and own.slot ~= "AmmoSlot" then
			local _, _, _, place = C_Item.GetItemInfoInstant(own.link)
			if not (own.quality and own.level and place) then return end
			local score = WEIGHT[place] and Score(own.quality, own.level, WEIGHT[place]) or 0
			if own == main or own == off then
				if bow then score = score * 0.3164 end
				if main and off and place == "INVTYPE_2HWEAPON" then score = score * 0.5 end
			elseif own == bow then score = score * 5.3224 end
			sum = sum + score
		end
	end
	sum = math.max(0, math.floor(sum))
	return sum, math.min(5, math.floor(sum / STEP))
end

-- What of the bags fits a place, the best first: { bag, slot, link, texture, quality, level }.
function M.Fitting(id)
	local found, list = {}, {}
	GetInventoryItemsForSlot(id, found)
	for location in pairs(found) do
		local at = EquipmentManager_GetLocationData(location)
		if at.isBags and not at.isBank then
			local info = C_Container.GetContainerItemInfo(at.bag, at.slot)
			if info then
				list[#list + 1] = { bag = at.bag, slot = at.slot, link = info.hyperlink, texture = info.iconFileID, quality = info.quality, level = C_Item.GetDetailedItemLevelInfo(info.hyperlink) or 0 }
			end
		end
	end
	table.sort(list, function(a, b)
		if a.level ~= b.level then return a.level > b.level end
		if a.bag ~= b.bag then return a.bag < b.bag end
		return a.slot < b.slot
	end)
	return list
end

function M.PutOn(thing, id)
	local info = C_Container.GetContainerItemInfo(thing.bag, thing.slot)
	if not info or info.hyperlink ~= thing.link then return end -- (the bags changed since)
	ClearCursor()
	C_Container.PickupContainerItem(thing.bag, thing.slot)
	if CursorHasItem() and C_PaperDollInfo.CursorCanGoInSlot(id) then PickupInventoryItem(id) else ClearCursor() end
end

-- ---- figures ------------------------------------------------------------------------------------------------------------------
-- The game works them out and writes them into a row of ours (.Label, .Value, the tooltip). In a fight some are kept from
-- addons: then the row keeps what it said before.
local function Work(row, stat, unit)
	row:Show()
	local value = PAPERDOLL_STATINFO[stat.stat].updateFunc(row, unit, stat.id)
	row.worth = row:IsShown() and value ~= stat.hideAt
	row.Label:SetText((row.Label:GetText() or ""):gsub(":%s*$", ""))
end

-- give(key): the row for a figure. Back come the groups: { name, rows }.
function M.Figures(give)
	local groups = {}
	for i, category in ipairs(PAPERDOLL_STATCATEGORIES) do
		local unit = category.unit or "player"
		if unit == "player" or UnitExists(unit) then
			local rows = {}
			for j, stat in ipairs(category.stats) do
				if PAPERDOLL_STATINFO[stat.stat] and (not stat.showFunc or stat.showFunc()) then
					local row = give(i .. stat.stat .. j)
					pcall(Work, row, stat, unit)
					if row.worth then rows[#rows + 1] = row end
				end
			end
			if #rows > 0 then groups[#groups + 1] = { name = unit == "pet" and L["Pet: %s"]:format(category.categoryName) or category.categoryName, rows = rows } end
		end
	end
	return groups
end

-- ---- lists: { header, open, turn } or { name, says, icon, part, color, tip or fill(), link, act, marked, quiet } ------------------------------------------------
local function Standing(faction)
	local friend = C_GossipInfo.GetFriendshipReputation(faction.factionID)
	if friend and friend.friendshipFactionID and friend.friendshipFactionID > 0 then
		return friend.reaction, friend.reactionThreshold, friend.nextThreshold, friend.standing, "rep"
	end
	local r = faction.reaction
	local top = r == MAX_REPUTATION_REACTION
	return GetText("FACTION_STANDING_LABEL" .. r, UnitSex("player")), faction.currentReactionThreshold, not top and faction.nextReactionThreshold or nil, faction.currentStanding,
		r <= 2 and "bad" or r == 3 and "warn" or r == 4 and "neutral" or "rep"
end

function M.Standings()
	local list = {}
	for i = 1, C_Reputation.GetNumFactions() do
		local faction = C_Reputation.GetFactionDataByIndex(i)
		if faction and faction.isHeader and not faction.isHeaderWithRep then
			list[#list + 1] = { header = faction.name, open = not faction.isCollapsed, turn = function()
				if faction.isCollapsed then C_Reputation.ExpandFactionHeader(i) else C_Reputation.CollapseFactionHeader(i) end
			end }
		elseif faction then
			local word, low, high, now, color = Standing(faction)
			local more = high and high > low
			list[#list + 1] = { name = faction.name, says = more and ("%s  %s / %s"):format(word, BreakUpLargeNumbers(now - low), BreakUpLargeNumbers(high - low)) or word,
				part = more and (now - low) / (high - low) or 1, color = color, tip = faction.description, hint = L["Click: show it on the reputation line"], marked = faction.isWatched,
				war = faction.atWarWith, act = function() C_Reputation.SetWatchedFactionByIndex(faction.isWatched and 0 or i) end }
		end
	end
	return list
end

function M.Skills()
	local list = {}
	for i = 1, C_SkillInfo.GetNumSkillLines() do
		local skill = C_SkillInfo.GetSkillLineInfo(i)
		if skill and skill.parentSkillLineID == 0 and (skill.isHeader and skill.skillID or skill.skillLineCategoryID) ~= CLASS_SKILLS then
			if skill.isHeader then
				list[#list + 1] = { header = skill.name, open = not skill.isCollapsed, turn = function()
					if skill.isCollapsed then C_SkillInfo.ExpandSkillHeader(i) else C_SkillInfo.CollapseSkillHeader(i) end
				end }
			else
				local more = skill.modifier ~= 0 and (" (%+d)"):format(skill.modifier) or ""
				list[#list + 1] = { name = skill.name, says = skill.maxRank > 1 and ("%d%s / %d"):format(skill.rank, more, skill.maxRank) or "", part = skill.maxRank > 0 and skill.rank / skill.maxRank or 0, color = "mana", tip = skill.description }
			end
		end
	end
	return list
end

function M.Currencies()
	local list = {}
	for i = 1, C_CurrencyInfo.GetCurrencyListSize() do
		local own = C_CurrencyInfo.GetCurrencyListInfo(i)
		if own and own.isHeader then
			list[#list + 1] = { header = own.name, open = own.isHeaderExpanded, turn = function() C_CurrencyInfo.ExpandCurrencyList(i, not own.isHeaderExpanded) end }
		elseif own then
			local most = own.maxQuantity > 0 and own.maxQuantity or nil
			local got = own.useTotalEarnedForMaxQty and own.totalEarned or own.quantity
			list[#list + 1] = { name = own.name, icon = own.iconFileID, says = BreakUpLargeNumbers(own.quantity) .. (most and " / " .. BreakUpLargeNumbers(most) or ""),
				part = most and math.min(1, got / most), color = most and "neutral" or nil, quiet = own.isTypeUnused or own.quantity == 0,
				link = C_CurrencyInfo.GetCurrencyListLink(i), fill = function() GameTooltip:SetCurrencyToken(i) end }
		end
	end
	return list
end

-- Statistics come in groups, some with groups of their own. Folded ones are not even asked for.
local unfolded = {}
function M.Statistics()
	local roots, children, list = {}, {}, {}
	local source, order = GetStatisticsCategoryList(), {}
	for key, id in pairs(source) do
		if type(key) == "number" and id then order[#order + 1] = key end
	end
	table.sort(order)
	for _, key in ipairs(order) do
		local _, parent = GetCategoryInfo(source[key])
		local into = roots
		if parent ~= -1 then
			children[parent] = children[parent] or {}
			into = children[parent]
		end
		into[#into + 1] = source[key]
	end
	if roots[1] and unfolded[roots[1]] == nil then unfolded[roots[1]] = true end
	local function Add(id, depth)
		list[#list + 1] = { header = GetCategoryInfo(id), open = unfolded[id] or false, depth = depth, turn = function()
			unfolded[id] = not unfolded[id]
			M.DrawCharacter()
		end }
		if not unfolded[id] then return end
		for i = 1, GetCategoryNumAchievements(id) do
			local quantity, skip, stat = GetStatistic(id, i)
			if not skip and stat then
				local none = not quantity or quantity == "" or quantity == "--" or tonumber(quantity) == 0
				list[#list + 1] = { name = select(2, GetAchievementInfo(stat)) or "...", says = none and "0" or tonumber(quantity) and BreakUpLargeNumbers(tonumber(quantity)) or quantity, quiet = none, depth = depth }
			end
		end
		for _, child in ipairs(children[id] or {}) do Add(child, depth + 1) end
	end
	for _, id in ipairs(roots) do Add(id, 0) end
	return list
end

-- ---- equipment sets ---------------------------------------------------------------------------------------------------------------
function M.Sets()
	local list = {}
	for _, id in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
		local name, icon, _, worn, all, on, _, lost = C_EquipmentSet.GetEquipmentSetInfo(id)
		list[#list + 1] = { id = id, name = name, icon = icon, worn = worn, lost = lost > 0,
			says = worn and L["Worn"] or lost > 0 and L["%d missing"]:format(lost) or L["%d of %d worn"]:format(on, all) }
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

function M.WearSet(id)
	if C_EquipmentSet.EquipmentSetContainsLockedItems(id) or UnitCastingInfo("player") then return K:Print(L["Not right now."]) end
	C_EquipmentSet.UseEquipmentSet(id)
end

-- What is worn now becomes the set; places the set leaves alone stay left alone.
function M.SaveSet(id)
	C_EquipmentSet.ClearIgnoredSlotsForSave()
	for slot, ignored in pairs(C_EquipmentSet.GetIgnoredSlots(id)) do
		if ignored then C_EquipmentSet.IgnoreSlotForSave(slot) end
	end
	C_EquipmentSet.SaveEquipmentSet(id)
	C_EquipmentSet.ClearIgnoredSlotsForSave()
end

-- false: there is no room for another one.
function M.NewSet(name)
	if C_EquipmentSet.GetNumEquipmentSets() >= MAX_EQUIPMENT_SETS_PER_PLAYER then return false end
	C_EquipmentSet.ClearIgnoredSlotsForSave()
	C_EquipmentSet.CreateEquipmentSet(name, GetInventoryItemTexture("player", 16) or GetInventoryItemTexture("player", 5))
	return true
end
