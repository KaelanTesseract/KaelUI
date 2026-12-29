-- General settings: the login message, the language, moving the interface's parts.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

O.AddTab("general", L["General"], function(page)
	local function Label(text, y, width)
		local label = UI.Text(page, "body")
		label:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y)
		label:SetWidth(width or O.INNER - 170)
		label:SetText(text)
		O.Mark(page, text, y)
	end
	Label(L["Tell me at login if my addons differ from the profile"], -44, O.INNER - 50)
	page.message = O.Switch(page, function()
		KaelUIDB.addons.quiet = not KaelUIDB.addons.quiet or nil
		page.Refresh()
	end)
	page.message:SetPoint("TOPRIGHT", page, "TOPRIGHT", -2, -48)

	Label(L["Size of the displays"], -112)
	page.size = O.Dropdown(page, function()
		return { { text = L["Small"], value = 0.6 }, { text = L["Normal"], value = 0.72 }, { text = L["Large"], value = 0.85 }, { text = L["Very large"], value = 1 } }
	end, function() return K:GetDB("UnitFrames").scale end, function(value)
		K:GetDB("UnitFrames").scale = value
		K:RefreshStyle()
	end)
	page.size:SetWidth(150)
	page.size:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -106)

	Label(L["Language (after /reload)"], -156)
	page.language = O.Dropdown(page, function()
		local list = {}
		for i, own in ipairs(K:Languages()) do list[i] = { text = own[1], value = own[2] } end
		return list
	end, function() return KaelUIDB.language or false end, function(value) KaelUIDB.language = value or nil end) -- (not applied now: half of the words would stay)
	page.language:SetWidth(150)
	page.language:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -150)

	local quests = O.Rows(page, -200)
	local shown = { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }
	local function Quests(label, key)
		quests.Add(label, shown, function() return K:GetDB("UnitFrames") end, key, function() K:RefreshStyle() end)
	end
	Quests(L["XP of finished quests"], "questsReady")
	Quests(L["XP of the quest log"], "questsAll")
	page.quests = quests.drops

	page.move = UI.Button(page, L["Move the interface's parts"], function()
		O.window:Hide()
		K:SetMoving(true)
	end)
	page.move:SetWidth(O.INNER)
	O.Mark(page, L["Move the interface's parts"], quests.y - 6)
	page.move:SetPoint("TOPLEFT", page, "TOPLEFT", 0, quests.y - 6)

	page.help = UI.Button(page, L["Help and what's new"], function()
		O.window:Hide()
		O.ShowHelp()
	end)
	page.help:SetWidth(O.INNER)
	O.Mark(page, L["Help and what's new"], quests.y - 50)
	page.help:SetPoint("TOPLEFT", page.move, "BOTTOMLEFT", 0, -8)

	function page.Refresh()
		page.message.Set(KaelUIDB.addons.quiet and "off" or "on")
		page.language.Refresh()
		page.size.Refresh()
		quests.Refresh()
	end
end)
