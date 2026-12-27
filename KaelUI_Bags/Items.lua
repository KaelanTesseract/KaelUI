-- What is in the bags, and which group each thing belongs to.
local _, B = ...
local K = KaelUI
local L = K.L

local HEARTHSTONE = 6948
B.KEYS = Enum.BagIndex.Keyring
local PROFESSION = Enum.BagIndex.ReagentBag

-- The groups in their order (the names are translated when shown: the language is known only then). class: the game's item classes that belong there.
local GROUPS = {
	{ key = "new", name = "New" },
	{ key = "home", name = "Hearthstone" },
	{ key = "use", name = "Consumables", class = { 0 } },
	{ key = "quest", name = "Quest", class = { 12 } },
	{ key = "set", name = "Equipment sets" },
	{ key = "weapon", name = "Weapons", class = { 2 } },
	{ key = "armor", name = "Armor", class = { 4 } },
	{ key = "ammo", name = "Ammunition", class = { 6, 11 } },
	{ key = "reagent", name = "Reagents", class = { 5 } },
	{ key = "trade", name = "Trade goods", class = { 3, 7, 8 } },
	{ key = "recipe", name = "Recipes", class = { 9 } },
	{ key = "bag", name = "Bags", class = { 1 } },
	{ key = "misc", name = "Miscellaneous" },
	{ key = "junk", name = "Junk" },
}
local groupOfClass = {}
for _, group in ipairs(GROUPS) do
	for _, class in ipairs(group.class or {}) do groupOfClass[class] = group.key end
end

-- ---- new things: glowing and at the top for some minutes ----------------------------------------------------------
-- The game marks a thing as new until the mouse was on it, even across a /reload. So only the moment counts at which it was
-- first seen marked, and what is marked already when the game starts isn't new.
local since = {} -- item ID -> when it came
local ready = false

local function EachMarked(run)
	for _, bag in ipairs(B.Bags()) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			if C_NewItems.IsNewItem(bag, slot) then run(bag, slot) end
		end
	end
end

function B.ForgetNew()
	EachMarked(C_NewItems.RemoveNewItem)
	since, ready = {}, true
end

-- Whenever something changed in the bags.
function B.NoteNew()
	if not ready then return end
	EachMarked(function(bag, slot)
		local info = C_Container.GetContainerItemInfo(bag, slot)
		if not info then return end
		since[info.itemID] = GetTime()
		C_NewItems.RemoveNewItem(bag, slot) -- (noted; the next one of its kind starts anew)
	end)
end

-- Marks the new ones among what was read; returns the seconds until the next one isn't any more.
local function MarkNew(items)
	local time, now, soonest = K:GetDB("Bags").fresh * 60, GetTime(), nil
	for _, item in ipairs(items) do
		local came = since[item.info.itemID]
		local left = came and came + time - now or 0
		item.fresh = left > 0
		if item.fresh then soonest = math.min(soonest or left, left) end
	end
	return soonest
end

-- ---- reading ----------------------------------------------------------------------------------------------------
-- An item is { bag, slot, info, class, quest, set, words }, info as the game gives it; an empty slot has no info.
function B.Describe(item)
	local info = item.info
	local _, kind, subkind, _, _, class = C_Item.GetItemInfoInstant(info.itemID)
	item.class = class
	item.words = ((info.itemName or "") .. " " .. (kind or "") .. " " .. (subkind or "")):lower()
	return item
end

local function Read(bag, slot, bank)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not info then return { bag = bag, slot = slot, bank = bank } end
	local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
	return B.Describe({ bag = bag, slot = slot, bank = bank, info = info, quest = quest and (quest.isQuestItem or quest.questID ~= nil) or false,
		set = C_Container.GetContainerItemEquipmentSetInfo(bag, slot) or false })
end

