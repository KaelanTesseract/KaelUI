-- The addon manager: every addon in groups, with a switch and what it costs; a click opens its card. Changes are collected and written with
-- "Apply + reload"; a character with a profile edits that profile.
local _, O = ...
local K = KaelUI
local L = K.L
local Style = K.Style
local State = K.State
local UI = K.UI

local ROWS, ROW = 24, 32
local HOT = 0.3 -- ms per frame from which a cost stands out

local page, list, card, search, drop, count, sortButton, note, undo, apply
local addons, byName = {}, {}
local pending = {}   -- addon -> on, not written yet
local chosen         -- the profile picked, false for none
local opened         -- the key of the group whose card is open
local cost = {}      -- addon -> ms per frame
local bySpeed = false
local ticker

local function IsOn(addon)
	if pending[addon.name] ~= nil then return pending[addon.name] end
	return addon.enabled
end

local function Profile() return chosen and KaelUIDB.addons.profiles[chosen] or nil end

local function Dirty()
	if chosen ~= (State.Assigned() or false) then return true end
	local profile = Profile()
	for name, on in pairs(pending) do
		if byName[name].enabled ~= on or (profile and profile[name] ~= on) then return true end
	end
	return false
end

-- ---- costs -----------------------------------------------------------------------------------------------------------
local function Measuring() return C_AddOnProfiler.IsEnabled() end

local function Measure()
	for _, addon in ipairs(addons) do
		cost[addon.name] = addon.enabled and C_AddOnProfiler.GetAddOnMetric(addon.name, Enum.AddOnProfilerMetric.RecentAverageTime) or 0
	end
end

local function Cost(group)
	local sum = 0
	for _, addon in ipairs(group.members) do sum = sum + (cost[addon.name] or 0) end
	return sum
end

-- ---- rows --------------------------------------------------------------------------------------------------------------
local function Matches(addon, wanted)
	return (State.Plain(addon.title) .. " " .. addon.name):lower():find(wanted, 1, true) ~= nil
end

