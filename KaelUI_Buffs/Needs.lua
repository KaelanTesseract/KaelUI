-- What is missing: buffs of one's own class, something on the weapon, food, the pet. Read outside fights only: in a fight the
-- game keeps effects secret. Every spell is known by one number and found by its name, so any rank counts.
local _, B = ...
local K = KaelUI
local L = K.L

-- spells: any of them will do; casts: which of them a click may cast (all, unless given). off: only if someone wants it.
-- pick: one of several is a matter of taste, the one cast last is offered again.
local CLASS = {
	PRIEST = { { "fortitude", { 1243, 21562 }, 1 }, { "innerfire", { 588 } }, { "spirit", { 14752, 27681 }, 1 }, { "shadow", { 976, 27683 }, 1, off = true } },
	MAGE = { { "intellect", { 1459, 23028 }, 1 }, { "armor", { 7302, 6117, 168, 30482 }, pick = true } },
	DRUID = { { "mark", { 1126, 21849 }, 1 }, { "omen", { 16864 } }, { "thorns", { 467 }, off = true } },
	WARRIOR = { { "shout", { 6673 }, off = true } },
	HUNTER = { { "aspect", { 13165, 13163, 13161, 20043, 34074, 5118, 13159 }, pick = true, name = "An aspect" }, { "trueshot", { 19506 } } },
	PALADIN = { { "blessing", { 19740, 19742, 20217, 1038, 19977, 20911, 25782, 25894, 25898, 25895, 25890, 25899 }, 6, pick = true, name = "A blessing" },
		{ "aura", { 465, 7294, 19746, 19876, 19888, 19891, 20218 }, pick = true, name = "An aura" }, { "fury", { 25780 }, off = true } },
	SHAMAN = { { "shield", { 324, 408510, 52127, 974 }, 3, pick = true, name = "An elemental shield" } },
	WARLOCK = { { "armor", { 706, 28176, 687 }, pick = true } },
}
local IMBUES = { SHAMAN = { 8232, 8024, 8033, 8017, 51730 } }
local PETS = { HUNTER = { 883 }, WARLOCK = { 688, 697, 712, 691, 30146 } }
local REVIVE_PET = 982
local LIGHTNING, WATER, EARTHLIVING = 324, 408510, 51730 -- (Forever has its own number for Water Shield)
-- What these shields and Earth Shield are to the game, all ranks (their effects have the same numbers).
local RANKS = { [LIGHTNING] = { 324, 325, 905, 945, 8134, 10431, 10432 }, [WATER] = { 408510, 52127, 24398, 33736 }, [974] = { 974, 32593, 32594 } }
local HEALING_TREE = 374 -- (a shaman's Restoration, as a skill line)
local FLASKS = { 17626, 17627, 17628, 17629 } -- (their effects; any other is learned from the bags)
local NO_USE = {} -- elixirs nobody wants before a fight: breathing, walking on water, seeing demons and undead
for _, id in ipairs({ 5996, 18294, 8827, 9154, 9233, 3828 }) do NO_USE[id] = true end
local SACRIFICED = { 18789, 18790, 18791, 18792 } -- (a warlock's pet given away for one of these)
local WELL_FED, EATING = 19705, 433
local HAND, OFF_HAND = 16, 17
local SHARP, BLUNT = {}, {} -- stones for edges, stones for maces
for _, id in ipairs({ 2862, 2863, 2871, 7964, 12404 }) do SHARP[id] = true end
for _, id in ipairs({ 3239, 3240, 3241, 7965, 12643 }) do BLUNT[id] = true end

local book = {} -- name -> { id, icon, helpful }: what the player can cast
B.drinks = {}
B.kinds = {} -- what may be reminded of here: { key, name, icon, off, spells = { names }, casts = { names } }

local function DB() return K:GetDB("Remind") end
local function Class() return (select(2, UnitClass("player"))) end
local function Own(where)
	local all, class = DB()[where], Class()
	if type(rawget(all, class)) ~= "table" then all[class] = {} end
	return all[class]
end

function B.Wants(kind)
	local own = rawget(Own("kinds"), kind.key)
	if own ~= nil then return own end
	return not kind.off
end
function B.Toggle(kind)
	Own("kinds")[kind.key] = not B.Wants(kind)
	B.Look()
end

-- ---- the spell book -------------------------------------------------------------------------------------------------
local function Names(ids, most)
	local names = {}
	for i, id in ipairs(ids) do
		if most and i > most then break end
		local name = C_Spell.GetSpellName(id)
		if name then names[#names + 1] = name end
	end
	return names
end

B.Names = Names

local function Add(kind)
	B.kinds[#B.kinds + 1] = kind
	return kind
end

-- A shaman with most talents in Restoration.
local function Heals()
	if Class() ~= "SHAMAN" then return false end
	local config = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(C_SpecializationInfo.GetActiveSpecGroup())
	local info = config and C_Traits.GetConfigInfo(config)
	local tree = info and info.treeIDs[1]
	local ids, last, healing = {}, nil, nil
	for _, show in ipairs(tree and C_Traits.GetGroupDisplayInfoByTreeID(tree) or {}) do
		ids[#ids + 1] = show.groupID
		if show.skillLineID == HEALING_TREE then healing = show.groupID end
		if not last or show.orderIndex > last.orderIndex then last = show end
	end
	if #ids == 0 then return false end
	healing = healing or last.groupID -- (the last of the three)
	local spent, most = 0, 0
	for _, own in ipairs(C_Traits.GetGroupCurrencyInfo(config, ids) or {}) do
		local points = own.currencyInfos[1] and own.currencyInfos[1].spent or 0
		if own.traitNodeGroupID == healing then spent = points else most = math.max(most, points) end
	end
	return spent > most
end

-- After learning something, too.
function B.ReadBook()
	book = {}
	B.heals = Heals()
	local bank, seen = Enum.SpellBookSpellBank.Player, {}
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		if info and not info.shouldHide then
			for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
				if item and item.itemType == Enum.SpellBookItemType.Spell and item.spellID and not item.isPassive and not C_SpellBook.IsSpellBookItemLowRank(slot, bank) then
					book[item.name] = { id = item.spellID, icon = item.iconID, helpful = C_SpellBook.IsSpellBookItemHelpful(slot, bank) }
				end
			end
		end
	end
	B.kinds = {}
	for _, one in ipairs(CLASS[Class()] or {}) do
		local spells, casts = Names(one[2]), Names(one[2], one[3])
		local first
		for _, name in ipairs(casts) do first = first or book[name] and name end
		if first then
			Add({ key = one[1], name = one.name and L[one.name] or first, icon = book[first].icon, off = one.off, spells = spells, casts = casts, pick = one.pick })
		end
		for _, name in ipairs(spells) do seen[name] = true end
	end
	local imbues = Names(IMBUES[Class()] or {})
	for _, name in ipairs(imbues) do seen[name] = true end
	Add({ key = "weapon", name = L["Something on the weapon"], icon = 135250, casts = imbues, pick = true })
	Add({ key = "food", name = C_Spell.GetSpellName(WELL_FED) or L["Food"], icon = 136000 })
	Add({ key = "flask", name = L["Flask"], icon = 134842 })
	Add({ key = "elixir", name = L["Elixir"], icon = 134812 })
	local pets = Names(PETS[Class()] or {})
	for _, name in ipairs(pets) do
		seen[name] = true
		if book[name] and not B.kinds.pet then B.kinds.pet = Add({ key = "pet", name = L["The pet"], icon = book[name].icon, casts = pets, pick = true }) end
	end
	-- Whatever else is good for somebody: for those who want it.
	local more = {}
	for name, spell in pairs(book) do
		if spell.helpful and not seen[name] then more[#more + 1] = { key = "spell:" .. name, name = name, icon = spell.icon, off = true, spells = { name }, casts = { name }, extra = true } end
	end
	table.sort(more, function(a, b) return a.name < b.name end)
	for _, kind in ipairs(more) do Add(kind) end
end

-- What was cast last of several is what a click offers again.
function B.Remember(id)
	local name = id and not issecretvalue(id) and C_Spell.GetSpellName(id)
	if not name then return end
	for key, drunk in pairs(B.drinks) do
		if drunk[name] then Own("last")[key] = name end
	end
	for _, kind in ipairs(B.kinds) do
		for _, cast in ipairs(kind.pick and kind.casts or {}) do
			if cast == name then Own("last")[kind.key] = name end
		end
	end
end

-- The one shield that will do, if it isn't a matter of what was cast last.
local function TheShield()
	local want = DB().shield
	local id = (want == "water" or want == "talents" and B.heals) and WATER or want == "lightning" and LIGHTNING
	local name = id and C_Spell.GetSpellName(id)
	return name and book[name] and name or nil
end

local function Cast(kind)
	if kind.key == "shield" and TheShield() then return TheShield() end
	if kind.key == "weapon" and B.heals then -- Windfury is nothing for a healer: Earthliving, else an oil
		local name = C_Spell.GetSpellName(EARTHLIVING)
		return name and book[name] and name or nil
	end
	local last = rawget(Own("last"), kind.key)
	if last and book[last] then return last end
	for _, name in ipairs(kind.casts or {}) do if book[name] then return name end end
end
-- For a fight: which of a shaman's shields to cast, the numbers of all that will do, and its picture.
function B.FightShield()
	if Class() ~= "SHAMAN" then return end
	for _, kind in ipairs(B.kinds) do
		local cast = kind.key == "shield" and B.Wants(kind) and Cast(kind)
		if cast then
			local ids, only = { book[cast].id }, TheShield()
			for _, id in ipairs({ LIGHTNING, WATER, 974 }) do
				if not only or C_Spell.GetSpellName(id) == only then
					for _, rank in ipairs(RANKS[id]) do ids[#ids + 1] = rank end
				end
			end
			return cast, ids, book[cast].icon
		end
	end
end
-- For others: the first of these one knows, or the one of its kind cast last. And its picture.
function B.Castable(key, casts) return Cast({ key = key, casts = casts }) end
function B.IconOf(name) return book[name] and book[name].icon end

-- ---- what is there -------------------------------------------------------------------------------------------------
-- name -> { left, whole } in seconds (left: nothing if it doesn't end). Nothing at all while the game keeps them secret.
local function Effects()
	local list = {}
	for i = 1, 80 do
		local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not aura then break end
		if issecretvalue(aura) or issecretvalue(aura.name) or issecretvalue(aura.expirationTime) then return nil end
		local left = aura.expirationTime > 0 and aura.expirationTime - GetTime() or nil
		local had = list[aura.name]
		if not had or had.left and (not left or left > had.left) then list[aura.name] = { left = left, whole = aura.duration } end
	end
	return list
end

-- Seconds when it ends soon; false: fine. (Short effects would always be about to end.)
local function Soon(left, whole)
	local warn = DB().warn * 60
	return left and warn > 0 and left < warn and (whole or 3600) >= 3 * warn and left or false
end

local function Bags(use)
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then use(info.itemID) end
		end
	end
end

local feeds = {} -- item -> whether it makes well fed
local function Feeds(id)
	if feeds[id] == nil then
		local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
		if class ~= Enum.ItemClass.Consumable or subclass ~= Enum.ItemConsumableSubclass.Fooddrink then feeds[id] = false return false end
		local fed, data = (C_Spell.GetSpellName(WELL_FED) or "Well Fed"):lower(), C_TooltipInfo.GetItemByID(id)
		if not data or not C_Item.IsItemDataCachedByID(id) then return false end -- (asked again next time)
		feeds[id] = false
		for _, line in ipairs(data.lines) do
			if line.leftText and not issecretvalue(line.leftText) and line.leftText:lower():find(fed, 1, true) then feeds[id] = true end
		end
	end
	return feeds[id]
end

local function Weapon(slot)
	local id = GetInventoryItemID("player", slot)
	if not id then return end
	local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
	if class ~= Enum.ItemClass.Weapon or subclass == Enum.ItemWeaponSubclass.Fishingpole then return end
	return subclass
end

local function Suits(id, weapon)
	local sub = Enum.ItemWeaponSubclass
	local mace = weapon == sub.Mace1H or weapon == sub.Mace2H
	if SHARP[id] then return not mace and weapon ~= sub.Staff and weapon ~= sub.Unarmed end
	if BLUNT[id] then return mace end
	return true
end

-- The best one in the bags: the one that asks for the highest level.
local function Best(fits)
	local best, most, level = nil, -1, UnitLevel("player")
	Bags(function(id)
		if not fits(id) then return end
		local needs = select(5, C_Item.GetItemInfo(id)) or 0
		if needs <= level and needs > most then best, most = id, needs end
	end)
	return best
end
local function ForWeapon(id)
	local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
	local sub = Enum.ItemConsumableSubclass
	return class == Enum.ItemClass.Consumable and (subclass == sub.Itemenhancement or subclass == sub.ItemenhancementTemporary)
end

local function EnchantLeft(slot)
	for _, one in ipairs(C_Item.GetWeaponEnchantInfo(slot) or {}) do
		if one.hasEnchant and (one.enchantType == Enum.ItemEnchantType.Temporary or one.enchantType == Enum.ItemEnchantType.Imbue) then return one.timeLeft / 1000 end
	end
end

-- Flasks and elixirs: B.drinks[kind][name of the effect] = true, for all that were ever in the bags.
local function Drink(id)
	local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
	local sub = Enum.ItemConsumableSubclass
	if class ~= Enum.ItemClass.Consumable or NO_USE[id] then return end
	local kind = subclass == sub.Flasksphials and "flask" or subclass == sub.Elixir and "elixir"
	local effect = kind and C_Item.GetItemSpell(id)
	if not effect then return end
	B.drinks[kind][effect] = true
	return kind, effect
end

-- Whether a thing is wanted where we are: everywhere, dungeons and raids, or one of them.
local function Here(where)
	if where == "always" then return true end
	local _, place = IsInInstance()
	return place == "party" and where ~= "raid" or place == "raid" and where ~= "dungeon"
end

local check = {}
local function Drinks(kind, there, found)
	if not Here(DB()[kind.key .. "Where"]) then return end
	local last, again = rawget(Own("last"), kind.key), nil
	local best = Best(function(id)
		local own, effect = Drink(id)
		if own == kind.key and effect == last then again = id end
		return own == kind.key
	end)
	if not best then return end
	local soon
	for effect in pairs(B.drinks[kind.key]) do
		local one = there[effect]
		if one then
			soon = Soon(one.left, one.whole)
			if not soon then return end
		end
	end
	found({ item = again or best, left = soon or nil })
end
check.flask = Drinks

-- Some elixirs drive each other out. Seen once (one comes, another goes before its time), the two are never asked for together.
local before, looked = {}, 0 -- (the elixirs there at the last look: effect -> seconds left)
local function Pair(a, b) return a < b and a .. "|" .. b or b .. "|" .. a end
local function LearnRivals(there)
	local now, new = {}, nil
	for effect in pairs(B.drinks.elixir) do
		local one = there[effect]
		if one then
			now[effect] = one.left or 0
			if not before[effect] then new = effect end
		end
	end
	local since = GetTime() - looked
	if new and since < 3 then
		for effect, left in pairs(before) do
			if not now[effect] and left > since + 5 then DB().rivals[Pair(new, effect)] = true end
		end
	end
	before, looked = now, GetTime()
end

-- Every elixir in the bags is asked for by itself, the best first; of those with the same effect only the best.
local function Elixirs(there, found)
	if not Here(DB().elixirWhere) then return end
	local best, list, level = {}, {}, UnitLevel("player")
	Bags(function(id)
		local kind, effect = Drink(id)
		if kind ~= "elixir" then return end
		local needs = select(5, C_Item.GetItemInfo(id)) or 0
		if needs > level or best[effect] and best[effect].needs >= needs then return end
		best[effect] = { item = id, needs = needs, effect = effect }
	end)
	for _, one in pairs(best) do list[#list + 1] = one end
	table.sort(list, function(a, b)
		if a.needs ~= b.needs then return a.needs > b.needs end
		return a.item < b.item
	end)
	local taken = {} -- (what works already or was just asked for)
	for effect in pairs(B.drinks.elixir) do if there[effect] then taken[effect] = true end end
	for _, one in ipairs(list) do
		local own = there[one.effect]
		local soon = own and Soon(own.left, own.whole)
		local free = true
		for other in pairs(taken) do if other ~= one.effect and DB().rivals[Pair(other, one.effect)] then free = false end end
		if free and (not own or soon) then
			taken[one.effect] = true
			found({ item = one.item, left = soon or nil })
		end
	end
end

function check.elixir(kind, there, found)
	for effect in pairs(B.drinks.flask) do if there[effect] then return end end -- (one might drive out the other)
	if DB().elixirs == "one" then return Drinks(kind, there, found) end
	Elixirs(there, found)
end
function check.weapon(kind, _, found)
	local cast = Cast(kind)
	for _, hand in ipairs({ { HAND, Enum.WeaponSlot.MainHand }, { OFF_HAND, Enum.WeaponSlot.OffHand } }) do
		local weapon = Weapon(hand[1])
		if weapon and not (cast and hand[1] == OFF_HAND) then
			local left = EnchantLeft(hand[2])
			local soon = left and Soon(left > 0 and left or nil)
			if not left or soon then
				local item = not cast and Here(DB().oilWhere) and Best(function(id) return ForWeapon(id) and Suits(id, weapon) end)
				if cast then found({ spell = cast, left = soon or nil })
				elseif item then found({ item = item, slot = hand[1], left = soon or nil }) end
			end
		end
	end
end
function check.food(_, there, found)
	if not Here(DB().foodWhere) then return end
	local fed = there[C_Spell.GetSpellName(WELL_FED) or ""]
	local soon = fed and Soon(fed.left, fed.whole)
	if fed and not soon or there[C_Spell.GetSpellName(EATING) or ""] then return end
	local item = Best(Feeds)
	if item then found({ item = item, left = soon or nil }) end
end
function check.pet(kind, there, found)
	for _, name in ipairs(Names(SACRIFICED)) do if there[name] then return end end
	local revive = C_Spell.GetSpellName(REVIVE_PET)
	if UnitExists("pet") then
		local dead = UnitIsDead("pet")
		if not issecretvalue(dead) and dead and revive and book[revive] then found({ spell = revive, free = true }) end
		return
	end
	local cast = Cast(kind)
	if cast then found({ spell = cast, free = true }) end
end
function check.spells(kind, there, found)
	local soon
	local only = kind.key == "shield" and TheShield()
	for _, name in ipairs(only and { only } or kind.spells) do
		local one = there[name]
		if one then
			soon = Soon(one.left, one.whole)
			if not soon then return end
		end
	end
	local cast = Cast(kind)
	if cast then found({ spell = cast, left = soon or nil }) end
end

-- { name, icon, left, spell or item, slot (the weapon it goes on), free (not on oneself) }, in the order of the kinds.
function B.Missing()
	local there, list = Effects(), {}
	if not there then return list end
	B.drinks = DB().drinks
	for _, name in ipairs(Names(FLASKS)) do B.drinks.flask[name] = true end
	LearnRivals(there)
	for _, kind in ipairs(B.kinds) do
		if B.Wants(kind) then
			(check[kind.key] or check.spells)(kind, there, function(need)
				need.key = kind.key
				need.name = need.spell or C_Item.GetItemNameByID(need.item) or kind.name
				need.icon = need.spell and book[need.spell].icon or need.item and C_Item.GetItemIconByID(need.item)
				list[#list + 1] = need
			end)
		end
	end
	return list
end
