-- Transmog: the slots of the outfit looked at, what can be put into them, and the figure that wears it. The window is MogWindow.lua.
local _, M = ...
local L = KaelUI.L

local options = {} -- [slot] = which of its kinds of weapon is looked at (one hand, two hands ...)
local lastKind = {} -- [slot] = the kind of weapon looked at last
local NONE = 0 -- (no appearance)

function M.ForgetMog() options, lastKind = {}, {} end

-- ---- slots --------------------------------------------------------------------------------------------------------------------
function M.MogSlots()
	local list = {}
	local places = { [Enum.TransmogOutfitSlotPosition.Left] = "left", [Enum.TransmogOutfitSlotPosition.Right] = "right", [Enum.TransmogOutfitSlotPosition.Bottom] = "bottom" }
	for _, group in ipairs(C_TransmogOutfitInfo.GetSlotGroupInfo() or {}) do
		for i, part in ipairs({ group.appearanceSlotInfo, group.illusionSlotInfo }) do
			for _, info in ipairs(part) do
				list[#list + 1] = { key = info.slot .. "/" .. info.type, slot = info.slot, type = info.type, kind = info.collectionType, name = info.slotName:upper(), id = (C_PaperDollInfo.GetInventorySlotInfo(info.slotName)), second = info.isSecondary,
					light = i == 2, place = places[group.position] }
			end
		end
	end
	return list
end