local function Rebuild()
	local wanted = strtrim(search:GetText()):lower()
	local groups = State.Groups(addons, IsOn)
	if bySpeed then
		local sums = {}
		for _, group in ipairs(groups) do sums[group] = Cost(group) end
		table.sort(groups, function(a, b)
			if sums[a] ~= sums[b] then return sums[a] > sums[b] end
			return a.sort < b.sort
		end)
	end
	-- On or off as the game runs now, so nothing jumps away while it is being switched.
	local running, resting, on, shown = {}, {}, 0, nil
	for _, addon in ipairs(addons) do if IsOn(addon) then on = on + 1 end end
	for _, group in ipairs(groups) do
		if group.key == opened then shown = group end
		local item = { group = group }
		local fits = group.sort:find(wanted, 1, true) ~= nil
		for _, addon in ipairs(group.members) do
			if addon.enabled then item.running = true end
			if not fits and Matches(addon, wanted) then
				fits = true
				item.found = State.Plain(addon.title):gsub("^<.->%s*", "")
			end
		end
		if fits then
			local into = item.running and running or resting
			into[#into + 1] = item
		end
	end
	local items = {}
	for _, part in ipairs({ { L["Switched on"], running }, { L["Switched off"], resting } }) do
		if #part[2] > 0 then
			items[#items + 1] = { heading = part[1] }
			for _, item in ipairs(part[2]) do items[#items + 1] = item end
		end
	end
	if shown then card.Fill(shown) else card:Hide() end
	list.Set(items)
	count:SetFormattedText(L["%d of %d on"], on, #addons)
	drop.Refresh()
	apply.SetUsable(Dirty())
	undo.SetUsable(State.CanUndo())
end

local function Say(text, color)
	note:SetText(text or "")
	note:SetTextColor(Style.Color(color or "muted"))
end

-- Who else uses the profile that is about to change.
local function SaySharing()
	local names = {}
	for _, char in ipairs(State.Characters()) do
		if chosen and char.profile == chosen and char.guid ~= UnitGUID("player") then names[#names + 1] = char.name end
	end
	if #names > 0 then
		Say(L["This profile is also used by:"] .. " " .. table.concat(names, ", "), "warn")
	else
		Say(L["Click an addon for its parts and details."])
	end
end

local function Set(members, on)
	local also, broken, seen = {}, {}, {}
	for _, addon in ipairs(members) do seen[addon.name] = true end
	for _, addon in ipairs(members) do
		if on then
			for _, name in ipairs((State.WithDependencies(addon.name, addons))) do
				if not IsOn(byName[name]) and not seen[name] then also[#also + 1] = State.Plain(byName[name].title) end
				pending[name] = true
			end
		elseif State.CanDisable(addon.name) then
			pending[addon.name] = false
		end
	end
	if not on then
		for _, addon in ipairs(members) do
			for _, name in ipairs(State.CanDisable(addon.name) and State.Dependents(addon.name, addons) or {}) do
				if not seen[name] and IsOn(byName[name]) then
					seen[name] = true
					broken[#broken + 1] = State.Plain(byName[name].title)
				end
			end
		end
	end
	if #also > 0 then
		Say(L["Also switched on:"] .. " " .. table.concat(also, ", "))
	elseif #broken > 0 then
		Say(L["These need it and will not load:"] .. " " .. table.concat(broken, ", "), "warn")
	else
		SaySharing()
	end
	Rebuild()
end

local function CreateRow(row)
	row.switch = O.Switch(row, function() Set(row.item.group.members, row.item.group.state ~= "on") end)
	row.switch:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 44, 0)
	row.info = UI.Text(row, "note")
	row.info:SetPoint("LEFT", row.name, "RIGHT", 7, 0)
	row.info:SetPoint("RIGHT", row, "RIGHT", -52, 0)
	row.info:SetWordWrap(false)
	row.cost = Style.Font(row:CreateFontString(nil, "OVERLAY"), "body")
	row.cost:SetPoint("RIGHT", row, "RIGHT", -16, 0)
	row.heading = UI.Text(row, "note", "muted")
	row.heading:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 6, 5)
	row:SetScript("OnClick", function()
		if row.item.heading then return end
		opened = opened ~= row.item.group.key and row.item.group.key or nil
		Rebuild()
	end)
end

local function Info(item)
	local group = item.group
	if item.found then return item.found, "highlight" end
	if #group.members > 1 then
		local text = L["%d parts"]:format(#group.members)
		if group.state == "mixed" then text = text .. ", " .. L["%d on"]:format(group.on) end
		return text, "muted"
	end
	local addon = group.members[1]
	if addon.missing then return L["needs %s"]:format(addon.missing), "warn" end
	if State.IsExempt(addon.name) then return L["not by profiles"], "muted" end
	local profile = Profile()
	if profile and profile[addon.name] == nil then return L["new"], "highlight" end
	return "", "muted"
end

local function DrawCost(row, item)
	row.cost:SetShown(item.running == true and Measuring())
	if not item.running then return end
	local ms = Cost(item.group)
	row.cost:SetFormattedText("%.2f", ms)
	row.cost:SetTextColor(Style.Color(ms >= HOT and "warn" or "ink"))
end

local function FillRow(row, item)
	local group = item.group
	row.heading:SetText(item.heading or "")
	row.switch:SetShown(group ~= nil)
	row.name:SetShown(group ~= nil)
	row.info:SetShown(group ~= nil)
	row.selected = group ~= nil and group.key == opened
	DrawCost(row, item)
	if not group then return end
	row.name:SetText(State.Plain(group.title))
	row.name:SetTextColor(Style.Color(group.state == "off" and "muted" or "ink"))
	O.Fit(row.name, 190)
	row.switch.Set(group.state, #group.members > 1 or State.CanDisable(group.members[1].name))
	local text, color = Info(item)
	row.info:SetText(text)
	row.info:SetTextColor(Style.Color(color))
end

-- ---- loading, writing ---------------------------------------------------------------------------------------------------
local function TakeProfile(name)
	chosen = name
	pending = name and State.DiffChanges(State.Diff(name, addons)) or {}
end

local function Load()
	addons, byName = State.List(), {}
	for _, addon in ipairs(addons) do
		byName[addon.name] = addon
		if #addon.deps > 0 then
			local _, missing = State.WithDependencies(addon.name, addons)
			addon.missing = missing[1]
		end
	end
	TakeProfile(State.Assigned() or false)
	Measure()
	sortButton:SetShown(Measuring())
end

-- Picks a profile for this character, to be written with "Apply + reload".
function O.ChooseProfile(name)
	O.Show("addons")
	TakeProfile(name)
	SaySharing()
	Rebuild()
end

local function Finish(ok, why)
	if ok then ReloadUI() else Say(why, "bad") end
end

O.AddTab("addons", L["Addons"], function(frame)
	page = frame
	count = UI.Text(page, "note", "muted")
	count:SetPoint("TOPLEFT", page, "TOPLEFT", 2, -29)
	drop = O.Dropdown(page, O.ProfileChoices, function() return chosen end, O.ChooseProfile)
	drop:SetWidth(O.INNER)
	drop:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -56)
	search = O.Field(page, L["Search"], function() if list then list.offset = 0; Rebuild() end end)
	search:SetWidth(O.INNER)
	search:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -94)

	sortButton = CreateFrame("Button", nil, page)
	sortButton:SetSize(120, 24)
	sortButton:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -25)
	sortButton.text = UI.Text(sortButton, "note", "muted")
	sortButton.text:SetPoint("RIGHT", sortButton, "RIGHT", -2, 0)
	sortButton.text:SetText(L["ms per frame"])
	sortButton:SetScript("OnClick", function()
		bySpeed = not bySpeed
		sortButton.text:SetTextColor(Style.Color(bySpeed and "highlight" or "muted"))
		list.offset = 0
		Rebuild()
	end)

	note = UI.Text(page, "note")
	note:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 2, 42)
	note:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -2, 42)
	note:SetHeight(38) -- two lines
	undo = UI.Button(page, L["Undo"], function() Finish(State.Undo()) end)
	undo:SetWidth(O.INNER * 0.36 - 4)
	undo:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 0)
	apply = UI.Button(page, L["Apply + reload"], function() Finish(State.Apply(pending, chosen)) end, true)
	apply:SetWidth(O.INNER * 0.64 - 4)
	apply:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
	list = O.List(page, O.INNER + 8, ROWS, ROW, CreateRow, FillRow)
	list:SetPoint("TOPLEFT", page, "TOPLEFT", -2, -132)
	card = O.CreateCard(page, { IsOn = IsOn, Set = Set, Cost = Cost, Measuring = Measuring, Changed = Rebuild })

	page.search, page.list, page.drop, page.count, page.note, page.card = search, list, drop, count, note, card
	page.undo, page.apply, page.sort = undo, apply, sortButton

	-- Changes not yet written stay while the window is closed or another tab is open.
	local loaded = false
	function page.Refresh()
		if not loaded then
			loaded = true
			Load()
		elseif chosen and not Profile() then
			TakeProfile(State.Assigned() or false) -- (deleted or renamed on the other tab)
		end
		SaySharing()
		Rebuild()
		if not ticker and Measuring() then
			ticker = C_Timer.NewTicker(1, function()
				Measure()
				for _, row in ipairs(list.rows) do if row.item then DrawCost(row, row.item) end end
				if card:IsShown() then card.ShowCost() end
			end)
		end
	end
	local function Stop()
		if ticker then ticker:Cancel() end
		ticker = nil
	end
	page:SetScript("OnHide", Stop)
	O.OnClose = Stop
end)