-- The bags worn: the backpack, the bags, and the one for crafting materials.
function B.Bags()
	local bags = {}
	for bag = 0, NUM_BAG_SLOTS do bags[#bags + 1] = bag end
	if PROFESSION and C_Container.GetContainerNumSlots(PROFESSION) > 0 then bags[#bags + 1] = PROFESSION end
	return bags
end

function B.HasKeys()
	return B.KEYS ~= nil and C_ActionBar.ShouldShowKeyring() or false
end

-- slots: every slot in order; items: the full ones; free/total: of the bags that take anything; hole: the first of those free.
function B.NewFind() return { slots = {}, items = {}, names = {}, free = 0, total = 0 } end

-- Adds a bag; read(slot) gives what's in a slot.
function B.AddBag(found, bag, name, size, plain, read)
	found.names[bag] = name
	if plain then found.total = found.total + size end
	for slot = 1, size do
		local item = read(slot)
		found.slots[#found.slots + 1] = item
		if item.info then
			found.items[#found.items + 1] = item
		elseif plain then
			found.free = found.free + 1
			found.hole = found.hole or item
		end
	end
end

function B.Scan(bags, bank)
	local found = B.NewFind()
	for _, bag in ipairs(bags or B.Bags()) do
		local _, family = C_Container.GetContainerNumFreeSlots(bag)
		B.AddBag(found, bag, C_Container.GetBagName(bag), C_Container.GetContainerNumSlots(bag), (family or 0) == 0 and bag ~= PROFESSION,
			function(slot) return Read(bag, slot, bank) end)
	end
	if not bank then found.soonest = MarkNew(found.items) end
	return found
end

-- ---- stacks of the same thing: one picture with the whole number ---------------------------------------------------
-- Returns the items, those that stack as one: the smallest stack, which is then the one used up first, with their total.
local function Together(items)
	local list, first = {}, {}
	for _, item in ipairs(items) do
		local id = item.info.itemID
		local other = first[id]
		if (C_Item.GetItemMaxStackSizeByID(id) or 1) <= 1 then
			list[#list + 1] = item
		elseif not other then
			first[id] = { at = #list + 1, item = item, total = item.info.stackCount }
			list[#list + 1] = item
		else
			other.total = other.total + item.info.stackCount
			local was = other.item.info
			if was.isLocked and not item.info.isLocked or was.isLocked == item.info.isLocked and item.info.stackCount < was.stackCount then
				other.item = item
				list[other.at] = item
			end
		end
	end
	for _, one in pairs(first) do one.item.total = one.total end
	return list
end

-- ---- sections ---------------------------------------------------------------------------------------------------
local function GroupOf(item)
	if item.fresh then return "new" end
	if item.info.itemID == HEARTHSTONE then return "home" end
	if item.info.quality == 0 then return "junk" end
	if item.quest then return "quest" end
	if item.set then return "set" end
	return groupOfClass[item.class] or "misc"
end

local function Before(a, b)
	local x, y = a.info, b.info
	if (x.quality or 1) ~= (y.quality or 1) then return (x.quality or 1) > (y.quality or 1) end
	if x.itemName ~= y.itemName then return (x.itemName or "") < (y.itemName or "") end
	if x.stackCount ~= y.stackCount then return x.stackCount > y.stackCount end
	if a.bag ~= b.bag then return a.bag < b.bag end
	return a.slot < b.slot
end

local function ByKind(found, together)
	local byGroup, sections = {}, {}
	for _, item in ipairs(together and Together(found.items) or found.items) do
		local key = GroupOf(item)
		byGroup[key] = byGroup[key] or {}
		table.insert(byGroup[key], item)
	end
	for _, group in ipairs(GROUPS) do
		local items = byGroup[group.key]
		if items then
			table.sort(items, Before)
			sections[#sections + 1] = { key = group.key, name = L[group.name], items = items }
		end
	end
	sections[#sections + 1] = { key = "free", name = L["Free"], items = {}, free = found.free, hole = found.hole }
	return sections
end

local function ByBag(found)
	local byBag, sections = {}, {}
	for _, item in ipairs(found.slots) do
		local section = byBag[item.bag]
		if not section then
			section = { key = "bag" .. item.bag, name = found.names[item.bag] or L["Bag"], items = {} }
			byBag[item.bag] = section
			sections[#sections + 1] = section
		end
		section.items[#section.items + 1] = item
	end
	return sections
end

-- What a window shows, as sections { key, name, items }: by kind, by bag, or all in one. By bag, every slot is where it is;
-- otherwise the stacks of a thing stand together, if wanted.
function B.Sections(found, view, together)
	if view == "bags" then return ByBag(found) end
	if view ~= "all" then return ByKind(found, together) end
	local items = found.slots
	if together then
		items = Together(found.items)
		for _, item in ipairs(found.slots) do
			if not item.info then items[#items + 1] = item end
		end
	end
	return { { key = "all", items = items } }
end

function B.KeySection()
	local section = { key = "keys", name = L["Keys"], items = {} }
	for slot = 1, GetKeyRingSize() do section.items[slot] = Read(B.KEYS, slot) end
	return section
end
