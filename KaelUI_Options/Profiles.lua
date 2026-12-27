-- The interface's profiles: pick one, then use, rename, copy or delete it; hand one on as a text, or take one in.
local _, O = ...
local K = KaelUI
local L = K.L
local Style = K.Style
local Profiles = K.Profiles
local UI = K.UI

local TREES = 4 -- (at the most)
local page, list, field, share
local picked -- the one the buttons work on
local task = { kind = "new" } -- what the name is for: "new", "copy" or "rename" (from)
local deleting = false
local LABELS = { new = "Save as a new profile", copy = "Copy", rename = "Rename" }

local function Refresh()
	local mine, items = K:GetProfile(), {}
	if not KaelUIDB.profiles[picked or ""] then picked = mine end
	for i, name in ipairs(Profiles.List()) do items[i] = { name = name, users = table.concat(Profiles.Users(name), ", "), mine = name == mine } end
	list.Set(items)
	page.use.SetUsable(picked ~= mine)
	page.rename.SetUsable(picked ~= K.STANDARD)
	page.delete.label:SetText(L[deleting and "Really?" or picked == K.STANDARD and "Empty it" or "Delete"])
	page.go.label:SetText(L[LABELS[task.kind]])
	page.cancel.SetUsable(task.kind ~= "new")
	local trees = Profiles.Trees()
	page.treeWords:SetShown(#trees > 0)
	for i, row in ipairs(page.trees) do
		row.tree = trees[i]
		row.name:SetText(row.tree and row.tree.name or "")
		row.drop:SetShown(row.tree ~= nil)
		if row.tree then row.drop.Refresh() end
	end
end

local function Say(text, color)
	page.say:SetText(text or "")
	page.say:SetTextColor(Style.Color(color or "rep"))
end

local function SetTask(kind)
	task = { kind = kind, from = picked }
	deleting = false
	field:SetText(kind == "new" and "" or picked)
	if kind ~= "new" then field:SetFocus() end
	Refresh()
end

local function Go()
	local name, why
	if task.kind == "rename" then name, why = Profiles.Rename(task.from, field:GetText())
	else name, why = Profiles.Add(field:GetText(), task.kind == "copy" and task.from or K:GetProfile()) end -- (a new one: as all is set now)
	local new = task.kind == "new"
	if not name then return Say(why, "bad") end
	picked = name
	SetTask("new")
	field:ClearFocus()
	Say(new and L["Done. It has all your current settings."] or L["Done."])
end

local function Create(row)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.name:SetWidth(170)
	row.name:SetWordWrap(false)
	row.users = UI.Text(row, "note", "muted")
	row.users:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	row.users:SetWidth(O.INNER - 190)
	row.users:SetJustifyH("RIGHT")
	row.users:SetWordWrap(false)
	row:SetScript("OnClick", function()
		picked = row.item.name
		Say()
		SetTask("new")
	end)
end

local function Fill(row, item)
	row.selected = item.name == picked
	row.name:SetText(item.name)
	row.name:SetTextColor(Style.Color(item.mine and "rep" or "ink"))
	row.users:SetText(item.users)
end

O.AddTab("profiles", L["Interface profiles"], function(frame)
	page = frame
	local function Words(text, y)
		local words = UI.Text(page, "note", "muted")
		words:SetPoint("TOPLEFT", page, "TOPLEFT", 2, y)
		words:SetWidth(O.INNER)
		words:SetText(text)
		return words
	end
	Words(L["A profile keeps every setting, place and colour. The green one is in use here; beside each are the characters using it."], -34)
	list = O.List(page, O.INNER + 8, 8, 34, Create, Fill)
	list:SetPoint("TOPLEFT", page, "TOPLEFT", -2, -88)
	page.use = UI.Button(page, L["Use for this character + reload"], function()
		Profiles.Use(picked)
		ReloadUI()
	end, true)
	page.use:SetWidth(O.INNER)
	page.use:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -372)
	local third = (O.INNER - 16) / 3
	local function Small(label, index, onClick)
		local button = UI.Button(page, label, onClick)
		button:SetWidth(third)
		button:SetPoint("TOPLEFT", page, "TOPLEFT", index * (third + 8), -412)
		return button
	end
	page.rename = Small(L["Rename"], 0, function() SetTask("rename") end)
	page.copy = Small(L["Copy"], 1, function() SetTask("copy") end)
	page.delete = Small(L["Delete"], 2, function()
		if not deleting then
			deleting = true
			Say(picked == K:GetProfile() and L["This is the one in use. Deleting it loads the interface anew."] or nil, "warn")
			return Refresh()
		end
		if Profiles.Delete(picked) then return ReloadUI() end
		SetTask("new")
		Say(L["Done."])
	end)
	field = O.Field(page, L["Name of the profile"], nil, Go)
	field:SetWidth(O.INNER)
	field:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -466)
	page.go = UI.Button(page, "", Go)
	page.go:SetWidth(O.INNER * 0.64 - 4)
	page.go:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -506)
	page.cancel = UI.Button(page, L["Cancel"], function() SetTask("new"); Say() end)
	page.cancel:SetWidth(O.INNER * 0.36 - 4)
	page.cancel:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -506)
	page.say = UI.Text(page, "note")
	page.say:SetWidth(O.INNER)
	page.say:SetPoint("TOPLEFT", page, "TOPLEFT", 2, -550)

	Words(L["Handing on: the text holds the chosen profile. To take one in, paste its text here."], -612)
	share = O.Field(page, L["Text of a profile"], nil, function() page.take:Click() end)
	share:SetMaxLetters(0)
	share:SetWidth(O.INNER)
	share:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -654)
	local half = O.INNER / 2 - 4
	page.give = UI.Button(page, L["Show the text"], function()
		share:SetText(Profiles.ToText(picked) or "")
		share:SetFocus()
		share:HighlightText()
		Say(L["Copy it with Ctrl+C."])
	end)
	page.give:SetWidth(half)
	page.give:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -694)
	page.take = UI.Button(page, L["Take in"], function()
		local name, why = Profiles.FromText(share:GetText())
		if not name then return Say(why, "bad") end
		share:SetText("")
		share:ClearFocus()
		picked = name
		SetTask("new")
		Say(L["Taken in: %s"]:format(name))
	end)
	page.take:SetWidth(half)
	page.take:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -694)
	page.treeWords = Words(L["A profile for each kind of talents: whichever has the most points decides, and the profile is offered as soon as it changes."], -756)
	page.trees = {}
	for i = 1, TREES do
		local row, y = {}, -796 - (i - 1) * 38
		row.name = UI.Text(page, "body")
		row.name:SetPoint("TOPLEFT", page, "TOPLEFT", 2, y - 7)
		row.name:SetWidth(O.INNER * 0.44)
		row.name:SetWordWrap(false)
		row.drop = O.Dropdown(page, function()
			local list = { { text = L["None of its own"], value = false } }
			for _, name in ipairs(Profiles.List()) do list[#list + 1] = { text = name, value = name } end
			return list
		end, function() return row.tree and Profiles.OfTree(row.tree.id) or false end, function(name)
			Profiles.SetTree(row.tree.id, name or nil)
			Refresh()
		end)
		row.drop:SetWidth(O.INNER * 0.56 - 8)
		row.drop:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, y)
		page.trees[i] = row
	end
	page.list, page.field, page.share = list, field, share
	function page.Refresh()
		picked = nil
		Say()
		share:SetText("")
		SetTask("new")
		field:ClearFocus()
	end
end)
