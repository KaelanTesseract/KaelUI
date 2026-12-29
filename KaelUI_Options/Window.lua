-- The menu: a panel down the right edge of the screen, fading into the game. The strip of icons holds the groups, the chips above
-- a page the pages of its group; the field at the top finds single settings.
-- Closes when a fight begins.
local _, O = ...
local K = KaelUI
local Style = K.Style
local L = K.L
local UI = K.UI

local STRIP, MARGIN = 56, 22
local WIDTH, FADE = 430, 240
local DARK = 0.94
O.INNER = WIDTH - STRIP - 2 * MARGIN
local CHIPS, CHIP, FOOT = 62, 27, 22 -- (where the chips begin, a row of them, the room below)
local LIFT = 38 -- (pages begin this far down, from the time they had a title of their own)

-- Which page belongs where: { page, its short name if the full one is too long for a chip }. still: it fits by itself (a list that
-- scrolls, and a card beside the window that a scrolling page would cut off). lift: if it begins higher up than the others.
local GROUPS = {
	{ name = "Interface", shape = "tab_general", { "general" }, { "look" } },
	{ name = "Profiles and addons", shape = "tab_profiles", { "profiles", "Profiles", lift = 30 }, { "characters", lift = 30 }, { "addons", still = true, lift = 22 } },
	{ name = "Combat", shape = "state_fight", { "bars" }, { "plates", "Plates" }, { "meter", "Damage" }, { "procs" } },
	{ name = "Group and healing", shape = "tab_group", { "group" }, { "crew" }, { "clicks" } },
	{ name = "Buffs and supplies", shape = "tab_remind", { "remind", "Reminders" }, { "auras" }, { "supplies" }, { "restock", "Restock" } },
	{ name = "Windows", shape = "tab_windows", { "windows", "Our windows" }, { "bags" }, { "mail" }, { "skins", "The game's" } },
	{ name = "Chat and tooltips", shape = "tab_chat", { "chat" }, { "tips" } },
	{ name = "Quality of Life", shape = "tab_qol", { "qol", "Helpers" }, { "feed" }, { "zone" }, { "boss" }, { "way" }, { "books", "Books" }, { "rares", "Rares" }, { "fishing" }, { "radar" }, { "flight" }, { "away" } },
}
O.GROUPS = GROUPS

local window = CreateFrame("Frame", nil, UIParent)
O.window = window
window:Hide()
window:SetWidth(WIDTH)
window:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, 0)
window:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
window:SetFrameStrata("HIGH")
window:EnableMouse(true)

local back = window:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints(window)
local fade = window:CreateTexture(nil, "BACKGROUND")
fade:SetPoint("TOPRIGHT", window, "TOPLEFT", 0, 0)
fade:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", 0, 0)
fade:SetWidth(FADE)
fade:SetColorTexture(1, 1, 1, 1)
local ground = UI.Shape(window, "BACKGROUND", "card") -- (of the design with a frame)
ground:SetAllPoints(window)
local strip = window:CreateTexture(nil, "BORDER")
strip:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
strip:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", 0, 0)
strip:SetWidth(STRIP)
strip:SetColorTexture(0, 0, 0, 0.35)

local appear = window:CreateAnimationGroup()
local alpha = appear:CreateAnimation("Alpha")
alpha:SetFromAlpha(0)
alpha:SetToAlpha(1)
alpha:SetDuration(0.15)

local tabs = {} -- page -> { label, build, group, page, scroll }
O.tabs = tabs

local function StripButton(shape, y, name, onClick)
	local button = CreateFrame("Button", nil, window)
	button:SetSize(40, 40)
	button:SetPoint("TOPRIGHT", window, "TOPRIGHT", -8, y)
	button.light = UI.Shape(button, "BACKGROUND", "button")
	button.light:SetAllPoints(button)
	button.icon = UI.Shape(button, "ARTWORK", shape)
	button.icon:SetSize(22, 22)
	button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
	function button.Draw()
		local current = button.group ~= nil and tabs[O.current] ~= nil and tabs[O.current].group == button.group
		UI.Paint(button.light, "highlight", current and 0.16 or button.hover and 0.07 or 0)
		UI.Paint(button.icon, current and "highlight" or button.hover and "ink" or "muted")
	end
	button:SetScript("OnEnter", function()
		button.hover = true
		button.Draw()
		if not name then return end
		GameTooltip:SetOwner(button, "ANCHOR_LEFT")
		GameTooltip:SetText(name)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		button.hover = false
		button.Draw()
		if name then GameTooltip:Hide() end
	end)
	button:SetScript("OnClick", onClick)
	return button
