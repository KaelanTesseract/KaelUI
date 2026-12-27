-- The look of everything: tone, accent, corners, letters, bars, and single colours. Changes show at once.
local _, O = ...
local K = KaelUI
local L = K.L
local Style = K.Style
local UI = K.UI

local COLORS = { { "menu", "Ground" }, { "card", "Cards" }, { "highlight", "Accent" }, { "ink", "Text" }, { "soft", "Quieter text" }, { "muted", "Side notes" }, { "mana", "Mana and markings" }, { "cast", "Casting" },
	{ "warn", "Little health" }, { "bad", "Very little health" }, { "rep", "Good and done" }, { "xp", "Experience" } }
local OWN = "own"

local function DB() return K:GetDB("Style") end

O.AddTab("look", L["Look"], function(page)
	local rows
	local waiting = false
	local function Redraw() -- (once, however often the picker calls while it is dragged)
		if waiting then return end
		waiting = true
		C_Timer.After(0.15, function()
			waiting = false
			K:RefreshStyle()
			page.Refresh()
		end)
	end
	local drops = {}
	page.drops, page.swatches = drops, {}
	-- One choice that sets several colours at once; "my own" is only shown while none of them fits.
	local function Set(name, label, list, fits, put, y)
		local text = UI.Text(page, "body")
		text:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y - 6)
		text:SetText(label)
		O.Mark(page, label, y)
		local function Now()
			for _, own in ipairs(list) do if fits(own) then return own.key end end
			return OWN
		end
		local drop = O.Dropdown(page, function()
			local choices = {}
			for i, own in ipairs(list) do choices[i] = { text = L[own.name], value = own.key } end
			if Now() == OWN then choices[#choices + 1] = { text = L["My own"], value = OWN } end
			return choices
		end, Now, function(key)
			for _, own in ipairs(list) do if own.key == key then put(own) end end
			K:RefreshStyle()
			page.Refresh()
		end)
		drop:SetWidth(190)
		drop:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, y)
		drops[name] = drop
	end
	local top = O.Heading(page, L["Colours"], -44)
	Set("tone", L["Tone"], Style.TONES, function(own)
		local colors = DB().colors
		return colors.menu == own.menu and colors.card == own.card
	end, function(own)
		local colors = DB().colors
		colors.menu, colors.card, colors.panel = own.menu, own.card, own.panel
	end, top)
	Set("accent", L["Accent"], Style.ACCENTS, function(own) return DB().colors.highlight == own.color end, function(own) DB().colors.highlight = own.color end, top - 38)

	rows = O.Rows(page, top - 76, 38)
	local function Percent(...)
		local list = {}
		for i, value in ipairs({ ... }) do list[i] = { text = ("%d %%"):format(value * 100 + 0.5), value = value } end
		return list
	end
	local function After() K:RefreshStyle() end
	rows.Head(L["Windows"])
	local signs = setmetatable({}, { -- (one that isn't there now: then ours are to be seen)
		__index = function()
			for _, own in ipairs(UI.ClassSigns()) do if own.key == DB().classSigns then return own.key end end
			return "own"
		end,
		__newindex = function(_, _, value) DB().classSigns = value end,
	})
	local designs = {}
	for i, own in ipairs(UI.DESIGNS) do designs[i] = { text = L[own.name], value = own.key } end
	rows.Add(L["Design"], designs, DB, "design", After)
	rows.Add(L["Class signs"], function()
		local list = { { text = L["Plain, in one colour"], value = "own" } }
		for _, own in ipairs(UI.ClassSigns()) do list[#list + 1] = { text = own.name, value = own.key } end
		return list
	end, function() return signs end, "value", After)
	rows.Add(L["Window opacity"], Percent(1, 0.9, 0.8, 0.7), DB, "solid", After)
	rows.Add(L["Corners"], { { text = L["Round"], value = "round" }, { text = L["Slightly round"], value = "soft" }, { text = L["Square"], value = "square" } }, DB, "corners", After)
	rows.Add(L["Bars"], { { text = L["Plain"], value = Style.BARS.flat }, { text = L["Soft shading"], value = Style.BARS.soft }, { text = L["Glossy"], value = Style.BARS.gloss } }, DB, "texture", After)
	rows.Head(L["Writing"])
	rows.Add(L["Letters"], { { text = L["Narrow and modern"], value = "barlow" }, { text = "Arial Narrow", value = "arial" }, { text = L["The game's"], value = "game" } }, DB, "face", After)
	rows.Add(L["Strength of the letters"], { { text = L["Fine"], value = "light" }, { text = L["Normal"], value = "regular" }, { text = L["Strong"], value = "medium" } }, DB, "letters", After)
	rows.Add(L["Size of the letters"], Percent(0.9, 1, 1.1, 1.2), DB, "textScale", After)
	page.rows = rows

	local head = UI.Text(page, "note", "muted")
	head:SetPoint("TOPLEFT", page, "TOPLEFT", 4, rows.y - 18)
	head:SetWidth(O.INNER)
	head:SetText(L["Single colours. Left click: choose, right click: as it was"])
	local half = O.INNER / 2
	for i, own in ipairs(COLORS) do
		local swatch = CreateFrame("Button", nil, page)
		page.swatches[own[1]] = swatch
		swatch:SetSize(half - 6, 30)
		swatch:SetPoint("TOPLEFT", page, "TOPLEFT", (i - 1) % 2 * (half + 6), rows.y - 56 - math.floor((i - 1) / 2) * 34)
		swatch:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		swatch.back = UI.Shape(swatch, "BACKGROUND", "button")
		swatch.back:SetAllPoints(swatch)
		swatch.edge = swatch:CreateTexture(nil, "BORDER")
		swatch.edge:SetColorTexture(1, 1, 1, 0.25)
		swatch.edge:SetSize(20, 20)
		swatch.edge:SetPoint("LEFT", swatch, "LEFT", 5, 0)
		swatch.color = swatch:CreateTexture(nil, "ARTWORK")
		swatch.color:SetSize(18, 18)
		swatch.color:SetPoint("CENTER", swatch.edge, "CENTER", 0, 0)
		swatch.name = UI.Text(swatch, "note")
		swatch.name:SetPoint("LEFT", swatch, "LEFT", 32, 0)
		swatch.name:SetWidth(half - 42)
		swatch.name:SetWordWrap(false)
		swatch.name:SetText(L[own[2]])
		O.Mark(page, L[own[2]], rows.y - 56 - math.floor((i - 1) / 2) * 34, L["Colours"])
		function swatch.Draw()
			local r, g, b = Style.Color(own[1])
			swatch.color:SetColorTexture(r, g, b, 1)
			swatch.name:SetTextColor(Style.Color("ink"))
			UI.Paint(swatch.back, "ink", swatch.hover and 0.14 or 0.05)
		end
		swatch:SetScript("OnEnter", function() swatch.hover = true; swatch.Draw() end)
		swatch:SetScript("OnLeave", function() swatch.hover = false; swatch.Draw() end)
		swatch:SetScript("OnClick", function(_, button)
			if button == "RightButton" then
				Style.SetColor(own[1])
				return Redraw()
			end
			local before = rawget(DB().colors, own[1])
			local r, g, b = Style.Color(own[1])
			ColorPickerFrame:SetupColorPickerAndShow({ r = r, g = g, b = b, hasOpacity = false,
				swatchFunc = function()
					Style.SetColor(own[1], ColorPickerFrame:GetColorRGB())
					Redraw()
				end,
				cancelFunc = function()
					DB().colors[own[1]] = before
					Redraw()
				end })
		end)
	end

	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, rows.y - 272)
	note:SetWidth(O.INNER)
	note:SetText(L["Some words only take a new colour once the interface is loaded anew."])
	page.reload = UI.Button(page, L["Load the interface anew"], function() ReloadUI() end)
	page.reload:SetWidth(O.INNER)
	page.reload:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 316)
	local sure = false
	page.reset = UI.Button(page, "", function()
		if not sure then
			sure = true
			return page.Refresh(true)
		end
		local db = DB()
		for key in pairs(db.colors) do db.colors[key] = nil end
		for _, key in ipairs({ "design", "classSigns", "solid", "corners", "texture", "face", "letters", "textScale" }) do db[key] = nil end
		K:RefreshStyle()
		page.Refresh()
	end)
	page.reset:SetWidth(O.INNER)
	page.reset:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 356)

	function page.Refresh(asked)
		if asked ~= true then sure = false end
		page.reset.label:SetText(sure and L["Really put all of this page back?"] or L["As it was at first"])
		for _, drop in pairs(drops) do drop.Refresh() end
		for _, swatch in pairs(page.swatches) do swatch.Draw() end
		rows.Refresh()
	end
end)
