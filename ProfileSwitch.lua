-- A profile for each tree of talents: whichever tree holds the most points decides. When another profile is due, a small
-- message offers to load it, as the game only allows a reload on a click; without one it is there from the next login on.
local K = KaelUI
local L = K.L
local UI = K.UI
local Profiles = K.Profiles

local message, due, declined
local soon = false

-- KaelUIDB.profileByTree = { GUID -> { [tree's id] = name, base = the profile for trees without one } }
local function Own(make)
	local all, guid = K:GetShared("profileByTree"), UnitGUID("player")
	if make and type(all[guid]) ~= "table" then all[guid] = { base = K:GetProfile() } end
	return type(all[guid]) == "table" and all[guid] or nil
end

-- { { id, name, icon, spent }, ... }, and the one with the most points; none while points are only laid out, or if two are even.
function Profiles.Trees()
	local config = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(C_SpecializationInfo.GetActiveSpecGroup())
	local info = config and C_Traits.GetConfigInfo(config)
	local tree = info and info.treeIDs[1]
	local list, by, ids = {}, {}, {}
	for i, show in ipairs(tree and C_Traits.GetGroupDisplayInfoByTreeID(tree) or {}) do
		list[i] = { id = show.groupID, name = show.displayName, icon = show.icon, spent = 0 }
		by[show.groupID], ids[i] = list[i], show.groupID
	end
	if #list == 0 then return list end
	for _, own in ipairs(C_Traits.GetGroupCurrencyInfo(config, ids) or {}) do
		local one, points = by[own.traitNodeGroupID], own.currencyInfos[1]
		if one and points then one.spent = points.spent or 0 end
	end
	if C_Traits.ConfigHasStagedChanges(config) then return list end
	local most, even
	for _, one in ipairs(list) do
		if one.spent > (most and most.spent or 0) then most, even = one, false elseif most and one.spent == most.spent then even = true end
	end
	return list, not even and most or nil
end

function Profiles.OfTree(id)
	local own = Own()
	return own and own[id] or nil
end

-- name: nil for none of its own.
function Profiles.SetTree(id, name)
	Own(true)[id] = name
	declined = nil
	Profiles.CheckTree()
end

-- The one picked by hand is kept for the talents in use.
function Profiles.Picked(name)
	due = nil
	local own = Own()
	if not own then return end
	local _, tree = Profiles.Trees()
	if tree and own[tree.id] then own[tree.id] = name else own.base = name end
end

function Profiles.TreesRenamed(from, to) -- (to: nil if it was deleted)
	for _, own in pairs(K:GetShared("profileByTree")) do
		for key, name in pairs(own) do if name == from then own[key] = to end end
	end
	if due == from then due = to end
end

local function Take()
	if due then K:GetShared("profileByChar")[UnitGUID("player")] = due ~= K.STANDARD and due or nil end
end

local function Build()
	message = UI.Panel(UIParent, 460, 132, "DIALOG", "menu")
	message:SetPoint("TOP", UIParent, "TOP", 0, -290) -- (under the one about addons)
	message.title = UI.Text(message, "title")
	message.title:SetPoint("TOPLEFT", message, "TOPLEFT", 18, -16)
	message.text = UI.Text(message, "note", "muted")
	message.text:SetPoint("TOPLEFT", message, "TOPLEFT", 18, -46)
	message.later = UI.Button(message, L["Later"], function()
		declined = due
		message:Hide()
	end)
	message.later:SetWidth(130)
	message.later:SetPoint("BOTTOMLEFT", message, "BOTTOMLEFT", 18, 16)
	message.load = UI.Button(message, L["Load it now"], function()
		Take()
		ReloadUI()
	end, true)
	message.load:SetWidth(284)
	message.load:SetPoint("BOTTOMRIGHT", message, "BOTTOMRIGHT", -18, 16)
	K.treeMessage = message
end

function Profiles.CheckTree()
	local own = Own()
	if not own then return end
	local _, tree = Profiles.Trees()
	if not tree then return end -- (between two choices: nothing changes)
	local name = own[tree.id] or own.base
	if not name or not KaelUIDB.profiles[name] then name = K.STANDARD end
	if name == K:GetProfile() then
		due, declined = nil, nil
		if message then message:Hide() end
		return
	end
	due = name
	if declined == name then return end
	if not message then Build() end
	message.title:SetFormattedText(L["Your talents: %s"], tree.name)
	message.text:SetFormattedText(L["The profile for them is %s."], name)
	message:Show()
end

local function Later()
	if soon then return end
	soon = true
	C_Timer.After(1, function()
		soon = false
		K:AfterCombat(Profiles.CheckTree)
	end)
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "PLAYER_LOGOUT" }) do
	events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event) if event == "PLAYER_LOGOUT" then Take() else Later() end end)
