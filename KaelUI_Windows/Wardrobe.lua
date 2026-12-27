-- Toys, appearances and sets, read into the same plain lists as mounts and pets (Mounts.lua). own.how: what can be done with such a one.
local _, M = ...
local L = KaelUI.L

local function Newest(a, b)
	if a.order ~= b.order then return a.order > b.order end
	return a.id > b.id
end
local function ByName(a, b)
	if a.name ~= b.name then return a.name < b.name end
	return a.id < b.id
end

-- ---- toys ----------------------------------------------------------------------------------------------------------------------------------
local TOY = {}

function TOY.Details(own)
	local words, data = {}, C_TooltipInfo.GetToyByItemID(own.id)
	for i, line in ipairs(data and data.lines or {}) do
		local text = line.leftText
		if i > 1 and text and not issecretvalue(text) and text:find("%S") then words[#words + 1] = text end
	end
	local fault
	if own.have then
		local start, long = C_Item.GetItemCooldown(own.id)
		if not issecretvalue(start) and start and start > 0 and long > 1.5 then
			fault = L["Can be used again in %s."]:format(M.Span(math.max(1, start + long - GetTime())))
		elseif not own.usable then
			fault = L["You can't use this here."]
		elseif InCombatLockdown() then
			fault = L["Toys can't be used from here in a fight."]
		end
	end
	return nil, table.concat(words, "\n"), "", fault
end
function TOY.Like(own) C_ToyBox.SetIsFavorite(own.id, not own.favorite) end
function TOY.Take(own) C_ToyBox.PickupToyBoxItem(own.id) end
function TOY.Use(own) if own.new then C_ToyBoxInfo.ClearFanfare(own.id) end end -- (using it is the secure button's)

-- The game counts toys only as its filter shows them: when the page opens it goes back to the start.
function M.OpenToys()
	if not C_ToyBoxInfo.IsUsingDefaultFilters() then C_ToyBoxInfo.SetDefaultFilters() end
	C_ToyBox.SetFilterString("")
	C_ToyBox.ForceToyRefilter()
end

function M.ReadToys()
	local list = {}
	for i = 1, C_ToyBox.GetNumFilteredToys() do
		local id = C_ToyBox.GetToyFromIndex(i)
		if id and id > 0 then
			local _, name, icon, favorite, new = C_ToyBox.GetToyInfo(id)
			local have = PlayerHasToy(id)
			if name then list[#list + 1] = { how = TOY, id = id, name = name, icon = icon, favorite = favorite, have = have, usable = have and C_ToyBox.IsToyUsable(id) or false, new = have and new } end
		end
	end
	table.sort(list, ByName)
	return list
end

-- ---- appearances -----------------------------------------------------------------------------------------------------------------------------
local LOOK = {}
local ARMOR = { Head = 1, Shoulder = 3, Shirt = 4, Chest = 5, Waist = 6, Legs = 7, Feet = 8, Wrist = 9, Hands = 10, Back = 15, Tabard = 19 }
local kinds -- { { id, name, slot }, ... } in the game's order

function M.LookKinds()
	if kinds then return kinds end
	kinds = {}
	for key, id in pairs(Enum.TransmogCollectionType) do
		local name, weapon, _, main, _, ranged = C_TransmogCollection.GetCategoryInfo(id)
		if name and (weapon or ARMOR[key]) then kinds[#kinds + 1] = { id = id, name = name, slot = ARMOR[key] or main and 16 or ranged and 18 or 17 } end
	end
	table.sort(kinds, function(a, b) return a.id < b.id end)
	return kinds
end

function M.LookKind(id)
	for _, kind in ipairs(M.LookKinds()) do if kind.id == id then return kind end end
	return M.LookKinds()[1]
end

local function Place(kind) return { slotID = kind.slot, type = Enum.TransmogType.Appearance, modification = Enum.TransmogModification.Main } end

function M.ReadLooks(kind)
	local list = {}
	for _, look in ipairs(kind and C_TransmogCollection.GetCategoryAppearances(kind.id, Place(kind)) or {}) do
		if not look.isHideVisual then
			list[#list + 1] = { how = LOOK, id = look.visualID, kind = kind, favorite = look.isFavorite, have = look.isCollected, usable = look.isCollected and look.isUsable, order = look.uiOrder or 0,
				fresh = look.isCollected and C_TransmogCollection.IsNewAppearance(look.visualID) }
		end
	end
	table.sort(list, Newest)
	return list
end

-- Names and pictures are asked for only when they are needed: there can be a thousand of them.
function LOOK.Know(own)
	if own.items then return end
	own.items = C_TransmogCollection.GetAppearanceSources(own.id, own.kind.id, Place(own.kind)) or {}
	local best
	for _, item in ipairs(own.items) do if not best or item.isCollected and not best.isCollected then best = item end end
	own.source = nil
	own.item = best and best.sourceID
	own.name = best and best.name or ""
	own.quality = best and best.quality
	own.icon = own.item and C_TransmogCollection.GetSourceIcon(own.item)
	own.useError = best and best.useError
end

local function From(item)
	if item.sourceType == 1 then
		local drop = (C_TransmogCollection.GetAppearanceSourceDrops(item.sourceID) or {})[1]
		if drop then return drop.encounter .. ", " .. drop.instance end
	end
	return item.sourceType and _G["TRANSMOG_SOURCE_" .. item.sourceType]
end

function LOOK.Details(own)
	LOOK.Know(own)
	local source, others = "", {}
	for _, item in ipairs(own.items) do
		if item.sourceID == own.item then source = From(item) or "" elseif item.name and #others < 5 then others[#others + 1] = item.name end
	end
	return nil, source, #others > 0 and L["Also from: %s"]:format(table.concat(others, ", ")) or "", own.sure or own.have and not own.usable and own.useError or nil
end

-- One whose only item could still be given back loses that as a favorite: the game asks first, so do we.
function LOOK.Like(own)
	if not own.favorite and M.lookAsked ~= own.id then
		LOOK.Know(own)
		local firm = false
		for _, item in ipairs(own.items) do
			local info = C_TransmogCollection.GetAppearanceInfoBySource(item.sourceID)
			if info and info.sourceIsCollectedPermanent then firm = true end
		end
		if not firm then
			M.lookAsked = own.id
			return L["As a favorite you can no longer return or trade it. Click the star again if that is all right."]
		end
	end
	M.lookAsked = nil
	C_TransmogCollection.SetIsAppearanceFavorite(own.id, not own.favorite)
end

-- ---- sets ------------------------------------------------------------------------------------------------------------------------------------
local SET = {}

function M.ReadSets()
	local list, known = {}, {}
	local function Add(set, base)
		if not set or known[set.setID] then return end
		known[set.setID] = true
		local all, have = C_TransmogSets.GetSetPrimaryAppearances(set.setID) or {}, 0
		for _, piece in ipairs(all) do if piece.collected then have = have + 1 end end
		local more = set.description and set.description ~= "" and set.description
		list[#list + 1] = { how = SET, id = set.setID, name = more and ("%s (%s)"):format(set.name, more) or set.name, label = set.label, favorite = C_TransmogSets.GetIsFavorite(set.setID), have = set.collected,
			begun = not set.collected and have > 0, usable = set.validForCharacter ~= false, pieces = all, got = have, order = (base or set).uiOrder or 0 }
	end
	for _, set in ipairs(C_TransmogSets.GetBaseSets() or {}) do
		Add(set)
		for _, other in ipairs(C_TransmogSets.GetVariantSets(set.setID) or {}) do Add(other, set) end
	end
	table.sort(list, Newest)
	return list
end

function SET.Know(own)
	if own.icon then return end
	local best = 100
	for _, piece in ipairs(own.pieces) do -- (the head stands for the set, else what comes next)
		local info = C_TransmogCollection.GetSourceInfo(piece.appearanceID)
		if info and (info.invType or 99) < best then
			best = info.invType or 99
			own.icon = C_TransmogCollection.GetSourceIcon(piece.appearanceID)
		end
	end
end
function SET.Details(own) return nil, own.label or "", L["%d of %d pieces"]:format(own.got, #own.pieces), nil end
function SET.Like(own) C_TransmogSets.SetIsFavorite(own.id, not own.favorite) end
SET.incomplete = true -- (can be a favorite before it is whole)