end

O.close = StripButton("close", -18, nil, function() window:Hide() end)
O.strip = {}

local function DrawStrip()
	O.close.Draw()
	for _, button in ipairs(O.strip) do button.Draw() end
end

-- build(page) once, when first shown; page.Refresh() each time it is shown.
function O.AddTab(key, label, build)
	local tab = { label = label, short = label, build = build }
	tabs[key] = tab
	for _, group in ipairs(GROUPS) do
		for _, own in ipairs(group) do
			if own[1] == key then
				tab.group, tab.own, tab.short = group, own, own[2] and L[own[2]] or label
				if group.button then return end
				group.button = StripButton(group.shape, 0, L[group.name], function() O.Show(group.last or group.First()) end)
				group.button.group = group
				function group.First() for _, one in ipairs(group) do if tabs[one[1]] then return one[1] end end end
			end
		end
	end
end

local function PlaceStrip() -- (a group whose modules are all missing has no icon)
	if #O.strip > 0 then return end
	for _, group in ipairs(GROUPS) do
		if group.button then
			O.strip[#O.strip + 1] = group.button
			group.button:ClearAllPoints()
			group.button:SetPoint("TOPRIGHT", window, "TOPRIGHT", -8, -38 - #O.strip * 48)
		end
	end
end

-- ---- the top: the group's name, the search, a chip for each page ---------------------------------------------------------------
local title = UI.Text(window, "title")
UI.Dress(window, ground, { sign = "tab_general", height = 48, side = function() return true end, place = function(shift)
	title:SetPoint("TOPLEFT", window, "TOPLEFT", MARGIN + 2 + (shift > 0 and shift - 2 or 0), shift > 0 and -21 or -26)
end })
O.title = title
O.chips = {}

local function PlaceChips(group) -- how far down they reach
	local x, y = 0, CHIPS
	local n = 0
	for _, own in ipairs(group) do
		local tab = tabs[own[1]]
		if tab then
			n = n + 1
			local chip = O.chips[n] or UI.Chip(window, "", function(chip) O.Show(chip.key) end)
			O.chips[n], chip.key = chip, own[1]
			chip.Set(tab.short, own[1] == O.current)
			if x > 0 and x + chip:GetWidth() > O.INNER + 8 then x, y = 0, y + CHIP end
			chip:ClearAllPoints()
			chip:SetPoint("TOPLEFT", window, "TOPLEFT", MARGIN - 6 + x, -y)
			chip:Show()
			x = x + chip:GetWidth() + 2
		end
	end
	for i = n + 1, #O.chips do O.chips[i]:Hide() end
	return y + CHIP + 7
end

-- ---- a page, in a pane that scrolls if it is longer than the window --------------------------------------------------------------
local function Pane(tab)
	local scroll = UI.Scroller(window)
	scroll:Hide()
	local sheet = CreateFrame("Frame", nil, scroll)
	scroll:SetScrollChild(sheet)
	local mark = window:CreateTexture(nil, "ARTWORK")
	mark:SetColorTexture(1, 1, 1, 0.25)
	mark:Hide()
	scroll.sheet, scroll.mark = sheet, mark
	scroll.seen, scroll.all = 0, 0
	function scroll.Mark()
		local more = scroll:IsShown() and scroll.all > scroll.seen + 1
		mark:SetShown(more)
		if not more then return end
		mark:SetSize(3, scroll.seen * scroll.seen / scroll.all)
		mark:ClearAllPoints()
		mark:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 0, -scroll.seen * scroll:GetVerticalScroll() / scroll.all)
	end
	scroll:HookScript("OnMouseWheel", scroll.Mark)
	scroll:SetScript("OnHide", function() mark:Hide() end)
	tab.scroll = scroll
	return sheet
end

local function Lift(tab) return tab.own.lift or LIFT end

-- As high as what stands on it, but never lower than the pane.
local function Measure(tab)
	local scroll, page = tab.scroll, tab.page
	if not scroll then return end
	local head, foot = scroll:GetTop(), scroll:GetBottom() -- (asking for these has the game work the places out at once)
	local seen = head and foot and head - foot or scroll:GetHeight()
	scroll.sheet:SetSize(O.INNER, seen)
	local top, low = page:GetTop(), nil
	for _, list in ipairs(top and { { page:GetRegions() }, { page:GetChildren() } } or {}) do
		for _, one in ipairs(list) do
			local bottom = one:IsShown() and one:GetBottom()
			if bottom and (not low or bottom < low) then low = bottom end
		end
	end
	local all = low and math.max(seen, top - low - Lift(tab) + 10) or seen
	scroll.seen, scroll.all = seen, all
	scroll.sheet:SetSize(O.INNER, all)
	scroll.To(scroll:GetVerticalScroll())
	scroll.Mark()
end

local function Hide(tab)
	if not tab.page then return end
	tab.page:Hide()
	if tab.scroll then tab.scroll:Hide() end
end

local function Build(key)
	local tab = tabs[key]
	if tab.page then return tab end
	local still = tab.own.still
	local page = CreateFrame("Frame", nil, still and window or Pane(tab))
	tab.page = page
	page.key = key
	page:Hide()
	if not still then
		page:SetPoint("TOPLEFT", tab.scroll.sheet, "TOPLEFT", 0, Lift(tab))
		page:SetPoint("BOTTOMRIGHT", tab.scroll.sheet, "BOTTOMRIGHT", 0, 0)
		tab.scroll.sheet:SetSize(O.INNER, 1)
	end
	tab.build(page)
	return tab
end

function O.Show(key)
	if not tabs[key] then key = "addons" end
	O.current = key
	if not O.search then O.CreateSearch() end
	O.found:Hide() -- (first: an emptied field shows the page again if the list is still there)
	if O.search:GetText() ~= "" then O.search:SetText("") end
	PlaceStrip()
	for name, tab in pairs(tabs) do if name ~= key then Hide(tab) end end
	local tab = Build(key)
	tab.group.last = key
	title:SetText(L[tab.group.name])
	O.Fit(title, O.INNER - 136)
	local top = PlaceChips(tab.group)
	if tab.scroll then
		tab.scroll:ClearAllPoints()
		tab.scroll:SetPoint("TOPLEFT", window, "TOPLEFT", MARGIN, -top)
		tab.scroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -STRIP - MARGIN + 10, FOOT)
		tab.scroll:Show()
	else
		tab.page:ClearAllPoints()
		tab.page:SetPoint("TOPLEFT", window, "TOPLEFT", MARGIN, Lift(tab) - top)
		tab.page:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -STRIP - MARGIN, FOOT)
	end
	DrawStrip()
	if not window:IsShown() then
		window:Show()
		appear:Play()
	end
	tab.page:Show()
	tab.page.Refresh()
	Measure(tab)
	C_Timer.After(0, function() if O.current == key and tab.page:IsVisible() then Measure(tab) end end) -- (texts know their height a moment later)
