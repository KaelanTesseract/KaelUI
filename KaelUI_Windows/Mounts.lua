-- Mounts and pets, read into plain lists for MountWindow.lua, and what one does with them. The game's own filters stay as they are.
local _, M = ...

local function ByName(a, b)
	if a.name ~= b.name then return a.name < b.name end
	return tostring(a.id) < tostring(b.id)
end

-- (Forever may show only what one has.)
function M.OnlyOwned() return C_CVar.GetCVarBool("onlyShowCollectedItemsInJournal") and true or false end

-- { mount, id, name, icon, favorite, have, active, usable, new, spell }
function M.ReadMounts()
	local list, only = {}, M.OnlyOwned()
	for _, id in ipairs(C_MountJournal.GetMountIDs()) do
		local name, spell, icon, active, usable, _, favorite, _, _, hidden, have = C_MountJournal.GetMountInfoByID(id)
		if name and not hidden and (have or not only) then
			list[#list + 1] = { mount = true, id = id, name = name, icon = icon, favorite = favorite, have = have, active = active, usable = have and usable, new = have and C_MountJournal.NeedsFanfare(id), spell = spell }
		end
	end
	table.sort(list, ByName)
	return list
end

-- The same for pets; id: the pet's own number, or for one that is missing "s" and its kind; species, alias (the name one gave it)
function M.ReadPets()
	local list, known, only = {}, {}, M.OnlyOwned()
	local function Add(pet)
		if known[pet] then return end
		known[pet] = true
		local info = C_PetJournal.GetPetInfoTableByPetID(pet)
		if not info then return end
		local alias = info.customName ~= "" and info.customName or nil
		list[#list + 1] = { id = pet, species = info.speciesID, name = alias or info.name or "", alias = alias and info.name, icon = info.icon, favorite = info.isFavorite, have = true,
			active = C_PetJournal.IsCurrentlySummoned(pet), usable = C_PetJournal.PetIsSummonable(pet), new = C_PetJournal.PetNeedsFanfare(pet) }
	end
	for _, pet in ipairs(C_PetJournal.GetOwnedPetIDs()) do Add(pet) end
	for i = 1, (C_PetJournal.GetNumPets()) do
		local pet, species, have, _, _, _, _, name, icon = C_PetJournal.GetPetInfoByIndex(i)
		if pet and have then
			Add(pet)
		elseif species and not only then
			list[#list + 1] = { id = "s" .. species, species = species, name = name or "", icon = icon, have = false }
		end
	end
	table.sort(list, ByName)
	return list
end

-- The look, where it comes from, what is told of it, and why it can't come now.
function M.MountDetails(own)
	if own.how then return own.how.Details(own) end
	local display, story, source, fault
	if own.mount then
		display, story, source = C_MountJournal.GetMountInfoExtraByID(own.id)
		if not display then
			local all = C_MountJournal.GetMountAllCreatureDisplayInfoByID(own.id)
			display = all and all[1] and all[1].creatureDisplayID
		end
		if own.have then fault = select(2, C_MountJournal.GetMountUsabilityByID(own.id, true)) end
	else
		local info = own.have and C_PetJournal.GetPetInfoTableByPetID(own.id) or C_PetJournal.GetPetInfoTableBySpeciesID(own.species)
		if info then display, story, source = info.displayID, info.description, info.sourceText end
		if own.have then
			local fits, _, text = C_PetJournal.GetPetSummonInfo(own.id)
			fault = not fits and text or nil
		end
	end
	source = (source or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", "\n"):gsub("%s+$", "")
	return display, source, story or "", fault ~= "" and fault or nil
end

function M.MountFits(own, words)
	if own.how and own.how.Know then own.how.Know(own) end
	if own.name:lower():find(words, 1, true) or own.alias and own.alias:lower():find(words, 1, true) then return true end
	own.source = own.source or select(2, M.MountDetails(own)):lower()
	return own.source:find(words, 1, true) ~= nil
end

function M.UseMount(own)
	if not own or not own.have then return end
	if own.how then return own.how.Use and own.how.Use(own) end
	if own.new then return (own.mount and C_MountJournal or C_PetJournal).ClearFanfare(own.id) end -- (a present: first unwrapped)
	if own.mount then
		if own.active then C_MountJournal.Dismiss() else C_MountJournal.SummonByID(own.id) end
	elseif own.active then
		C_PetJournal.DismissSummonedPet(own.id)
	else
		C_PetJournal.SummonPetByGUID(own.id)
	end
end

-- One by chance, of the favourites if there are any that can come here.
function M.UseAnyMount(list)
	local all, liked = {}, {}
	for _, own in ipairs(list) do
		if own.have and own.usable and not own.active and not own.new then
			all[#all + 1] = own
			if own.favorite then liked[#liked + 1] = own end
		end
	end
	local from = #liked > 0 and liked or all
	if #from > 0 then M.UseMount(from[math.random(#from)]) end
end

-- The game counts mounts as its own list shows them. One that its filter hides: the filter goes back to the start.
local function Index(id)
	for i = 1, C_MountJournal.GetNumDisplayedMounts() do if C_MountJournal.GetDisplayedMountID(i) == id then return i end end
end
local function MountIndex(id)
	local i = Index(id)
	if i then return i end
	C_MountJournal.SetDefaultFilters()
	C_MountJournal.SetSearch("")
	return Index(id)
end

function M.LikeMount(own)
	if not own or not (own.have or own.how and own.how.incomplete) then return end
	if own.how then return own.how.Like(own) end -- (what it returns is still to be said first)
	if not own.mount then return C_PetJournal.SetFavorite(own.id, own.favorite and 0 or 1) end
	local i = MountIndex(own.id)
	if i and select(2, C_MountJournal.GetIsFavorite(i)) then C_MountJournal.SetIsFavorite(i, not own.favorite) end
end

-- Onto the pointer, for the action bars.
function M.TakeMount(own)
	if not own or not own.have or InCombatLockdown() then return end
	if own.how then return own.how.Take and own.how.Take(own) end
	if not own.mount then return C_PetJournal.PickupPet(own.id) end
	local i = MountIndex(own.id)
	if i then C_MountJournal.Pickup(i) end
end
