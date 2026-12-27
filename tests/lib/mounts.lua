-- Mounts and pets for the tests. G.herd: mounts[id] = { name, have, favorite, usable, active, hidden, source, new }, pets[guid] = { name, species, favorite, usable, active, alias }, lost[species] = name
return function(G)
	local W = G.W
	local h = { mounts = {}, pets = {}, lost = {}, only = false, filtered = {} }
	G.herd = h
	local function say(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	COLLECTIONS_JOURNAL_TAB_INDEX_MOUNTS, COLLECTIONS_JOURNAL_TAB_INDEX_PETS, COLLECTIONS_JOURNAL_TAB_INDEX_TOYS, COLLECTIONS_JOURNAL_TAB_INDEX_APPEARANCES = 1, 2, 3, 5
	-- toys[id] = { name, have, usable, favorite, new, cool }; looks[visual] = { kind, order, favorite, unusable, items = { { id, name, type, loose } } }; sets = { { id, name, more, label, pieces = { [item] = have } } }
	h.toys, h.looks, h.sets, h.filter = {}, {}, {}, 1
	local function sorted(t) local list = {} for id in pairs(t) do list[#list + 1] = id end table.sort(list) return list end
	function PlayerHasToy(id) return h.toys[id].have or false end
	C_ToyBoxInfo = { IsUsingDefaultFilters = function() return true end, SetDefaultFilters = function() end, ClearFanfare = function(id) h.toys[id].new = nil end }
	C_ToyBox = {
		SetFilterString = function(text) assert(text == "") end, ForceToyRefilter = function() h.refiltered = true end,
		GetNumFilteredToys = function() return h.refiltered and #sorted(h.toys) or 0 end, GetToyFromIndex = function(i) return sorted(h.toys)[i] or -1 end,
		GetToyInfo = function(id) local t = h.toys[id] return id, t.name, 8300 + id, t.favorite or false, t.new or false, 1 end,
		IsToyUsable = function(id) return h.toys[id].usable or false end,
		SetIsFavorite = function(id, on) h.toys[id].favorite = on end, PickupToyBoxItem = function(id) say("picktoy", id) end,
	}
	C_TooltipInfo = C_TooltipInfo or {}
	C_TooltipInfo.GetToyByItemID = function(id) return { lines = { { leftText = h.toys[id].name }, { leftText = "Toy" }, { leftText = " " }, { leftText = "Use: Fun." } } } end
	C_Item.GetItemCooldown = function(id) if h.toys[id].cool then return GetTime(), h.toys[id].cool, true end return 0, 0, true end
	Enum.TransmogCollectionType = { None = 0, Head = 1, Shoulder = 2, OneHSword = 14, Bow = 25 }
	Enum.TransmogType, Enum.TransmogModification = { Appearance = 0, Illusion = 1 }, { Main = 0, Secondary = 1 }
	local KINDS = { [1] = { "Head", false, 1 }, [2] = { "Shoulder", false, 3 }, [14] = { "One-Handed Swords", true, 16 }, [25] = { "Bows", true, 18 } }
	local function item(id) for visual, look in pairs(h.looks) do for _, own in ipairs(look.items) do if own.id == id then return own, visual, look end end end end
	local function checked(kind, place) assert(place.slotID == KINDS[kind][3] and place.type == 0 and place.modification == 0, "wrong slot") end
	C_TransmogCollection = {
		GetCategoryInfo = function(kind) local k = KINDS[kind] if k then return k[1], k[2], false, k[3] == 16, false, k[3] == 18 end end,
		GetCategoryCollectedCount = function(kind) local n = 0 for _, look in pairs(h.looks) do if look.kind == kind then n = n + 1 end end return n end,
		SetSearchAndFilterCategory = function(kind) h.filter = kind end,
		GetCategoryAppearances = function(kind, place)
			checked(kind, place)
			local list = {}
			for visual, look in pairs(h.looks) do if look.kind == kind and h.filter == kind then list[#list + 1] = { visualID = visual, isCollected = true, isFavorite = look.favorite or false, isHideVisual = look.hide or false, isUsable = not look.unusable, uiOrder = look.order } end end
			return list
		end,
		GetAppearanceSources = function(visual, kind, place)
			checked(kind, place)
			local list = {}
			for _, own in ipairs(h.looks[visual].items) do list[#list + 1] = { sourceID = own.id, name = own.name, isCollected = own.have ~= false, sourceType = own.type, quality = 2, useError = h.looks[visual].unusable } end
			return list
		end,
		GetSourceIcon = function(id) return 8400 + id end, GetSourceInfo = function(id) return { invType = id % 10 + 1, itemID = id } end,
		GetAppearanceSourceDrops = function() return { { encounter = "Hogger", instance = "Elwynn" } } end,
		GetAppearanceInfoBySource = function(id) return { sourceIsCollectedPermanent = not item(id).loose } end,
		GetAppearanceSourceInfo = function(id) local _, visual, look = item(id) return visual and { category = look.kind, itemAppearanceID = visual, itemLink = "item:" .. id } end,
		SetIsAppearanceFavorite = function(visual, on) h.looks[visual].favorite = on end,
		IsNewAppearance = function(visual) return h.looks[visual].new or false end, ClearNewAppearance = function(visual) h.looks[visual].new = nil end,
	}
	local function set(own, base) local whole = true for _, have in pairs(own.pieces) do whole = whole and have end return { setID = own.id, name = own.name, description = own.more, label = own.label, collected = whole, validForCharacter = true, uiOrder = own.id, baseSetID = base } end
	local function each(fn) for _, own in ipairs(h.sets) do fn(own) for _, other in ipairs(own.others or {}) do fn(other, own) end end end
	C_TransmogSets = {
		GetBaseSets = function() local list = {} for _, own in ipairs(h.sets) do list[#list + 1] = set(own) end return list end,
		GetVariantSets = function(id) local list = {} each(function(own, base) if base and base.id == id then list[#list + 1] = set(own, id) end end) return list end,
		GetSetPrimaryAppearances = function(id) local list = {} each(function(own) if own.id == id then for _, piece in ipairs(sorted(own.pieces)) do list[#list + 1] = { appearanceID = piece, collected = own.pieces[piece] } end end end) return list end,
		GetIsFavorite = function(id) local on = false each(function(own) if own.id == id then on = own.favorite or false end end) return on, on end,
		SetIsFavorite = function(id, on) each(function(own) if own.id == id then own.favorite = on end end) end,
	}
	TransmogUtil = { OpenCollectionToItem = function() SetCollectionsJournalShown(true, 5) end }
	WardrobeCollectionFrame = { ItemsCollectionFrame = { GetActiveCategory = function() return 1 end } }
	C_CVar = C_CVar or {}
	local cvar = C_CVar.GetCVarBool
	C_CVar.GetCVarBool = function(name) if name == "onlyShowCollectedItemsInJournal" then return h.only end return cvar and cvar(name) end
	local function ids() local t = {} for id in pairs(h.mounts) do t[#t + 1] = id end table.sort(t) return t end
	local function displayed() local t = {} for _, id in ipairs(ids()) do if not h.filtered[id] then t[#t + 1] = id end end return t end
	C_MountJournal = {
		GetMountIDs = ids,
		GetMountInfoByID = function(id) local m = h.mounts[id] return m.name, 1000 + id, 8100 + id, m.active or false, m.usable or false, 1, m.favorite or false, false, nil, m.hidden or false, m.have or false, id, false end,
		GetMountInfoExtraByID = function(id) local m = h.mounts[id] return m.look, m.name .. " runs fast.", m.source or "|cFFFFD200Vendor:|r Unger|nZone: Durotar", false, 230, 4, 0, 0, false end,
		GetMountAllCreatureDisplayInfoByID = function(id) return { { creatureDisplayID = 500 + id, isVisible = true } } end,
		GetMountUsabilityByID = function(id, indoors) assert(indoors) if h.mounts[id].usable then return true end return false, "You can't mount here." end,
		NeedsFanfare = function(id) return h.mounts[id].new or false end,
		ClearFanfare = function(id) h.mounts[id].new = nil say("unwrap", id) end,
		SummonByID = function(id) assert(h.mounts[id].have) say("mount", id) end,
		Dismiss = function() say("dismount") end,
		GetNumDisplayedMounts = function() return #displayed() end,
		GetDisplayedMountID = function(i) return displayed()[i] end,
		SetDefaultFilters = function() h.filtered = {} say("filters") end,
		SetSearch = function() end,
		GetIsFavorite = function(i) return h.mounts[displayed()[i]].favorite or false, true end,
		SetIsFavorite = function(i, on) assert(type(on) == "boolean") h.mounts[displayed()[i]].favorite = on end,
		Pickup = function(i) say("pick", displayed()[i]) end,
	}
	local function guids() local t = {} for id in pairs(h.pets) do t[#t + 1] = id end table.sort(t) return t end
	local function losts() local t = {} for id in pairs(h.lost) do t[#t + 1] = id end table.sort(t) return t end
	local function info(species, name) return { speciesID = species, displayID = 700 + species, icon = 8200 + species, petType = 1, name = name, sourceText = "Quest: " .. name, description = name .. " is small.", isFavorite = false } end
	C_PetJournal = {
		GetOwnedPetIDs = guids,
		GetNumPets = function() return #guids() + #losts(), #guids() end,
		GetPetInfoByIndex = function(i)
			local id = guids()[i]
			if id then local p = h.pets[id] return id, p.species, true, p.alias, 1, p.favorite or false, false, p.name, 8200 + p.species end
			local species = losts()[i - #guids()]
			return nil, species, false, nil, nil, false, false, h.lost[species], 8200 + species
		end,
		GetPetInfoTableByPetID = function(id) local p = h.pets[id] local t = info(p.species, p.name) t.customName, t.isFavorite = p.alias, p.favorite or false return t end,
		GetPetInfoTableBySpeciesID = function(species) return info(species, h.lost[species]) end,
		IsCurrentlySummoned = function(id) return h.pets[id].active or false end,
		PetIsSummonable = function(id) return h.pets[id].usable or false end,
		PetNeedsFanfare = function() return false end,
		GetPetSummonInfo = function(id) if h.pets[id].usable then return true, 0, "" end return false, 1, "Not now." end,
		SummonPetByGUID = function(id) say("call", id) end,
		DismissSummonedPet = function(id) say("away", id) end,
		SetFavorite = function(id, on) h.pets[id].favorite = on == 1 end,
		PickupPet = function(id) say("pickpet", id) end,
	}
	local close = HideUIPanel
	function HideUIPanel(frame) if frame == CollectionsJournal then assert(not G.combat, "closed in a fight") frame:Hide() else close(frame) end end
	function SetCollectionsJournalShown(open)
		if not CollectionsJournal then
			CollectionsJournal = W.CreateFrame("Frame", "CollectionsJournal", UIParent)
			CollectionsJournal:Hide()
			W.fireEvent("ADDON_LOADED", "Blizzard_Collections")
		end
		if open then CollectionsJournal:Show() else HideUIPanel(CollectionsJournal) end
	end
end
