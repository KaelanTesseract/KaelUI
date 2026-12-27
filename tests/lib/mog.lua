-- The game's transmog window at the NPC. G.mog: outfits, what is in the slots ([slot] = { id, display, pending }), looks, sets, money asked.
return function(G)
	local W = G.W
	local DISPLAY = { Unassigned = 0, Assigned = 1, Equipped = 2, Hidden = 3 }
	Constants = Constants or {}
	Constants.Transmog = { NoTransmogID = 0, MainHandTransmogIsIndividualWeapon = -1, MainHandTransmogIsPairedWeapon = 0 }
	Enum.TransmogCollectionType = { None = 0, Head = 1, Shoulder = 2, OneHSword = 14, Staff = 21 }
	Enum.TransmogType = { Appearance = 0, Illusion = 1 }
	Enum.TransmogModification = { Main = 0, Secondary = 1 }
	Enum.TransmogSearchType = { Items = 1, BaseSets = 2, UsableSets = 3 }
	Enum.TransmogOutfitDisplayType = DISPLAY
	Enum.TransmogOutfitSlotPosition = { Left = 0, Right = 1, Bottom = 2 }
	Enum.TransmogOutfitSlotOption = { None = 0, OneHandedWeapon = 1, TwoHandedWeapon = 2 }
	Enum.TransmogOutfitSlotError = { Ok = 0, NoItem = 1 }
	Enum.TransmogOutfitSlotWarning = { Ok = 0, InvalidEquippedItem = 1 }
	Enum.TransmogOutfitEntrySource = { TransmogOutfitEntrySourceNone = 0, PlayerPurchased = 1 }
	Enum.TransmogSituationTrigger = { None = 0, Manual = 1 }
	WEAPON_ENCHANTMENT, LEFTSHOULDERSLOT, RIGHTSHOULDERSLOT = "Weapon Enchantment", "Left Shoulder", "Right Shoulder"
	HEADSLOT, SHOULDERSLOT, MAINHANDSLOT = "Head", "Shoulders", "Main Hand"
	local ids = { HEADSLOT = 1, SHOULDERSLOT = 3, MAINHANDSLOT = 16 }
	C_PaperDollInfo.GetInventorySlotInfo = (function(old) return function(name) if ids[name] then return ids[name], 900 + ids[name], false end return old(name) end end)(C_PaperDollInfo.GetInventorySlotInfo)
	local function Slot(slot, name, kind, second, light) return { slot = slot, type = light and 1 or 0, collectionType = kind, slotName = name, isSecondary = second or false } end
	local HEAD, RIGHT, LEFT, HAND = Slot(0, "HEADSLOT", 1), Slot(1, "SHOULDERSLOT", 2), Slot(2, "SHOULDERSLOT", 2, true), Slot(12, "MAINHANDSLOT", 0)

	local mog = { viewed = 1, active = 1, cost = 500, next = 10000, most = 5, called = {}, saved = {}, split = false, on = true, chosen = { [1] = true, [3] = true },
		outfits = { { outfitID = 1, name = "Shaman green", icon = 1001 }, { outfitID = 2, name = "City", icon = 1002 } },
		slots = { [0] = { 101, 1 }, [1] = { 0, 0 }, [2] = { 0, 0 }, [12] = { 401, 1 }, [112] = { 0, 0 } },
		looks = { -- [kind] = { { look, source, name, quality, more } }
			[1] = { { 11, 101, "Helm of Fire", 3 }, { 12, 102, "Old Hat", 1, { isFavorite = true } }, { 13, 103, "Not had", 4, { isCollected = false } }, { 19, 109, "Hidden Helm", 1, { isHideVisual = true } } },
			[2] = { { 21, 201, "Spaulders", 2 } }, [14] = { { 41, 401, "Sword", 3 } }, [21] = { { 51, 501, "Staff", 4 } } },
		sets = { { setID = 7, name = "The Elements", description = "Dungeon", collected = true, favorite = false, uiOrder = 1 }, { setID = 8, name = "Earthfury", collected = false, favorite = false, uiOrder = 9 } },
		kept = { [3] = { "Evening", 1003 } } }
	G.mog = mog
	local function call(name) return function(...) mog.called[#mog.called + 1] = name .. (select("#", ...) > 0 and ":" .. table.concat({ (tostring((...))) }, ",") or "") end end
	local function key(slot, kind) return kind == 1 and slot + 100 or slot end
	local function Changed() W.fireEvent("VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH") end
	local function Pending() for _, own in pairs(mog.slots) do if own.old then return true end end return false end
	local function Undo() for _, own in pairs(mog.slots) do if own.old then own[1], own[2], own.old = own.old[1], own.old[2], nil end end end
	local function find(source) for kind, list in pairs(mog.looks) do for _, own in ipairs(list) do if own[2] == source then return own, kind end end end end
	local situations = { { triggerID = 2, name = "Place", description = "", isRadioButton = false, groupData = { { optionData = { { name = "City", value = 1, option = 1 }, { name = "Dungeon", value = 2, option = 2 } } } } },
		{ triggerID = 3, name = "Spec", description = "", isRadioButton = true, groupData = { { optionData = { { name = "All", value = 1, option = 3 }, { name = "Restoration", value = 2, option = 4 } } } } } }
	mog.situations = situations

	C_TransmogOutfitInfo = {
		GetOutfitsInfo = function() return mog.outfits end,
		GetCurrentlyViewedOutfitID = function() return mog.viewed end,
		GetActiveOutfitID = function() return mog.active end,
		ChangeViewedOutfit = function(id) Undo() mog.viewed = assert(tonumber(id)) Changed() end,
		InTransmogEvent = function() return mog.event or false end,
		SetOutfitToOutfit = call("copy"), PickupOutfit = call("pickup"),
		IsValidTransmogOutfitName = function(name) assert(type(name) == "string") return #name <= 16 and not name:find("%d") end,
		CommitOutfitInfo = function(id, name, icon) assert(type(icon) == "number") for _, own in ipairs(mog.outfits) do if own.outfitID == id then own.name, own.icon = name, icon end end end,
		AddNewOutfit = function(name, icon) assert(type(icon) == "number") mog.outfits[#mog.outfits + 1] = { outfitID = #mog.outfits + 1, name = name, icon = icon } end,
		GetNextOutfitCost = function() return mog.next end,
		GetNumberOfOutfitsUnlockedForSource = function(kind) assert(kind == 1) return #mog.outfits end,
		GetMaxNumberOfTotalOutfitsForSource = function(kind) assert(kind == 1) return mog.most end,
		IsEquippedGearOutfitDisplayed = function() return mog.plain or false end,
		ClearDisplayedOutfit = function(trigger, lock) assert(trigger == 1 and lock == false) mog.plain = true end,
		HasPendingOutfitTransmogs = Pending,
		HasPendingOutfitSituations = function() return mog.changed or false end,
		GetSlotGroupInfo = function() return { { position = 0, appearanceSlotInfo = { HEAD, RIGHT, LEFT }, illusionSlotInfo = {} }, { position = 1, appearanceSlotInfo = {}, illusionSlotInfo = {} },
			{ position = 2, appearanceSlotInfo = { HAND }, illusionSlotInfo = { Slot(12, "MAINHANDSLOT", 0, false, true) } } } end,
		GetOptionsForSlot = function(slot) if slot == 12 then return { { type = 1, name = "One-Handed", enabled = true }, { type = 2, name = "Two-Handed", enabled = true } }, {} end return {}, {} end,
		GetEquippedSlotOptionFromTransmogSlot = function(slot) return slot == 12 and 1 or 0 end,
		GetViewedOutfitSlotInfo = function(slot, kind, option)
			assert(kind and option)
			local own = mog.slots[key(slot, kind)]
			if slot == 2 and not mog.split then own = { mog.slots[1][1], mog.slots[1][2] } end
			local look = own[1] ~= 0 and kind == 0 and find(own[1])
			return { transmogID = own[1], displayType = own[2], isTransmogrified = own[2] == 1, hasPending = own.old ~= nil, isPendingCollected = false, canTransmogrify = not (slot == 2 and not mog.split), warning = 0, warningText = "", error = 0, errorText = "",
				texture = look and 1000 + own[1] or nil }
		end,
		GetUnassignedAtlasForSlot = function() return "transmog-gearslot-unassigned" end,
		GetLinkedSlotInfo = function(slot) if slot == 1 or slot == 2 then return { primarySlotInfo = RIGHT, secondarySlotInfo = LEFT } end end,
		SlotHasSecondary = function(slot) return slot == 1 or slot == 2 end,
		GetSecondarySlotState = function(slot, option) assert(option) return (slot == 1 or slot == 2) and mog.split end,
		SetSecondarySlotState = function(slot, option, state) assert(option and slot) mog.split = state end,
		GetCollectionInfoForSlotAndOption = function(slot, option, kind)
			if slot ~= 12 then return end
			if option == 1 and kind == 14 then return { name = "One-Handed Swords", isWeapon = true, canHaveIllusions = true } end
			if option == 2 and kind == 21 then return { name = "Staves", isWeapon = true, canHaveIllusions = true } end
		end,
		SetPendingTransmog = function(slot, kind, option, id, display)
			assert(option and id and display)
			local own = mog.slots[key(slot, kind)]
			own.old = own.old or { own[1], own[2] }
			own[1], own[2] = id, display
			Changed()
		end,
		RevertPendingTransmog = function(slot, kind) local own = mog.slots[key(slot, kind)] if own.old then own[1], own[2], own.old = own.old[1], own.old[2], nil end end,
		ClearAllPendingTransmogs = Undo,
		GetPendingTransmogCost = function() if Pending() then return mog.cost end end,
		IsUsableDiscountAvailable = function() return mog.free or false end,
		CommitAndApplyAllPending = function(free) assert(type(free) == "boolean") mog.saved[#mog.saved + 1] = free for _, own in pairs(mog.slots) do own.old = nil end end,
		GetIllusionDefaultIMAIDForCollectionType = function() return 401 end,
		SetOutfitToSet = call("set"), SetOutfitToCustomSet = call("custom"),
		GetUISituationCategoriesAndOptions = function() return situations end,
		GetOutfitSituation = function(option) return mog.chosen[assert(option)] or false end,
		UpdatePendingSituation = function(option, on) mog.chosen[option], mog.changed = on or nil, true end,
		GetOutfitSituationsEnabled = function() return mog.on end,
		SetOutfitSituationsEnabled = function(on) mog.on, mog.changed = on, true end,
		CommitPendingSituations = function() mog.changed = false mog.called[#mog.called + 1] = "situations" end,
		ClearAllPendingSituations = function() mog.changed = false end, ResetOutfitSituations = call("reset"),
	}
	C_TransmogCollection = {
		SetSearchAndFilterCategory = function(kind) mog.asked = assert(kind) end,
		SetSearch = function(kind, text) assert(kind == 1) mog.search = text end, ClearSearch = function(kind) assert(kind == 1) mog.search = nil end,
		GetCategoryAppearances = function(kind, place, option)
			assert(kind == mog.asked, "asked for another kind than the one searched in")
			assert(place.slotID and place.type and place.modification and option)
			local list = {}
			for i, own in ipairs(mog.looks[kind]) do
				if not mog.search or own[3]:lower():find(mog.search:lower(), 1, true) then
					local look = { visualID = own[1], isCollected = true, isUsable = true, isFavorite = false, canDisplayOnPlayer = true, isHideVisual = false, uiOrder = 100 - i }
					for k, v in pairs(own[5] or {}) do look[k] = v end
					list[#list + 1] = look
				end
			end
			return list
		end,
		GetIllusions = function(kind) assert(kind) return { { visualID = 61, sourceID = 601, icon = 1, isCollected = true, isUsable = true, isHideVisual = false } } end,
		GetIllusionStrings = function() return "Fiery", "link" end,
		GetAppearanceSources = function(look, kind, place)
			assert(place.slotID)
			for _, own in ipairs(mog.looks[kind]) do if own[1] == look then return { { sourceID = own[2] + 1000, isCollected = false, quality = 4, name = "Better" }, { sourceID = own[2], isCollected = true, quality = own[4], name = own[3] } } end end
		end,
		GetAppearanceSourceInfo = function(source) local own, kind = find(source) if own then return { category = kind, itemAppearanceID = own[1], canHaveIllusion = true, icon = 1000 + source, itemSubclass = 7 } end end,
		GetSourceItemID = function(source) return source end,
		IsAppearanceHiddenVisual = function(source) return source == 109 end, IsSpellItemEnchantmentHiddenVisual = function() return false end,
		IsNewAppearance = function() return false end, ClearNewAppearance = function() end,
		GetAppearanceCameraID = function(look) assert(look) return 1 end, GetAppearanceCameraIDBySource = function() return 1 end,
		GetCustomSets = function() local list = {} for id in pairs(mog.kept) do list[#list + 1] = id end return list end,
		GetCustomSetInfo = function(id) return unpack(mog.kept[id]) end,
		GetCustomSetItemTransmogInfoList = function() return { ItemUtil.CreateItemTransmogInfo(101) } end,
		GetNumMaxCustomSets = function() return 20 end, IsValidCustomSetName = function(name) return not name:find("%d") end,
		NewCustomSet = function(name, icon, list) assert(icon and #list > 0) mog.kept[#mog.kept + 10] = { name, icon } end,
		DeleteCustomSet = function(id) mog.kept[id] = nil end,
	}
	C_TransmogSets = { GetAvailableSets = function() return mog.sets end, GetSetPrimaryAppearances = function(id) return { { appearanceID = 101, collected = true }, { appearanceID = 201, collected = id == 7 } } end }
	TransmogUtil = { GetUseTransmogSkin = function() return false end, GetWardrobeModelSetupGearData = function() return 9 end,
		GetWardrobeModelSetupData = function(name) if name ~= "MAINHANDSLOT" then return { useTransmogChoices = true, obeyHideInTransmogFlag = false, slots = { CHESTSLOT = true, HANDSSLOT = false } } end end }
	PlayerUtil = PlayerUtil or {}
	PlayerUtil.ShouldUseNativeFormInModelScene = function() return true end
	ItemUtil = ItemUtil or {}
	ItemUtil.CreateItemTransmogInfo = function(look, second, light)
		return { appearanceID = look, secondaryAppearanceID = second or 0, illusionID = light or 0, ConfigureSecondaryForMainHand = function(self) self.secondaryAppearanceID = -1 end }
	end
	C_Item.GetItemNameByID = C_Item.GetItemNameByID or function(id) local own = find(id) return own and own[3] end
	function CreateVector3D(x, y, z) return { GetXYZ = function() return x, y, z end } end
	function Model_ApplyUICamera(model, camera) model.camera = assert(camera) end
	if not CreateColor then function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end end
	local create = CreateFrame
	function CreateFrame(kind, ...)
		local model = create(kind, ...)
		if kind ~= "DressUpModel" then return model end
		for _, name in ipairs({ "SetAutoDress", "SetLight", "SetUseTransmogSkin", "SetUseTransmogChoices", "SetObeyHideInTransmogFlag", "SetKeepModelOnHide", "FreezeAnimation", "SetPosition" }) do model[name] = function() end end
		model.put = {}
		function model:TransformCameraSpaceToModelSpace(vector) return vector end
		function model:SetItemTransmogInfo(info, slot) self.put[slot or 18] = info end
		function model:UndressSlot(slot) self.put[assert(slot)] = nil end
		function model:GetItemTransmogInfoList() local list = {} for _, info in pairs(self.put) do list[#list + 1] = info end return list end
		function model:SetItemAppearance(look, light) self.alone = { look, light } end
		function model:ClearModel() self.alone = nil end
		return model
	end
	function G.openMog()
		if not TransmogFrame then
			TransmogFrame = create("Frame", "TransmogFrame", UIParent)
			TransmogFrame:Hide()
			W.fireEvent("ADDON_LOADED", "Blizzard_Transmog")
		end
		TransmogFrame:Show()
		G.tick()
	end
end
