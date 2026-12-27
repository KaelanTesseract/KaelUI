-- Pole, weapons, lures and the game's settings for the time of fishing. What was in the hands and how the game was set is saved, so it comes back
-- even after a crash.
local _, F = ...
local K = KaelUI

local MAIN, OFF = INVSLOT_MAINHAND, INVSLOT_OFFHAND
local TRIES, AGAIN = 10, 0.5

-- item -> { how much it adds, the skill it asks for }
local POLES = { [6256] = { 0, 0 }, [12225] = { 3, 1 }, [6365] = { 5, 10 }, [6367] = { 20, 100 }, [19022] = { 25, 100 }, [19970] = { 35, 300 } }

function F.DB() return K:GetDB("Fishing") end

-- ---- the pole ---------------------------------------------------------------------------------------------------------------
local function IsPole(id)
	local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
	return class == Enum.ItemClass.Weapon and subclass == Enum.ItemWeaponSubclass.Fishingpole
end

-- One that isn't in the list: what its tooltip says it adds to the skill.
local function Adds(id, skill)
	if POLES[id] then return POLES[id][1] end
	local tip, most = C_TooltipInfo.GetItemByID(id), 0
	for _, line in ipairs(tip and tip.lines or {}) do
		local text = line.leftText
		if text and not issecretvalue(text) and text:find(skill.name, 1, true) then most = math.max(most, tonumber(text:match("%+(%d+)")) or 0) end
	end
	return most
end

function F.PoleInHand()
	local id = GetInventoryItemID("player", MAIN)
	return id ~= nil and IsPole(id)
end

local function BestPole(skill)
	local best, most
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and IsPole(info.itemID) and skill.rank >= (POLES[info.itemID] or POLES[6256])[2] then
				local adds = Adds(info.itemID, skill)
				if not most or adds > most then best, most = info.hyperlink, adds end
			end
		end
	end
	return best, most
end

-- ---- the weapons --------------------------------------------------------------------------------------------------------------
local last = {} -- what was in the hands when no pole was
local function Saved() return K:GetShared("FishHands") end

local function Look()
	if not F.PoleInHand() then last.main, last.off = GetInventoryItemLink("player", MAIN), GetInventoryItemLink("player", OFF) end
end
-- (A pole takes both hands, and the game tells of one after the other: looked at once both are done.)
local looking = false
function F.HandsChanged()
	if looking then return end
	looking = true
	C_Timer.After(0.3, function() looking = false; Look() end)
end
F.LookAtHands = Look

local function Same(link, slot)
	local worn = GetInventoryItemID("player", slot)
	return worn ~= nil and worn == C_Item.GetItemInfoInstant(link)
end

-- Pole in hand; false: there is none.
function F.TakePole(skill)
	local guid = UnitGUID("player")
	if not F.PoleInHand() then
		local pole = BestPole(skill)
		if not pole then return false end
		Look()
		Saved()[guid] = { main = last.main, off = last.off }
		C_Item.EquipItemByName(pole, MAIN)
	elseif not Saved()[guid] and last.main then
		Saved()[guid] = { main = last.main, off = last.off }
	end
	return true
end

function F.KeepHands() Saved()[UnitGUID("player")] = nil end

local tries, returning = 0, false
local function GiveBack()
	local guid = UnitGUID("player")
	local hands = Saved()[guid]
	if not hands or F.on then returning = false return end
	if UnitIsDeadOrGhost("player") then returning = false return end -- (again when alive: F.WeaponsBack)
	local open = false
	for _, hand in ipairs({ { hands.main, MAIN }, { hands.off, OFF } }) do
		local link, slot = hand[1], hand[2]
		if link and not Same(link, slot) and C_Item.GetItemCount(link) > 0 then
			open = true
			C_Item.EquipItemByName(link, slot)
		end
	end
	tries = tries + 1
	if not open or tries >= TRIES then
		returning = false
		Saved()[guid] = nil
	else -- (looked at once more: the second hand is free only when the pole is gone)
		C_Timer.After(AGAIN, function() K:AfterCombat(GiveBack) end)
	end
end

function F.Returning() return returning end
function F.WeaponsBack()
	if returning or F.on or not Saved()[UnitGUID("player")] then return end
	returning, tries = true, 0
	K.Safe(GiveBack)
end