-- What a slot can hold several of: { type, name } each, and the one looked at.
function M.MogOptions(own)
	local list, some = {}, { C_TransmogOutfitInfo.GetOptionsForSlot(own.slot) }
	for i = 1, 2 do
		for _, option in ipairs(some[i] or {}) do if option.enabled then list[#list + 1] = option end end
	end
	local function Find(kind) for _, option in ipairs(list) do if option.type == kind then return option end end end
	local now = Find(options[own.slot]) or Find(C_TransmogOutfitInfo.GetEquippedSlotOptionFromTransmogSlot(own.slot)) or list[1]
	return list, now and now.type or Enum.TransmogOutfitSlotOption.None, now
end
function M.SetMogOption(own, kind) options[own.slot], lastKind[own.slot] = kind, nil end

local function Option(own) return (select(2, M.MogOptions(own))) end
function M.MogInfo(own) return C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(own.slot, own.type, Option(own)) end

local function Place(own) return { slotID = own.id, type = own.type, modification = own.second and Enum.TransmogModification.Secondary or Enum.TransmogModification.Main } end

-- ---- kinds of weapon ----------------------------------------------------------------------------------------------------------
function M.MogKinds(own)
	local list, option = {}, Option(own)
	for _, id in pairs(Enum.TransmogCollectionType) do
		local info = C_TransmogOutfitInfo.GetCollectionInfoForSlotAndOption(own.slot, option, id)
		if info and info.isWeapon then list[#list + 1] = { id = id, name = info.name, light = info.canHaveIllusions } end
	end
	table.sort(list, function(a, b) return a.id < b.id end)
	return list
end

local function Weapon(own) -- the look an enchantment is on
	local info = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(own.slot, Enum.TransmogType.Appearance, Option(own))
	return info and info.transmogID ~= NONE and C_TransmogCollection.GetAppearanceSourceInfo(info.transmogID) and info.transmogID or nil
end

function M.MogKind(own)
	if not own.light and own.kind and own.kind ~= Enum.TransmogCollectionType.None then return own.kind end
	local kinds = M.MogKinds(own)
	local function Fits(id) for _, kind in ipairs(kinds) do if kind.id == id then return id end end end
	local source = Weapon(own)
	local found = not own.light and Fits(lastKind[own.slot]) or source and Fits(C_TransmogCollection.GetAppearanceSourceInfo(source).category)
	if found then return found, kinds end
	for _, kind in ipairs(kinds) do if not own.light or kind.light then return kind.id, kinds end end
	return kinds[1] and kinds[1].id, kinds
end
function M.SetMogKind(own, kind) lastKind[own.slot] = kind end

-- ---- looks --------------------------------------------------------------------------------------------------------------------
local ORDER = { "isCollected", "isUsable", "isFavorite", "canDisplayOnPlayer", "isHideVisual", "hasActiveRequiredHoliday" }
local function Before(a, b) -- (as the game sorts them)
	for _, key in ipairs(ORDER) do
		local x, y = a[key] or false, b[key] or false
		if x ~= y then return x end
	end
	if a.uiOrder and b.uiOrder and a.uiOrder ~= b.uiOrder then return a.uiOrder > b.uiOrder end
	return (a.sourceID or a.visualID) > (b.sourceID or b.visualID)
end

function M.MogLooks(own, kind)
	local list = {}
	if not kind then return list end
	for _, look in ipairs((own.light and C_TransmogCollection.GetIllusions(kind) or not own.light and C_TransmogCollection.GetCategoryAppearances(kind, Place(own), Option(own))) or {}) do
		if look.isUsable and look.isCollected or look.alwaysShowItem then list[#list + 1] = look end
	end
	table.sort(list, Before)
	return list
end

-- The thing that gives a look: the first one had and usable; and the names of all that do.
function M.MogSource(own, kind, look)
	if own.light then return look.sourceID, { (C_TransmogCollection.GetIllusionStrings(look.sourceID)) } end
	local best, names = nil, {}
	for _, item in ipairs(C_TransmogCollection.GetAppearanceSources(look.visualID, kind, Place(own)) or {}) do
		if item.isCollected and item.name then names[#names + 1] = item.name end
		if not item.useErrorType and (not best or item.isCollected and not best.isCollected or item.isCollected == best.isCollected and (item.quality or 0) > (best.quality or 0)) then best = item end
	end
	return best and best.sourceID, names, best and best.quality
end

-- What is in the slot: the look's id, if it is one of a list.
function M.MogWorn(own)
	local info = M.MogInfo(own)
	local kinds = Enum.TransmogOutfitDisplayType
	if not info or info.displayType == kinds.Unassigned or info.displayType == kinds.Equipped or info.transmogID == NONE then return end
	if own.light then return info.transmogID, info.hasPending end
	local source = C_TransmogCollection.GetAppearanceSourceInfo(info.transmogID)
	return source and source.itemAppearanceID, info.hasPending
end

function M.PutMog(own, source)
	local kinds = Enum.TransmogOutfitDisplayType
	local hidden
	if own.light then hidden = C_TransmogCollection.IsSpellItemEnchantmentHiddenVisual(source) else hidden = C_TransmogCollection.IsAppearanceHiddenVisual(source) end
	C_TransmogOutfitInfo.SetPendingTransmog(own.slot, own.type, Option(own), source, hidden and kinds.Hidden or kinds.Assigned)
end
function M.PutMogKind(own, what) C_TransmogOutfitInfo.SetPendingTransmog(own.slot, own.type, Option(own), NONE, Enum.TransmogOutfitDisplayType[what]) end

-- As it was; of two shoulders that go together, both.
function M.RevertMog(own)
	local info = M.MogInfo(own)
	if not info or not info.hasPending then return end
	local option, api = Option(own), C_TransmogOutfitInfo
	api.RevertPendingTransmog(own.slot, own.type, option)
	local both = api.GetLinkedSlotInfo(own.slot)
	if own.light or not both or own.slot ~= both.primarySlotInfo.slot or api.GetSecondarySlotState(own.slot, option) then return end
	local other = both.secondarySlotInfo
	api.RevertPendingTransmog(other.slot, own.type, option)
	local a, b = M.MogInfo(own), api.GetViewedOutfitSlotInfo(other.slot, other.type, option)
	if a and b and a.transmogID ~= b.transmogID then api.SetSecondarySlotState(own.slot, option, true) end
end

-- ---- the figure ---------------------------------------------------------------------------------------------------------------
-- What it wears: [inventory slot] = { look, second look, light }.
local function Worn(slots)
	local list = {}
	for _, own in ipairs(slots) do
		local info = M.MogInfo(own)
		if info then
			local at = list[own.id] or { NONE, NONE, NONE, name = own.name }
			list[own.id] = at
			at[own.light and 3 or own.second and 2 or 1] = info.transmogID or NONE
		end
	end
	for _, own in ipairs(slots) do -- (the second shoulder, while both go together)
		local both = not own.light and not own.second and C_TransmogOutfitInfo.GetLinkedSlotInfo(own.slot)
		if both and both.primarySlotInfo.slot == own.slot then
			local info = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(both.secondarySlotInfo.slot, both.secondarySlotInfo.type, Option(own))
			if info then list[own.id][2] = info.transmogID or NONE end
		end
	end
	return list
end

function M.DressMog(figure, slots, chosen)
	local worn = Worn(slots)
	local far = chosen and chosen.name == "RANGEDSLOT"
	function figure.Put()
		for id, at in pairs(worn) do
			local isFar, hand = at.name == "RANGEDSLOT", at.name == "MAINHANDSLOT" or at.name == "SECONDARYHANDSLOT"
			local shown = not (isFar and not far) and not (hand and far)
			local now = shown and table.concat(at, "/", 1, 3) or "off"
			if figure.on[id] ~= now then
				figure.on[id] = now
				if at[1] == NONE or not shown then
					if shown or hand then figure:UndressSlot(id) end
				else
					local info = ItemUtil.CreateItemTransmogInfo(at[1], at[2], at[3])
					if at.name == "MAINHANDSLOT" then info:ConfigureSecondaryForMainHand(false) end
					figure:SetItemTransmogInfo(info, not isFar and id or nil)
				end
			end
		end
	end
	if not figure.there or figure.far ~= far then
		figure.there, figure.far, figure.on, figure.loading = true, far, {}, true
		figure:SetUnit("player", false, PlayerUtil.ShouldUseNativeFormInModelScene())
		figure.Turn()
	end
	figure.Put()
end

-- ---- the small models ---------------------------------------------------------------------------------------------------------
local function Light(model, strength)
	model:SetAutoDress(false)
	model:SetLight(true, { omnidirectional = false, point = CreateVector3D(-1, 1, -1), ambientIntensity = strength, ambientColor = CreateColor(1, 1, 1), diffuseIntensity = 0, diffuseColor = CreateColor(1, 1, 1) })
end

-- One look on a model: armor on the player's own body, a weapon alone.
function M.MogModel(parent)
	local model = CreateFrame("DressUpModel", nil, parent)
	Light(model, 1.05)
	local camera
	local function Aim() if camera then Model_ApplyUICamera(model, camera) end end
	model:SetScript("OnModelLoaded", Aim)
	function model.Show1(own, kind, look, source)
		local base = not own.light and TransmogUtil.GetWardrobeModelSetupData(own.name)
		if base then
			if model.base ~= own.name then
				model.base = own.name
				model:SetUseTransmogSkin(TransmogUtil.GetUseTransmogSkin(own.name))
				model:SetUseTransmogChoices(base.useTransmogChoices)
				model:SetObeyHideInTransmogFlag(base.obeyHideInTransmogFlag)
				model:SetUnit("player", false, PlayerUtil.ShouldUseNativeFormInModelScene())
				for slot, on in pairs(base.slots) do if on then model:TryOn(TransmogUtil.GetWardrobeModelSetupGearData(slot)) end end
				model:SetKeepModelOnHide(true)
			end
			camera = C_TransmogCollection.GetAppearanceCameraID(look.visualID, own.second and 0 or own.name == "SHOULDERSLOT" and C_TransmogOutfitInfo.GetSecondarySlotState(own.slot, Option(own)) and 1 or nil)
			if not look.canDisplayOnPlayer or not source then model:UndressSlot(own.id) else model:TryOn(source) end
		else
			model.base = nil
			if own.light then -- (on the weapon it is for)
				local weapon = Weapon(own)
				local info = weapon and C_TransmogCollection.GetAppearanceSourceInfo(weapon)
				if not info or not info.canHaveIllusion then
					weapon = C_TransmogOutfitInfo.GetIllusionDefaultIMAIDForCollectionType(kind)
					info = weapon and C_TransmogCollection.GetAppearanceSourceInfo(weapon)
				end
				if not info then return model:ClearModel() end
				camera = C_TransmogCollection.GetAppearanceCameraIDBySource(weapon)
				model:SetItemAppearance(info.itemAppearanceID, look.visualID, info.itemSubclass)
			else
				camera = C_TransmogCollection.GetAppearanceCameraID(look.visualID)
				if look.canDisplayOnPlayer then model:SetItemAppearance(look.visualID) else model:ClearModel() end
			end
		end
		Aim()
	end
	return model
end

-- A whole set on the player's body. set: { looks } or { list = as the game keeps it }.
function M.MogSetModel(parent)
	local model = CreateFrame("DressUpModel", nil, parent)
	Light(model, 1)
	model:FreezeAnimation(0, 0, 0)
	model:SetPosition(model:TransformCameraSpaceToModelSpace(CreateVector3D(0, 0, -0.25)):GetXYZ())
	local now
	local function Put()
		if not now then return end
		if now.list then for slot, info in ipairs(now.list) do model:SetItemTransmogInfo(info, slot) end end
		for _, source in ipairs(now) do model:TryOn(source) end
	end
	model:SetScript("OnModelLoaded", Put)
	function model.Show1(set)
		now = set
		model:SetUnit("player", false, PlayerUtil.ShouldUseNativeFormInModelScene())
		Put()
	end
	return model
end

-- ---- sets ---------------------------------------------------------------------------------------------------------------------
function M.MogSets()
	local list = {}
	for _, set in ipairs(C_TransmogSets.GetAvailableSets() or {}) do
		local own = { id = set.setID, name = set.name, more = set.description or set.label, favorite = set.favorite, whole = set.collected, order = set.uiOrder or 0, looks = {} }
		for _, piece in ipairs(C_TransmogSets.GetSetPrimaryAppearances(set.setID) or {}) do
			own.looks[#own.looks + 1] = piece.appearanceID
			own.have, own.all = (own.have or 0) + (piece.collected and 1 or 0), (own.all or 0) + 1
		end
		list[#list + 1] = own
	end
	table.sort(list, function(a, b)
		if a.favorite ~= b.favorite then return a.favorite or false end
		if a.whole ~= b.whole then return a.whole or false end
		if a.order ~= b.order then return a.order > b.order end
		return a.id > b.id
	end)
	return list
end

function M.MogKept()
	local list = {}
	for _, id in ipairs(C_TransmogCollection.GetCustomSets()) do
		local name, icon = C_TransmogCollection.GetCustomSetInfo(id)
		list[#list + 1] = { id = id, name = name, icon = icon, kept = true, looks = { list = C_TransmogCollection.GetCustomSetItemTransmogInfoList(id) } }
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

-- Keeps what the figure wears as a set of one's own; returns why not.
function M.KeepMog(name, figure)
	if name == "" or not C_TransmogCollection.IsValidCustomSetName(name) then return L["This name isn't allowed."] end
	if #C_TransmogCollection.GetCustomSets() >= C_TransmogCollection.GetNumMaxCustomSets() then return L["No more looks can be kept."] end
	for _, set in ipairs(M.MogKept()) do if set.name == name then return L["There is one with this name already."] end end
	local list, icon = figure:GetItemTransmogInfoList(), nil
	for _, info in ipairs(list) do
		local source = not icon and info.appearanceID ~= NONE and C_TransmogCollection.GetAppearanceSourceInfo(info.appearanceID)
		icon = icon or source and source.icon
	end
	if not icon then return L["There is nothing to keep yet."] end
	C_TransmogCollection.NewCustomSet(name, icon, list)
end
