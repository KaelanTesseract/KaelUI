-- The professions and their recipes, read into plain lists for CraftWindow.lua, and the making of things.
local _, M = ...
local K = KaelUI
local L = K.L

local HOUR, DAY = 3600, 86400
local COLORS = { [0] = "fire", [1] = "neutral", [2] = "rep", [3] = "muted" } -- (orange, yellow, green, grey: the odds of a skill point)
local fixed = {} -- [recipe] = what never changes about it
local recipes = {}
local makes = {} -- [item] = the recipe that makes it
local run -- what is being made: { left, all, length, ends }

-- ---- professions -------------------------------------------------------------------------------------------------------------------
function M.Professions()
	local list = {}
	for _, index in pairs({ GetProfessions() }) do
		local name, icon, rank, most, spells, offset, line = GetProfessionInfo(index)
		local own = { name = name, icon = icon, rank = rank, most = most, line = line, abilities = {}, order = index }
		for i = 1, spells or 0 do
			local spell = C_SpellBook.GetSpellBookItemInfo(offset + i, Enum.SpellBookSpellBank.Player)
			if spell and spell.spellID then
				if C_TradeSkillUI.CanTradeSkillShowCraftingUI(spell.spellID) then own.spell = own.spell or spell.spellID
				elseif not spell.isPassive then own.abilities[#own.abilities + 1] = { id = spell.spellID, name = spell.name, icon = spell.iconID } end
			end
		end
		list[#list + 1] = own
	end
	table.sort(list, function(a, b) return a.order < b.order end)
	return list
end

-- The open profession: its line, name, skill and the most of it; nil when none is.
function M.OpenProfession()
	local own = C_TradeSkillUI.GetBaseProfessionInfo()
	if own and (own.professionID or 0) ~= 0 then return own.professionID, own.professionName, own.skillLevel, own.maxSkillLevel end
end

-- Somebody else's recipes, or a vendor's: those stay in the game's window.
function M.ForeignCraft()
	if M.craftLink then return true end -- (one was just clicked in the chat; whose it is, the game knows a moment later)
	return C_TradeSkillUI.IsTradeSkillLinked() or C_TradeSkillUI.IsTradeSkillGuild() or C_TradeSkillUI.IsTradeSkillGuildMember() or C_TradeSkillUI.IsNPCCrafting()
		or C_TradeSkillUI.IsRuneforging() or false
end

-- ---- recipes ---------------------------------------------------------------------------------------------------------------------------
local function Fixed(id, info)
	local own = fixed[id]
	if own then return own end
	local plan = C_TradeSkillUI.GetRecipeSchematic(id, false)
	own = { needs = {}, item = plan.outputItemID, least = plan.quantityMin or 1, most = plan.quantityMax or 1, enchant = plan.recipeType == Enum.TradeskillRecipeType.Enchant }
	for _, slot in ipairs(plan.reagentSlotSchematics) do
		local first = slot.reagents[1]
		if slot.required and first and first.itemID then own.needs[#own.needs + 1] = { item = first.itemID, count = slot.quantityRequired } end
	end
	if own.item then
		makes[own.item] = makes[own.item] or id
		local _, _, _, slot = C_Item.GetItemInfoInstant(own.item)
		own.slot = slot and slot ~= "" and slot ~= "INVTYPE_NON_EQUIP_IGNORE" and _G[slot] or nil
	end
	local category = info.categoryID and C_TradeSkillUI.GetCategoryInfo(info.categoryID)
	own.part = category and category.name or L["Other"]
	own.order = category and category.uiOrder or 999
	fixed[id] = own
	return own
end

-- One the game knows but the player doesn't.
function M.PlainRecipe(id, info)
	return { id = id, missing = true, name = info.name, icon = info.icon, skill = info.unlockedRecipeLevel or 0, own = Fixed(id, info) }
end

function M.ReadCrafts()
	if C_TradeSkillUI.IsDataSourceChanging() then return end
	recipes = {}
	if not M.OpenProfession() then return end
	for _, id in ipairs((C_TradeSkillUI.GetAllRecipeIDs or C_TradeSkillUI.GetFilteredRecipeIDs)()) do
		local info = C_TradeSkillUI.GetRecipeInfo(id)
		if info and info.learned and not info.isDummyRecipe and not info.isGatheringRecipe and not info.isRecraft then
			local own = Fixed(id, info)
			recipes[#recipes + 1] = { id = id, name = info.name, icon = info.icon, hard = info.relativeDifficulty or 3, points = info.canSkillUp and info.numSkillUps or 0, grey = info.maxTrivialLevel,
				favorite = info.favorite, count = C_TradeSkillUI.GetCraftableCount(id) or 0, many = info.canCreateMultiple, verb = info.alternateVerb, able = info.craftable and not info.disabled,
				why = info.disabled and info.disabledReason or nil, quality = own.item and C_Item.GetItemQualityByID(own.item), own = own }
		end
	end
end

function M.CraftColor(recipe) return COLORS[recipe.hard] or "muted" end

function M.CraftSlots()
	local list, had = {}, {}
	for _, recipe in ipairs(recipes) do
		local slot = recipe.own.slot
		if slot and not had[slot] then had[slot], list[#list + 1] = true, slot end
	end
	table.sort(list)
	return list
end

function M.FindCraft(id)
	for _, recipe in ipairs(recipes) do if recipe.id == id then return recipe end end
end

function M.CraftOf(item) return makes[item] and M.FindCraft(makes[item]) end

-- What it brings: { cost, sale, profit, lacks = the first thing without a price, old = when the oldest of the prices was seen }.
function M.CraftWorth(recipe)
	local worth, own = { cost = 0 }, recipe.own
	for _, need in ipairs(own.needs) do
		local price, when = M.PriceOf(need.item)
		if not price then
			worth.cost, worth.lacks = nil, need.item
			break
		end
		worth.cost = worth.cost + price * need.count
		if when then worth.old = math.min(worth.old or when, when) end
	end
	if own.item then
		local sale, when = M.SaleOf(own.item, (own.least + own.most) / 2)
		worth.sale = sale
		if when then worth.old = math.min(worth.old or when, when) end
		if sale and worth.cost then worth.profit = sale - worth.cost elseif not sale then worth.lacks = worth.lacks or own.item end
	end
	return worth
end

-- The parts of the list: { name, entries }. ask: words, make, points, slot, profit.
function M.CraftParts(ask)
	local parts, by, favorites = {}, {}, { name = L["Favorites"], order = -1, entries = {} }
	local function Fits(recipe)
		if ask.make and recipe.count == 0 or ask.points and (recipe.hard == 3 or recipe.points == 0) or ask.slot and recipe.own.slot ~= ask.slot then return false end
		if not ask.words or K.Lower(recipe.name):find(ask.words, 1, true) then return true end
		for _, need in ipairs(recipe.own.needs) do -- (also by what goes into it)
			local name = C_Item.GetItemInfo(need.item)
			if name and K.Lower(name):find(ask.words, 1, true) then return true end
		end
		return false
	end
	local function Before(a, b)
		if a.hard ~= b.hard then return a.hard < b.hard end
		if a.name == b.name then return a.id < b.id end
		return a.name < b.name
	end
	if ask.profit then
		local all = { name = L["Most profit first"], entries = {} }
		for _, recipe in ipairs(recipes) do
			if Fits(recipe) then
				recipe.profit = M.CraftWorth(recipe).profit
				all.entries[#all.entries + 1] = recipe
			end
		end
		table.sort(all.entries, function(a, b)
			local x, y = a.profit or -math.huge, b.profit or -math.huge
			if x == y then return Before(a, b) end
			return x > y
		end)
		return #all.entries > 0 and { all } or {}
	end
	for _, recipe in ipairs(recipes) do
		if Fits(recipe) then
			local part = favorites
			if not recipe.favorite then
				part = by[recipe.own.part]
				if not part then
					part = { name = recipe.own.part, order = recipe.own.order, entries = {} }
					by[recipe.own.part], parts[#parts + 1] = part, part
				end
			end
			part.entries[#part.entries + 1] = recipe
		end
	end
	if #favorites.entries > 0 then parts[#parts + 1] = favorites end
	for _, part in ipairs(parts) do table.sort(part.entries, Before) end
	table.sort(parts, function(a, b)
		if a.order == b.order then return a.name < b.name end
		return a.order < b.order
	end)
	return parts
end

-- ---- words about one ---------------------------------------------------------------------------------------------------------------------
function M.PointWords(recipe)
	if recipe.hard == 3 or recipe.points == 0 then return L["No more skill points"] end
	local words = recipe.hard == 0 and L["Always a skill point"] or recipe.hard == 1 and L["Often a skill point"] or L["Seldom a skill point"]
	if recipe.points > 1 then words = words .. " (" .. recipe.points .. ")" end
	if recipe.grey and recipe.grey > 0 then words = words .. ", " .. L["none from %d on"]:format(recipe.grey) end
	return words
end

function M.Span(seconds)
	if seconds >= DAY then return L["%d d %d h"]:format(seconds / DAY, seconds % DAY / HOUR) end
	if seconds >= HOUR then return L["%d h %d min"]:format(seconds / HOUR, seconds % HOUR / 60) end
	if seconds >= 60 then return L["%d min %d sec"]:format(seconds / 60, seconds % 60) end
	return L["%d sec"]:format(math.ceil(seconds))
end

function M.CraftWait(recipe)
	local wait, days, charges, most = C_TradeSkillUI.GetRecipeCooldown(recipe.id)
	if most and most > 0 and charges and charges > 0 then return L["Charges: %d of %d"]:format(charges, most), true end
	if not wait or wait <= 0 then return nil, true end
	if days and wait <= DAY then return L["Ready again at midnight"], false end
	return L["Ready again in %s"]:format(M.Span(wait)), false
end

function M.CraftTools(recipe)
	local words, met = {}, true
	for _, own in ipairs(C_TradeSkillUI.GetRecipeRequirements(recipe.id) or {}) do
		words[#words + 1] = own.name
		met = met and own.met
	end
	return #words > 0 and table.concat(words, ", ") or nil, met
end

function M.CraftText(recipe)
	local text = C_TradeSkillUI.GetRecipeDescription(recipe.id, {})
	return text and text ~= "" and text or nil
end

-- What may be enchanted: { guid, name, link }.
function M.EnchantTargets(recipe)
	local list = {}
	for _, guid in ipairs(C_TradeSkillUI.GetEnchantItems(recipe.id, {}) or {}) do
		local link = C_Item.GetItemLinkByGUID(guid)
		if link then list[#list + 1] = { guid = guid, name = link:match("%[(.-)%]") or link, link = link } end
	end
	return list
end

-- ---- making: only after a click -------------------------------------------------------------------------------------------------------------
-- Why it can't be made now, or nil.
function M.CraftHurdle(recipe)
	if recipe.why or not recipe.able then return recipe.why or L["This can't be made right now."] end
	local wait, ready = M.CraftWait(recipe)
	if not ready then return wait end
	local tools, met = M.CraftTools(recipe)
	if not met then return L["You need: %s"]:format(tools) end
	if recipe.count == 0 then return L["Materials are missing."] end
end

function M.MakeCraft(recipe, count, guid)
	count = math.max(1, math.min(count, recipe.many and recipe.count or 1))
	if guid and not C_TradeSkillUI.CanStoreEnchantInItem(guid) then count = 1 end -- (only scrolls take one after the other)
	run = { all = count, left = count }
	if guid then
		local place = C_Item.GetItemLocation(guid)
		if not place then run = nil return end
		return C_TradeSkillUI.CraftEnchant(recipe.id, count, {}, place)
	end
	C_TradeSkillUI.CraftRecipe(recipe.id, count, {})
end

-- The game casts once for each: how many are left, and how long that takes.
function M.CraftCast()
	if not run then return end
	local _, _, _, from, to = UnitCastingInfo("player")
	if not from or issecretvalue(from) then return end
	run.left = math.min(run.all, (C_TradeSkillUI.GetRemainingRecasts() or 0) + 1)
	run.length, run.ends = (to - from) / 1000, to / 1000
end

function M.StopCraft() run = nil end

function M.CraftRun()
	if not run or not run.ends then return end
	local rest = run.ends - GetTime() + (run.left - 1) * run.length
	if rest < -2 then run = nil return end
	return run.all - run.left + 1, run.all, math.max(0, rest)
end