-- ---- lures and food ------------------------------------------------------------------------------------------------------------
-- By what using a thing does: how much it adds to the skill.
local LURES = { [8087] = 25, [8088] = 50, [8532] = 50, [1331725] = 60, [8090] = 75, [9092] = 75, [8089] = 100 }
local FOODS = { [1249502] = 3, [1249505] = 5, [1249508] = 8, [1249511] = 12, [1249514] = 18, [1249517] = 25 }
local FED = 1249521 -- (the effect of all this food)
local NEEDS = { [6530] = 50, [6811] = 50, [291005] = 50, [6532] = 100, [7307] = 100, [6533] = 100 } -- lure -> the skill it asks for

-- What the bags hold of them, the strongest first: { id, adds, count }.
F.lures, F.foods = {}, {}
-- And what can be opened, clams and trunks: only the first, with how many there are of all: { id, count, place }.
F.opens = {}
local function Locked(bag, slot) -- (a lockbox: that takes a key or a rogue)
	local tip = C_TooltipInfo.GetBagItem(bag, slot)
	for _, line in ipairs(tip and tip.lines or {}) do
		if not issecretvalue(line.leftText) and line.leftText == LOCKED then return true end
	end
	return false
end

function F.ReadBags(skill)
	local seen = {}
	F.lures, F.foods, F.opens = {}, {}, {}
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id and info.hasLoot and not Locked(bag, slot) then
				local first = F.opens[1] or { id = id, count = 0, place = bag .. " " .. slot }
				F.opens[1] = first
				first.count = first.count + (info.stackCount or 1)
			end
			if id and not seen[id] then
				seen[id] = true
				local _, spell = C_Item.GetItemSpell(id)
				local lure, food = LURES[spell or 0], FOODS[spell or 0]
				if lure and skill.rank >= (NEEDS[id] or 0) then F.lures[#F.lures + 1] = { id = id, adds = lure, count = C_Item.GetItemCount(id) } end
				if food then F.foods[#F.foods + 1] = { id = id, adds = food, count = C_Item.GetItemCount(id) } end
			end
		end
	end
	for _, list in ipairs({ F.lures, F.foods }) do
		table.sort(list, function(a, b)
			if a.adds ~= b.adds then return a.adds > b.adds end
			return a.id < b.id
		end)
	end
end

-- Seconds the lure on the pole still lasts, and the food.
function F.LureLeft()
	for _, one in ipairs(C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot.MainHand) or {}) do
		if one.hasEnchant and one.enchantType == Enum.ItemEnchantType.Temporary then return one.timeLeft / 1000 end
	end
	return 0
end
-- And how much the food adds (0 when the game doesn't tell).
-- (Outside fights only; where the game keeps effects secret or refuses the question, nothing is said.)
function F.FoodLeft()
	if InCombatLockdown() then return 0 end
	local told, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, FED)
	if not told or issecretvalue(aura) or not aura then return 0 end
	local ends = aura.expirationTime
	if issecretvalue(ends) or not ends then return 0 end
	local points = aura.points
	local adds = not issecretvalue(points) and type(points) == "table" and points[1] or 0
	return math.max(0, ends - GetTime()), not issecretvalue(adds) and adds or 0
end

-- The lure the key puts on, only where the settings say so ("click": never by itself): when none is on, and for "need" when something
-- would get away here without it.
function F.WantsLure(skill)
	local how = F.DB().lure
	local lure = (how == "best" or how == "need") and F.lures[1] or how == "weak" and F.lures[#F.lures] or nil
	if not lure or F.LureLeft() > 0 then return end
	local zone = how == "need" and F.zones[F.Here() or 0]
	if zone and skill.all >= zone.sure then return end
	return lure.id
end

-- ---- the game's settings -------------------------------------------------------------------------------------------------------
local REEL = { SoftTargetInteract = "3", SoftTargetInteractArc = "2", SoftTargetInteractRange = "30" } -- (the interact key finds the bobber wherever it floats)
local SOUND = { Sound_EnableAllSound = "1", Sound_EnableSFX = "1", Sound_SFXVolume = "1", Sound_MusicVolume = "0", Sound_AmbienceVolume = "0" }
local LOOT = { autoLootDefault = "1" }

local function Kept() return K:GetShared("FishGame") end
function F.SetGame()
	local db, kept = F.DB(), Kept()
	for _, set in ipairs({ REEL, db.sound and SOUND or {}, db.loot and LOOT or {} }) do
		for name, value in pairs(set) do
			local now = C_CVar.GetCVar(name)
			if now ~= nil and now ~= value then
				if kept[name] == nil then kept[name] = now end
				C_CVar.SetCVar(name, value)
			end
		end
	end
end
function F.ResetGame()
	local kept = Kept()
	for name, value in pairs(kept) do C_CVar.SetCVar(name, value) end
	wipe(kept)
end
