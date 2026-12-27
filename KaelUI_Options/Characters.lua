-- Characters and the profile each uses; below, the profiles themselves: pick one, then rename, copy or delete it.
local _, O = ...
local K = KaelUI
local L = K.L
local Style = K.Style
local State = K.State
local UI = K.UI

local page, chars, profiles, field, go, cancel, say, rename, copy, delete
local picked -- the profile the three buttons work on
local task = { kind = "save" } -- what the name field is for: "save", "copy" or "rename" (from)
local deleting -- the profile whose deletion waits for the second click

local LABELS = { save = "Save the present state", copy = "Copy", rename = "Rename" }

local function SetTask(kind, from)
	task = { kind = kind, from = from }
	go.label:SetText(L[LABELS[kind]])
	cancel.SetUsable(kind ~= "save")
	field:SetText(from or "")
	if from then field:SetFocus() else field:ClearFocus() end
end

local function Refresh()
	chars.Set(State.Characters())
	local items, there = {}, false
	for _, name in ipairs(State.Profiles()) do
		items[#items + 1] = { name = name }
		there = there or name == picked
	end
	if not there then picked = nil end
	profiles.Set(items)
	for _, button in ipairs({ rename, copy, delete }) do button.SetUsable(picked ~= nil) end
	delete.label:SetText(L[deleting and "Really delete?" or "Delete"])
	page.import:SetShown(type(ForeverAddonManagerDB) == "table")
end

local function Say(text, color)
	say:SetText(text or "")
	say:SetTextColor(Style.Color(color or "muted"))
end

local function Go()
	local ok, why
	if task.kind == "copy" then
		ok, why = State.CopyProfile(task.from, field:GetText())
	elseif task.kind == "rename" then
		ok, why = State.RenameProfile(task.from, field:GetText())
	else
		ok, why = State.SaveProfile(field:GetText())
	end
	Say(ok and L["Done."] or why, not ok and "bad" or nil)
	if ok then SetTask("save") end
	deleting = nil
	Refresh()
end

local function CreateCharacter(row)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.drop = O.Dropdown(row, O.ProfileChoices, function() return row.item.profile or false end, function(name)
		if row.item.guid == UnitGUID("player") then
			O.ChooseProfile(name) -- (changes addons: shown first, written with "Apply + reload")
		else
			State.Assign(row.item.guid, name or nil)
			Refresh()
		end
	end)
	row.drop:SetWidth(150)
	row.drop:SetPoint("RIGHT", row, "RIGHT", -10, 0)
end

local function FillCharacter(row, char)
	row.name:SetText(char.name)
	local color = RAID_CLASS_COLORS[char.class]
	if color then row.name:SetTextColor(color.r, color.g, color.b) else row.name:SetTextColor(Style.Color("ink")) end
	O.Fit(row.name, 150)
	row.drop.Refresh()
end

local function CreateProfile(row)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 8, 0)
	row:SetScript("OnClick", function()
		picked = picked ~= row.item.name and row.item.name or nil
		deleting = nil
		if task.kind ~= "save" then SetTask("save") end
		Refresh()
	end)
end

local function FillProfile(row, item)
	row.selected = item.name == picked
	row.name:SetText(item.name)
	row.name:SetTextColor(Style.Color(row.selected and "highlight" or "ink"))
	O.Fit(row.name, O.INNER - 24)
end

local function Delete()
	if not deleting then
		deleting = picked
	else
		State.DeleteProfile(deleting)
		deleting = nil
		SetTask("save")
		Say(L["Done."])
	end
	Refresh()
end

O.AddTab("characters", L["Characters"], function(frame)
	page = frame
	local function Heading(text, y)
		local heading = UI.Text(page, "note", "muted")
		heading:SetPoint("TOPLEFT", page, "TOPLEFT", 2, y)
		heading:SetWidth(O.INNER)
		heading:SetText(text)
	end
	Heading(L["Each character's profile. A character appears here once it has logged in with KaelUI."], -32)
	chars = O.List(page, O.INNER + 8, 8, 38, CreateCharacter, FillCharacter)
	chars:SetPoint("TOPLEFT", page, "TOPLEFT", -2, -76)

	Heading(L["Addon profiles (which addons are on)"], -400)
	profiles = O.List(page, O.INNER + 8, 8, 32, CreateProfile, FillProfile)
	profiles:SetPoint("TOPLEFT", page, "TOPLEFT", -2, -424)
	local third = (O.INNER - 16) / 3
	local function Small(label, index, onClick)
		local button = UI.Button(page, label, onClick)
		button:SetWidth(third)
		button:SetPoint("TOPLEFT", page, "TOPLEFT", index * (third + 8), -690)
		return button
	end
	rename = Small(L["Rename"], 0, function() SetTask("rename", picked) end)
	copy = Small(L["Copy"], 1, function() SetTask("copy", picked) end)
	delete = Small(L["Delete"], 2, Delete)

	field = O.Field(page, L["Name of the profile"], nil, Go)
	field:SetWidth(O.INNER)
	field:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -746)
	go = UI.Button(page, "", Go, true)
	go:SetWidth(O.INNER * 0.64 - 4)
	go:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -786)
	cancel = UI.Button(page, L["Cancel"], function() SetTask("save"); Say() end)
	cancel:SetWidth(O.INNER * 0.36 - 4)
	cancel:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -786)
	say = UI.Text(page, "note")
	say:SetWidth(O.INNER)
	say:SetPoint("TOPLEFT", page, "TOPLEFT", 2, -830)
	page.import = UI.Button(page, L["Take over ForeverAddonManager's profiles"], function()
		Say(L["%d profiles taken over."]:format(State.ImportFAM(ForeverAddonManagerDB)))
		Refresh()
	end)
	page.import:SetWidth(O.INNER)
	page.import:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 0)

	page.chars, page.profiles, page.field, page.go, page.cancel, page.say = chars, profiles, field, go, cancel, say
	page.rename, page.copy, page.delete = rename, copy, delete
	SetTask("save")
	function page.Refresh()
		deleting = nil
		Refresh()
	end
end)
