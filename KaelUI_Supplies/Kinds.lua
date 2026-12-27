-- What kind of consumable a thing is, and which kinds a character wants on the bar. Everything of a chosen kind in the bags is
-- shown by itself. The game's own kinds don't tell food from drink or healing from mana: the name of the spell behind it does.
local _, S = ...
local K = KaelUI

local SUB = Enum.ItemConsumableSubclass
local BY_KIND = { [SUB.Potion] = "potion", [SUB.Elixir] = "elixir", [SUB.Flasksphials] = "elixir", [SUB.Scroll] = "scroll", [SUB.Fooddrink] = "food",
	[SUB.Itemenhancement] = "weapon", [SUB.ItemenhancementTemporary] = "weapon", [SUB.Bandage] = "bandage" }
local SPELLS = { { 433, "food" }, { 430, "drink" }, { 441, "heal" }, { 437, "mana" }, { 746, "bandage" } } -- (one spell of each name)
local STONES = {} -- (a warlock's healthstones, a mage's mana stones)
for _, id in ipairs({ 5512, 5511, 5509, 5510, 9421, 19004, 19005, 19006, 19007, 19008, 19009, 19010, 19011, 19012, 19013 }) do STONES[id] = "heal" end
for _, id in ipairs({ 5514, 5513, 8007, 8008 }) do STONES[id] = "mana" end

-- In the order of the bar; on: shown until someone chooses otherwise.
S.KINDS = {
	{ key = "food", name = "Food", on = true }, { key = "drink", name = "Drink", on = true }, { key = "heal", name = "Healing potions and healthstones", on = true },
	{ key = "mana", name = "Mana potions", on = true }, { key = "potion", name = "Other potions", on = true }, { key = "elixir", name = "Elixirs and flasks", on = true },
	{ key = "bandage", name = "Bandages", on = true }, { key = "scroll", name = "Scrolls" }, { key = "weapon", name = "Oils, stones and poisons for weapons" },
	{ key = "other", name = "Other consumables" }, { key = "use", name = "Hearthstone and other things to use" },
}
local place = {}
for i, kind in ipairs(S.KINDS) do place[kind.key] = i end

local spells -- (their names, in the game's language)
local function BySpell(id)
	if not spells then
		spells = {}
		for _, spell in ipairs(SPELLS) do
			local name = C_Spell.GetSpellName(spell[1])
			if name then spells[name] = spells[name] or spell[2] end
		end
	end
	return spells[C_Item.GetItemSpell(id) or ""]
end

S.asked = {} -- (items whose data the game was asked for, once)
local known = {} -- item -> kind; false: nothing to use up
function S.KindOf(id)
	if known[id] ~= nil then return known[id] end
	if not C_Item.IsItemDataCachedByID(id) then
		if not S.asked[id] then
			S.asked[id] = true
			C_Item.RequestLoadItemDataByID(id)
		end
		return false
	end
	local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
	local kind = STONES[id]
	if not kind and class == Enum.ItemClass.Consumable then
		kind = BySpell(id) or BY_KIND[subclass] or "other"
	elseif not kind and class ~= Enum.ItemClass.Weapon and class ~= Enum.ItemClass.Armor and class ~= Enum.ItemClass.Recipe and class ~= Enum.ItemClass.Container then
		kind = C_Item.GetItemSpell(id) and "use"
	end
	known[id] = kind or false
	return known[id]
end

local function Own()
	local all, guid = K:GetDB("Supplies").kinds, UnitGUID("player")
	if type(rawget(all, guid)) ~= "table" then all[guid] = {} end
	return all[guid]
end

function S.Wants(key)
	local own = rawget(Own(), key)
	if own ~= nil then return own end
	return S.KINDS[place[key]].on == true
end

function S.Toggle(key)
	local on = S.Wants(key)
	Own()[key] = not on
	S.Changed()
end

-- What the bags hold of each kind: the best first. all: also the kinds nobody wants.
function S.Things(all)
	local list, seen, level = {}, {}, UnitLevel("player")
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id and not seen[id] then
				seen[id] = true
				local kind = S.KindOf(id)
				if kind and (all or S.Wants(kind)) then
					local needs = select(5, C_Item.GetItemInfo(id)) or 0
					if needs <= level then list[#list + 1] = { id = id, kind = kind, place = place[kind], needs = needs } end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.place ~= b.place then return a.place < b.place end
		if a.needs ~= b.needs then return a.needs > b.needs end
		return a.id > b.id
	end)
	return list
end