end

-- ---- finding a setting --------------------------------------------------------------------------------------------------------------
-- Every page says what stands on it and how far down (O.Rows does so by itself). more: further words it is found by.
local marks = {}
function O.Mark(page, label, y, more)
	if page.key then marks[#marks + 1] = { key = page.key, label = strtrim(label), y = y, words = K.Lower(label .. " " .. (more or "")) } end
end

local function Order(key) -- (as in the menu)
	local n = 0
	for _, group in ipairs(GROUPS) do for _, own in ipairs(group) do n = n + 1; if own[1] == key then return n end end end
end

function O.Find(text)
	for _, group in ipairs(GROUPS) do for _, own in ipairs(group) do if tabs[own[1]] then Build(own[1]) end end end
	local list, words = {}, {}
	for word in K.Lower(text):gmatch("%S+") do words[#words + 1] = word end
	local function Fits(where) for _, word in ipairs(words) do if not where:find(word, 1, true) then return false end end return #words > 0 end
	for key, tab in pairs(tabs) do
		if Fits(K.Lower(tab.label .. " " .. tab.short)) then list[#list + 1] = { key = key, label = tab.label, y = 0, whole = true } end
	end
	for _, one in ipairs(marks) do if Fits(one.words) then list[#list + 1] = one end end
	table.sort(list, function(a, b)
		if (a.whole or false) ~= (b.whole or false) then return a.whole == true end
		local x, y = Order(a.key), Order(b.key)
		if x ~= y then return x < y end
		return a.y > b.y
	end)
	return list
end

function O.Go(one)
	O.Show(one.key)
	local tab = tabs[one.key]
	if one.whole or not tab.scroll then return end
	tab.scroll.To(-one.y - Lift(tab) - 80)
	tab.scroll.Mark()
	local page = tab.page
	if not page.flash then
		page.flash = CreateFrame("Frame", nil, page)
		page.flash.back = UI.Shape(page.flash, "BACKGROUND", "button")
		page.flash.back:SetAllPoints(page.flash)
		page.flash:SetFrameLevel(page:GetFrameLevel())
		page.flash:SetHeight(36)
		page.flash:SetAlpha(0)
		local fading = page.flash:CreateAnimationGroup()
		local out = fading:CreateAnimation("Alpha")
		out:SetFromAlpha(1)
		out:SetToAlpha(0)
		out:SetDuration(2.5)
		page.fading = fading
	end
	UI.Paint(page.flash.back, "highlight", 0.2)
	page.flash:ClearAllPoints()
	page.flash:SetPoint("TOPLEFT", page, "TOPLEFT", -6, one.y + 3)
	page.flash:SetPoint("RIGHT", page, "RIGHT", 6, 0)
	page.fading:Stop()
	page.fading:Play()
end

-- The field and the list are made with the first page: they need the pieces of the other files.
function O.CreateSearch()
	local ROW, SEEN = 42, 20
	local found = CreateFrame("Frame", nil, window)
	found:Hide()
	found:SetPoint("TOPLEFT", window, "TOPLEFT", MARGIN, -CHIPS)
	found:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -STRIP - MARGIN, FOOT)
	O.found = found
	found.none = UI.Text(found, "body", "muted")
	found.none:SetPoint("TOPLEFT", found, "TOPLEFT", 4, -8)
	found.none:SetWidth(O.INNER - 8)
	found.none:SetText(L["No setting by that name."])
	found.list = O.List(found, O.INNER + 8, SEEN, ROW, function(row)
		row.name = UI.Text(row, "body")
		row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -4)
		row.where = UI.Text(row, "tipSmall", "muted")
		row.where:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -23)
		row:SetScript("OnClick", function() O.Go(row.item) end)
	end, function(row, one)
		local tab = tabs[one.key]
		row.name:SetText(one.label)
		O.Fit(row.name, O.INNER - 20)
		row.where:SetText(one.whole and L[tab.group.name] or L[tab.group.name] .. " > " .. tab.short)
	end)
	found.list:SetPoint("TOPLEFT", found, "TOPLEFT", -4, 0)
	O.search = UI.Field(window, L["Search"], function(text)
		if text == "" then
			if found:IsShown() then O.Show(O.current) end
			return
		end
		local tab = tabs[O.current]
		if tab then Hide(tab) end
		for _, chip in ipairs(O.chips) do chip:Hide() end
		title:SetText(L["Search"])
		local list = O.Find(text)
		found.list.offset = 0
		found.list.Set(list)
		found.none:SetShown(#list == 0)
		found:Show()
	end, function()
		if found:IsShown() and found.list.items[1] then O.Go(found.list.items[1]) end
	end)
	O.search:SetSize(128, 28)
	O.search:SetPoint("TOPRIGHT", window, "TOPRIGHT", -STRIP - MARGIN, -24)
	O.search:HookScript("OnEscapePressed", function() O.search:SetText("") end)
end

-- The command again closes the menu.
function O.Toggle(key)
	if window:IsShown() and O.current == key then window:Hide() else O.Show(key) end
end

UI.OnStyle(function()
	window:SetScale(Style.Scale())
	local r, g, b = Style.Color("menu")
	back:SetColorTexture(r, g, b, DARK)
	UI.Paint(ground, "menu", 0.97)
	ground:SetShown(UI.Framed())
	local inside, top = UI.Framed() and -5 or 0, UI.Framed() and -53 or 0 -- (within the rim, below the plate)
	strip:SetPoint("TOPRIGHT", window, "TOPRIGHT", inside, top)
	strip:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", inside, -inside)
	strip:SetWidth(STRIP + inside)
	back:SetShown(not UI.Framed())
	fade:SetShown(not UI.Framed())
	fade:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0), CreateColor(r, g, b, DARK))
	DrawStrip()
end)
window:RegisterEvent("PLAYER_REGEN_DISABLED")
window:SetScript("OnEvent", function() window:Hide() end)
window:SetScript("OnHide", function()
	if O.search then
		O.found:Hide()
		O.search:ClearFocus()
		O.search:SetText("")
	end
	if O.menu then O.menu.catcher:Hide() end
	if O.OnClose then O.OnClose() end
end)

K:RegisterModule("Options", {})
