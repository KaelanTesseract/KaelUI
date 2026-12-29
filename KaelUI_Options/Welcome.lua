-- The first start: a few questions over the whole screen, each answer to be seen at once. The player's character sits by the fire
-- beside them. What needs a reload happens at the end, together.
-- Shown as long as KaelUIDB.welcome is set (DB.lua, for new saved data only), or this character is among KaelUIDB.unasked (LoginCheck.lua, its
-- first time with KaelUI); /kui welcome shows it again.
local _, O = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local HEIGHT = 1080 -- (of the view, whatever the screen has)
local LEFT, INNER = 120, 830 -- (the column with the questions)
local TOP = 268 -- (where a page's own part begins)
local COLUMNS, GAP, TILE = 5, 12, 176
local ENTER, TURN = 1.4, 0.35 -- (seconds: the view, a page)
local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"

local stage, front, camp, step
local pages = {} -- { name, frame, Refresh, sample = which picture stands at the right }
local samples = {} -- key -> its frame, with Draw()
local wish = { bars = true, chat = true, parts = {} } -- parts: folder -> on

-- Our parts that others may replace, their sign, and the addons known to do the same.
local PARTS = {
	{ "KaelUI_Bars", "Action bars", "tab_bars", { "Bartender4", "Dominos", "ElvUI" } },
	{ "KaelUI_Chat", "Chat", "tab_chat", { "Prat-3.0", "Chattynator", "ElvUI" } },
	{ "KaelUI_Bags", "Bags", "tab_bags", { "Bagnon", "Baganator", "BetterBags", "AdiBags", "ArkInventory", "ElvUI" } },
	{ "KaelUI_Nameplates", "Nameplates", "tab_plates", { "Plater", "Platynator", "TidyPlates_ThreatPlates", "Kui_Nameplates", "ElvUI" } },
	{ "KaelUI_Group", "Group and healing", "tab_group", { "Cell", "Grid2", "VuhDo", "HealBot", "ElvUI" } },
	{ "KaelUI_Map", "Map and quest list", "map_track", { "SexyMap", "Leatrix_Maps", "ElvUI" } },
	{ "KaelUI_Meter", "Damage meter", "tab_meter", { "Details", "Skada", "Recount" } },
	{ "KaelUI_Tooltips", "Tooltips", "menu_help", { "TipTac", "TinyTooltip", "ElvUI" } },
	{ "KaelUI_Mail", "Mailbox", "tab_mail", { "Postal", "TSM" } },
	{ "KaelUI_Windows", "Other windows", "tab_windows", { "ElvUI" } },
}

local function Ease(x)
	x = math.max(0, math.min(1, x))
	return x * x * (3 - 2 * x)
end

local function Words(parent, size, color, x, y, width, text)
	local words = UI.Text(parent, size, color)
	words:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	words:SetWidth(width)
	words:SetText(text)
	return words
end

local function Page(name, title, about, sample, build)
	local page = { name = name, sample = sample, frame = CreateFrame("Frame", nil, front) }
	page.frame:SetPoint("TOPLEFT", front, "TOPLEFT", LEFT, 0)
	page.frame:SetSize(INNER, HEIGHT)
	page.frame:Hide()
	page.title = Words(page.frame, "flightBig", "ink", -3, -84, INNER + 60, title)
	Words(page.frame, "flightSmall", "soft", 0, -188, INNER, about)
	pages[#pages + 1] = page
	build(page, page.frame)
end

-- A field to be clicked, brighter while chosen.
local function Field(parent, x, y, width, height, onClick)
	local field = CreateFrame("Button", nil, parent)
	field:SetSize(width, height)
	field:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	local back = UI.Shape(field, "BACKGROUND", "button")
	back:SetAllPoints(field)
	local mark = field:CreateTexture(nil, "ARTWORK")
	mark:SetColorTexture(1, 1, 1, 1)
	mark:SetHeight(2)
	mark:SetPoint("BOTTOMLEFT", field, "BOTTOMLEFT", 14, 0)
	mark:SetPoint("BOTTOMRIGHT", field, "BOTTOMRIGHT", -14, 0)
	function field.Draw()
		UI.Paint(back, "ink", (field.on and 0.17 or 0.07) + (field.hover and 0.06 or 0))
		UI.Paint(mark, "highlight", field.on and field.marked and 1 or 0)
	end
	function field.Set(on)
		field.on = on
		field.Draw()
	end
	field:SetScript("OnEnter", function() field.hover = true; field.Draw() end)
	field:SetScript("OnLeave", function() field.hover = false; field.Draw() end)
	field:SetScript("OnClick", onClick)
	return field
end

local function Switch(field, onClick)
	local switch = O.Switch(field, onClick)
	switch:SetScale(1.5)
	switch:SetPoint("RIGHT", field, "RIGHT", -14, 0)
	return switch
end

-- ---- at the right: how it will look --------------------------------------------------------------------------------------------
local function Sample(key, width, height)
	local sample = CreateFrame("Frame", nil, front)
	sample:SetSize(width, height)
	sample:SetPoint("TOPRIGHT", front, "TOPRIGHT", -130, -118)
	sample:Hide()
	samples[key] = sample
	return sample
end

-- A window of ours with what the character wears, and its health as the displays show it.
local WORN = { 1, 3, 5, 9, 10, 6, 7, 8, 16, 17 }
local function WindowSample()
	local sample = Sample("window", 560, 520)
	local window = CreateFrame("Frame", nil, sample)
	window:SetSize(560, 282)
	window:SetPoint("TOP", sample, "TOP", 0, 0)
	local card = UI.Shape(window, "BACKGROUND", "card")
	card:SetAllPoints(window)
	local name = UI.Text(window, "title", "ink")
	name:SetText(UnitName("player"))
	UI.OnStyle(function() UI.Paint(card, "menu", 0.97) end)
	UI.Dress(window, card, { class = function() return (select(2, UnitClass("player"))) end, place = function(shift)
		name:SetPoint("TOPLEFT", window, "TOPLEFT", 20 + shift, -12)
	end })
	local level = UI.Text(window, "body", "muted")
	level:SetPoint("LEFT", name, "RIGHT", 12, 0)
	level:SetText(L["Level %d"]:format(UnitLevel("player")) .. " " .. (UnitClass("player")))
	sample.slots = {}
	for i, worn in ipairs(WORN) do
		local slot = CreateFrame("Frame", nil, window)
		slot:SetSize(44, 44)
		slot:SetPoint("TOPLEFT", window, "TOPLEFT", 24 + (i - 1) % 5 * 58, -66 - math.floor((i - 1) / 5) * 58)
		local back, icon, line = UI.Shape(slot, "BACKGROUND", "button"), slot:CreateTexture(nil, "ARTWORK"), slot:CreateTexture(nil, "OVERLAY")
		back:SetAllPoints(slot)
		icon:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
		icon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		line:Hide()
		UI.Slot(slot, slot, back, line, function()
			line:ClearAllPoints()
			line:SetPoint("BOTTOMLEFT", slot, "BOTTOMLEFT", 0, 0)
			line:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 0, 0)
			line:SetHeight(2)
		end)
		function slot.Draw()
			local picture, quality = GetInventoryItemTexture("player", worn), GetInventoryItemQuality("player", worn)
			icon:SetShown(picture ~= nil)
			if picture then icon:SetTexture(picture) end
			line:SetShown(quality ~= nil and quality > 1)
			if quality then
				local r, g, b = C_Item.GetItemQualityColor(quality)
				line:SetColorTexture(r, g, b, 1)
			end
		end
		sample.slots[i] = slot
	end
	local values = {}
	for i, name in ipairs({ HEALTH, SPELL_STAT1_NAME, SPELL_STAT3_NAME, SPELL_STAT4_NAME }) do -- (health, strength, stamina, intellect)
		Words(window, "body", "muted", 336, -66 - (i - 1) * 29, 110, name)
		values[i] = Words(window, "body", "ink", 436, -66 - (i - 1) * 29, 100, "")
		values[i]:SetJustifyH("RIGHT")
	end
	local yes, no = UI.Button(window, L["Apply"], function() end, true), UI.Button(window, L["Cancel"], function() end)
	yes:SetWidth(150)
	yes:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -24, 22)
	no:SetWidth(120)
	no:SetPoint("RIGHT", yes, "LEFT", -10, 0)

	local life = CreateFrame("Frame", nil, sample)
	life:SetSize(300, 86)
	life:SetPoint("TOP", window, "BOTTOM", 0, -34)
	local who, number = UI.Text(life, "name", "ink"), UI.Text(life, "number", "ink")
	number:SetPoint("BOTTOMLEFT", life, "BOTTOMLEFT", 0, 16)
	who:SetPoint("BOTTOMRIGHT", life, "BOTTOMRIGHT", 0, 20)
	who:SetText(UnitName("player"))
	local track, bar, mana = life:CreateTexture(nil, "BACKGROUND"), life:CreateTexture(nil, "ARTWORK"), life:CreateTexture(nil, "ARTWORK")
	for i, piece in ipairs({ track, bar, mana }) do
		piece:SetColorTexture(1, 1, 1, 1)
		piece:SetPoint("BOTTOMLEFT", life, "BOTTOMLEFT", 0, i == 3 and 0 or 5)
		piece:SetSize(300, i == 3 and 2 or 5)
	end
	function sample.Draw()
		for _, slot in ipairs(sample.slots) do slot.Draw() end
		number:SetText(UnitHealthMax("player")) -- (may be secret: straight to the words)
		values[1]:SetText(UnitHealthMax("player"))
		for i, stat in ipairs({ 1, 3, 4 }) do values[i + 1]:SetText((UnitStat("player", stat))) end
		life:SetScale(K:GetDB("UnitFrames").scale / 0.72)
		UI.Paint(track, "ink", 0.18)
		UI.Paint(bar, "accent", 1)
		UI.Paint(mana, "mana", 1)
	end
end

-- The screen, small: where the bars and the chat will be.
local function ScreenSample()
	local sample = Sample("screen", 576, 324)
	local ground = UI.Shape(sample, "BACKGROUND", "card")
	ground:SetAllPoints(sample)
	local bars, chat = {}, {}
	local function Put(list, x, y, width, height, alpha) -- (from the left and from below)
		local piece = sample:CreateTexture(nil, "ARTWORK")
		piece:SetColorTexture(1, 1, 1, 1)
		piece:SetPoint("BOTTOMLEFT", sample, "BOTTOMLEFT", x, y)
		piece:SetSize(width, height)
		piece.much = alpha or 0.8
		list[#list + 1] = piece
	end
	for i = 0, 11 do
		for row = 0, 1 do Put(bars, 203 + i * 14.4, 10 + row * 14.4, 11.5, 11.5) end
		Put(bars, 12, 78 + i * 13, 10, 10, 0.5)
		Put(bars, 554, 78 + i * 13, 10, 10, 0.5)
	end
	for i = 0, 6 do Put(bars, 446 + i * 11, 10, 7, 7, 0.6) end
	Put(bars, 552, 10, 14, 14, 0.8)
	for i = 0, 2 do Put(chat, 12 + i * 38, 82, 32, 7, i == 0 and 0.9 or 0.45) end
	for i, width in ipairs({ 128, 96, 142, 74, 118 }) do Put(chat, 12, 12 + (i - 1) * 13, width, 4, 0.5) end
	local about = Words(sample, "welcome", "soft", 0, -346, 576, L["This is how it will be arranged. What you leave out stays as it is."])
	about:SetJustifyH("CENTER")
	function sample.Draw()
		UI.Paint(ground, "menu", 0.94)
		for _, piece in ipairs(bars) do UI.Paint(piece, "highlight", wish.bars and piece.much or 0.07) end
		for _, piece in ipairs(chat) do UI.Paint(piece, "ink", wish.chat and piece.much or 0.07) end
	end
end

-- ---- 1: the look -----------------------------------------------------------------------------------------------------------
-- A small window in a design, whichever is chosen now.
local function DesignTile(parent, own, onClick) -- own: { key, name, width }
	local design = UI.DesignOf(own.key)
	local tile = CreateFrame("Button", nil, parent)
	tile:SetSize(own.width, TILE)
	local chosen = tile:CreateTexture(nil, "BACKGROUND")
	chosen:SetAllPoints(tile)
	chosen:SetColorTexture(1, 1, 1, 1)
	local back = tile:CreateTexture(nil, "BORDER")
	back:SetPoint("TOPLEFT", tile, "TOPLEFT", 14, -14)
	back:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -14, 40)
	UI.Reshape(back, design and design.card or "card", UI.Corner("card"))
	local rims = {}
	for i, shape in ipairs(design and { design.edge, design.tint and design.edge .. "_tint" or nil } or {}) do
		local rim, out = tile:CreateTexture(nil, "ARTWORK"), design.outEdge or design.out
		rim:SetDrawLayer("ARTWORK", i)
		rim:SetPoint("TOPLEFT", back, "TOPLEFT", -out, out)
		rim:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", out, -out)
		UI.Reshape(rim, shape)
		rims[i] = rim
	end
	local gem
	for i, shape in ipairs(design and { design.seal, design.gem } or {}) do
		local seal = tile:CreateTexture(nil, "OVERLAY")
		seal:SetDrawLayer("OVERLAY", i)
		seal:SetSize(40, 40)
		seal:SetPoint("CENTER", back, "TOPLEFT", 12, -10)
		UI.Reshape(seal, shape)
		if i == 2 then gem = seal end
	end
	tile.name = UI.Text(tile, "welcome")
	tile.name:SetPoint("BOTTOM", tile, "BOTTOM", 0, 11)
	tile.name:SetText(L[own.name])
	function tile.Draw()
		local on = K:GetDB("Style").design == own.key
		UI.Paint(chosen, "ink", on and 0.26 or tile.hover and 0.15 or 0.07)
		tile.name:SetTextColor(Style.Color(on and "ink" or "muted"))
		local r, g, b = Style.Color(design and design.ground and design.ground.menu or "menu")
		back:SetVertexColor(r, g, b, 1)
		r, g, b = Style.Color("accent")
		if rims[2] then rims[2]:SetVertexColor(r, g, b, 1) end
		if gem then gem:SetVertexColor(r, g, b, 1) end
	end
	tile:SetScript("OnEnter", function() tile.hover = true; tile.Draw() end)
	tile:SetScript("OnLeave", function() tile.hover = false; tile.Draw() end)
	tile:SetScript("OnClick", function() onClick(own.key) end)
	return tile
end

local function LookPage(page, frame)
	page.tiles = {}
	local width = (INNER - (COLUMNS - 1) * GAP) / COLUMNS
	for i, own in ipairs(UI.DESIGNS) do
		local tile = DesignTile(frame, { key = own.key, name = own.name, width = width }, function(key)
			K:GetDB("Style").design = key
			K:RefreshStyle()
			page.Refresh()
		end)
		tile:SetPoint("TOPLEFT", frame, "TOPLEFT", ((i - 1) % COLUMNS) * (width + GAP), -TOP - math.floor((i - 1) / COLUMNS) * (TILE + GAP))
		page.tiles[i] = tile
	end
	function page.Refresh() for _, tile in ipairs(page.tiles) do tile.Draw() end end
end

-- ---- 2: sizes and language ---------------------------------------------------------------------------------------------------
-- (more than one row of them: lower ones)
local function Choice(page, frame, y, name, about, list, current, pick)
	Words(frame, "flightSmall", "ink", 0, y, INNER, name)
	Words(frame, "welcome", "muted", 0, y - 32, INNER, about)
	local row = {}
	local width, high = (INNER - 3 * GAP) / 4, #list > 4 and 44 or 58
	for i, own in ipairs(list) do
		row[i] = Field(frame, (i - 1) % 4 * (width + GAP), y - 66 - math.floor((i - 1) / 4) * (high + GAP), width, high, function()
			pick(own[2])
			page.Refresh()
			samples.window.Draw()
		end)
		row[i].marked = true
		local text = UI.Text(row[i], "welcome", "ink")
		text:SetPoint("CENTER", row[i], "CENTER", 0, 0)
		text:SetWidth(width - 12)
		text:SetWordWrap(false)
		text:SetText(own[1])
	end
	page.rows[#page.rows + 1] = function() for i, own in ipairs(list) do row[i].Set(current() == own[2]) end end
	return row
end

local function SizePage(page, frame)
	page.rows = {}
	page.scale = Choice(page, frame, -TOP, L["Size of the displays"], L["Your health, your target and the cast bars."],
		{ { L["Small"], 0.6 }, { L["Normal"], 0.72 }, { L["Large"], 0.85 }, { L["Very large"], 1 } },
		function() return K:GetDB("UnitFrames").scale end, function(value) K:GetDB("UnitFrames").scale = value; K:RefreshStyle() end)
	page.letters = Choice(page, frame, -TOP - 168, L["Size of the text"], L["In all windows and displays."],
		{ { "90 %", 0.9 }, { "100 %", 1 }, { "110 %", 1.1 }, { "120 %", 1.2 } },
		function() return K:GetDB("Style").textScale end, function(value) K:GetDB("Style").textScale = value; K:RefreshStyle() end)
	page.language = Choice(page, frame, -TOP - 336, L["Language"], L["To be seen after the last step."],
		K:Languages(),
		function() return KaelUIDB.language or false end, function(value) KaelUIDB.language = value or nil end) -- (not applied now: half of the words would stay)
	function page.Refresh() for _, Draw in ipairs(page.rows) do Draw() end end
end

-- ---- 3: bars and chat ----------------------------------------------------------------------------------------------------------
local function Question(page, frame, y, key, name, about)
	local function Turn()
		wish[key] = not wish[key]
		page.Refresh()
		samples.screen.Draw()
	end
	local field = Field(frame, 0, y, INNER, 148, Turn)
	Words(field, "flightSmall", "ink", 24, -20, INNER - 140, name)
	Words(field, "welcome", "soft", 24, -58, INNER - 140, about)
	field.switch = Switch(field, Turn)
	page[key] = field
end

local function PlacePage(page, frame)
	Question(page, frame, -TOP, "bars", L["Arrange the action bars"],
		L["Two bars in the middle, one on each side, menu and bags at the edge. This makes a new layout named KaelUI in Edit Mode; your own layouts stay as they are."])
	Question(page, frame, -TOP - 148 - GAP, "chat", L["Put the chat windows into tabs"], L["Loose chat windows become tabs of the main one."])
	page.full = Words(frame, "welcome", "warn", 24, -TOP - 2 * (148 + GAP) - 8, INNER - 48, "")
	function page.Refresh()
		for _, key in ipairs({ "bars", "chat" }) do
			page[key].Set(wish[key])
			page[key].switch.Set(wish[key] and "on" or "off")
		end
	end
end

-- ---- 4: our parts ----------------------------------------------------------------------------------------------------------------
local function Rival(names)
	for _, name in ipairs(names) do if C_AddOns.IsAddOnLoaded(name) then return name end end
end

local function PartsPage(page, frame)
	page.switches, page.notes = {}, {}
	local width, height = (INNER - GAP) / 2, 88
	for i, own in ipairs(PARTS) do
		local function Turn()
			wish.parts[own[1]] = not wish.parts[own[1]]
			page.Refresh()
		end
		local field = Field(frame, (i - 1) % 2 * (width + GAP), -TOP - math.floor((i - 1) / 2) * (height + GAP), width, height, Turn)
		field.sign = field:CreateTexture(nil, "ARTWORK")
		field.sign:SetTexture(MEDIA .. own[3])
		field.sign:SetSize(30, 30)
		field.sign:SetPoint("LEFT", field, "LEFT", 22, 0)
		field.name = UI.Text(field, "welcome", "ink")
		field.name:SetText(L[own[2]])
		page.notes[i] = UI.Text(field, "body", "warn")
		page.notes[i]:SetPoint("TOPLEFT", field, "LEFT", 72, -4)
		field.switch = Switch(field, Turn)
		page.switches[i] = field
	end
	Words(frame, "welcome", "muted", 0, -TOP - 5 * (height + GAP) - 6, INNER, L["This counts for this character only."])
	function page.Refresh()
		for i, own in ipairs(PARTS) do
			local field, on = page.switches[i], wish.parts[own[1]]
			local rival = on and Rival(own[4])
			field.Set(on)
			field.switch.Set(on and "on" or "off")
			UI.Paint(field.sign, on and "highlight" or "muted", on and 1 or 0.6)
			page.notes[i]:SetText(rival and L["%s is switched on too"]:format(rival) or "")
			field.name:ClearAllPoints()
			field.name:SetPoint("LEFT", field, "LEFT", 72, rival and 12 or 0)
		end
	end
end

-- ---- 5: the end -------------------------------------------------------------------------------------------------------------------
local TIPS = {
	{ "/kui options", "All settings, with a search at the top." },
	{ "/kui move", "Move the displays with the mouse." },
	{ "/kui addons", "Switch addons on and off, for each character." },
	{ "/kui help", "Help: first steps and where to find what." },
}
local function EndPage(page, frame)
	for i, own in ipairs(TIPS) do
		local y = -TOP - (i - 1) * 74
		local key = CreateFrame("Frame", nil, frame)
		key:SetSize(220, 56)
		key:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, y)
		local back = UI.Shape(key, "BACKGROUND", "button")
		back:SetAllPoints(key)
		UI.OnStyle(function() UI.Paint(back, "ink", 0.1) end)
		local word = UI.Text(key, "welcome", "highlight")
		word:SetPoint("CENTER", key, "CENTER", 0, 0)
		word:SetText(own[1])
		local about = UI.Text(frame, "flightSmall", "soft")
		about:SetPoint("LEFT", key, "RIGHT", 26, 0)
		about:SetText(L[own[2]])
	end
	Words(frame, "welcome", "muted", 0, -TOP - #TIPS * 74 - 14, INNER, L["The last button loads the interface anew, once. Your choices are kept in your profile."])
	page.Refresh = function() end
end

-- ---- the view -------------------------------------------------------------------------------------------------------------------------
local function Close()
	KaelUIDB.welcome = nil
	K:GetShared("unasked")[UnitGUID("player")] = nil
	stage:Hide()
end

-- A further character gets a profile of its own, with all that was set so far: its answers change nothing for the others.
local made
local function OwnProfile()
	local guid = UnitGUID("player")
	if made or KaelUIDB.welcome or not K:GetShared("unasked")[guid] or KaelUIDB.profileByChar[guid] then return end
	local name = K.State.FullName("player")
	made = K.Profiles.Add(name, K.STANDARD) or K.Profiles.Add(name .. " 2", K.STANDARD)
	if made then K:SetProfile(made) end
end

local function Skip()
	if made then
		K.Profiles.Delete(made) -- (as before: with the others)
		K:SetProfile(K.STANDARD)
		made = nil
	end
	Close()
	K:Print(L["You can answer the questions later: /kui welcome"])
end

local Go
local function Finish()
	if InCombatLockdown() then return K:Print(L["Not in combat."]) end
	local guid = UnitGUID("player")
	for folder, on in pairs(wish.parts) do
		if on then C_AddOns.EnableAddOn(folder, guid) else C_AddOns.DisableAddOn(folder, guid) end
	end
	if wish.chat and wish.parts.KaelUI_Chat and K.DockChat then K:DockChat() end
	if wish.bars and wish.parts.KaelUI_Bars and K.ArrangeBars then
		if not K:ArrangeBars() then -- (it reloads by itself, unless there is no room)
			wish.bars = false
			pages[3].full:SetText(L["Edit Mode has no room for another layout. Delete one there first."])
			return Go(3)
		end
		return Close()
	end
	Close()
	ReloadUI()
end

function Go(to)
	step = math.max(1, math.min(#pages, to))
	stage.turned = 0
	for i, page in ipairs(pages) do
		page.frame:SetShown(i == step)
		page.chip.Draw()
	end
	for key, sample in pairs(samples) do
		sample:SetShown(key == pages[step].sample)
		if key == pages[step].sample then sample.Draw() end
	end
	pages[step].Refresh()
	stage.back:SetShown(step > 1)
	stage.next.label:SetText(step == #pages and L["Finish + reload"] or L["Next"])
end

-- The way through the questions: a line with a dot for each.
local function Steps()
	local wide = INNER / #pages
	local line, done = front:CreateTexture(nil, "BORDER"), front:CreateTexture(nil, "ARTWORK")
	for _, piece in ipairs({ line, done }) do
		piece:SetColorTexture(1, 1, 1, 1)
		piece:SetHeight(2)
		piece:SetPoint("LEFT", front, "TOPLEFT", LEFT + 6, -962)
	end
	line:SetWidth(wide * (#pages - 1))
	for i, page in ipairs(pages) do
		local chip = CreateFrame("Button", nil, front)
		chip:SetSize(wide - 8, 60)
		chip:SetPoint("TOPLEFT", front, "TOPLEFT", LEFT + (i - 1) * wide, -944)
		local halo, dot = UI.Shape(chip, "ARTWORK", "ring"), UI.Shape(chip, "OVERLAY", "dot")
		dot:SetSize(12, 12)
		dot:SetPoint("CENTER", chip, "TOPLEFT", 6, -18)
		halo:SetSize(28, 28)
		halo:SetPoint("CENTER", dot, "CENTER", 0, 0)
		local text = UI.Text(chip, "welcome")
		text:SetPoint("TOPLEFT", chip, "TOPLEFT", 0, -38)
		text:SetText(page.name)
		function chip.Draw()
			local now = i == step
			UI.Paint(dot, i <= step and "highlight" or "muted", 1)
			UI.Paint(halo, "highlight", now and 0.8 or 0)
			text:SetTextColor(Style.Color((now or chip.hover) and "ink" or "muted"))
			if now then
				done:SetWidth(math.max(1, wide * (i - 1)))
				done:SetShown(i > 1)
				UI.Paint(done, "highlight", 0.9)
				UI.Paint(line, "ink", 0.35)
			end
		end
		chip:SetScript("OnEnter", function() chip.hover = true; chip.Draw() end)
		chip:SetScript("OnLeave", function() chip.hover = false; chip.Draw() end)
		chip:SetScript("OnClick", function() Go(i) end)
		page.chip = chip
	end
end

local function Step(elapsed)
	stage.t, stage.turned = stage.t + elapsed, stage.turned + elapsed
	stage:SetAlpha(Ease(stage.t / ENTER))
	pages[step].frame:SetAlpha(Ease(stage.turned / TURN))
	if camp.Step then camp.Step(stage.t) end
end

-- The camp of the view for being away; without that part of ours only its sky and its ground.
local function Camp(width)
	if K.Campfire then return K.Campfire(stage, width) end
	local plain = CreateFrame("Frame", nil, stage)
	plain:SetAllPoints(stage)
	local sky, ground = plain:CreateTexture(nil, "BACKGROUND"), plain:CreateTexture(nil, "ARTWORK")
	sky:SetTexture(MEDIA .. "away_sky")
	sky:SetAllPoints(plain)
	ground:SetTexture(MEDIA .. "away_ground")
	ground:SetSize(math.max(2048, width), 544)
	ground:SetPoint("BOTTOM", plain, "BOTTOM", 0, 0)
	return plain
end

local function Build()
	local width, height = GetPhysicalScreenSize()
	width = HEIGHT * width / height
	stage = CreateFrame("Frame", nil, nil)
	stage:Hide()
	stage:SetFrameStrata("FULLSCREEN_DIALOG") -- (above the whole interface)
	stage:SetScale(768 / HEIGHT)
	stage:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	stage:SetSize(width, HEIGHT)
	stage:EnableMouse(true)
	camp = Camp(width)
	front = CreateFrame("Frame", nil, stage)
	front:SetAllPoints(stage)
	front:SetFrameLevel(stage:GetFrameLevel() + 20)
	local shade = front:CreateTexture(nil, "BACKGROUND") -- (so that the words can be read)
	shade:SetTexture("Interface\\Buttons\\WHITE8X8")
	shade:SetPoint("TOPLEFT", front, "TOPLEFT", 0, 0)
	shade:SetPoint("BOTTOMLEFT", front, "BOTTOMLEFT", 0, 0)
	shade:SetWidth(1180)
	shade:SetGradient("HORIZONTAL", CreateColor(0.03, 0.035, 0.045, 0.94), CreateColor(0.03, 0.035, 0.045, 0))

	WindowSample()
	ScreenSample()
	Page(L["Look"], L["Welcome to KaelUI"], L["Choose how the windows look. You see it at once, and can change it at any time."], "window", LookPage)
	Page(L["Size"], L["How large?"], L["So that you can read everything well from where you sit."], "window", SizePage)
	Page(L["Bars and chat"], L["Everything in its place"], L["What shall KaelUI arrange for you?"], "screen", PlacePage)
	Page(L["Parts"], L["What do you want to use?"], L["If another addon does the same, switch one of the two off."], nil, PartsPage)
	Page(L["Ready"], L["All set, %s"]:format(UnitName("player")), L["Good to know:"], nil, EndPage)
	Steps()

	stage.next = UI.Button(front, L["Next"], function() if step == #pages then Finish() else Go(step + 1) end end, true)
	stage.back = UI.Button(front, L["Back"], function() Go(step - 1) end)
	stage.skip = UI.Button(front, L["Skip"], Skip)
	stage.next:SetPoint("TOPLEFT", front, "TOPLEFT", LEFT + INNER - 230, -844)
	stage.back:SetPoint("RIGHT", stage.next, "LEFT", -GAP, 0)
	stage.skip:SetPoint("TOPLEFT", front, "TOPLEFT", LEFT, -844)
	for button, wide in pairs({ [stage.next] = 230, [stage.back] = 150, [stage.skip] = 150 }) do button:SetSize(wide, 48) end
	UI.OnStyle(function()
		if not step then return end
		pages[step].Refresh()
		pages[step].chip.Draw()
		if pages[step].sample then samples[pages[step].sample].Draw() end
	end)

	stage:EnableKeyboard(true)
	stage:SetPropagateKeyboardInput(true) -- (every other key still does what it does)
	stage:SetScript("OnKeyDown", function(_, key)
		if InCombatLockdown() then return end
		stage:SetPropagateKeyboardInput(key ~= "ESCAPE")
		if key == "ESCAPE" then Skip() end
	end)
	stage:SetScript("OnUpdate", function(_, elapsed)
		if not K.Safe(function() Step(elapsed) return true end) then stage:Hide() end -- (never without an interface)
	end)
	stage:SetScript("OnShow", function()
		stage.t = 0
		if camp.Begin then K.Safe(camp.Begin) end
	end)
	stage:RegisterEvent("PLAYER_REGEN_DISABLED") -- (a fight needs the whole screen; the questions come back after it)
	stage:RegisterEvent("PLAYER_REGEN_ENABLED")
	local waits = false
	stage:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if waits then stage:Show() end
			waits = false
		elseif stage:IsShown() then
			waits = true
			stage:Hide()
		end
	end)
	O.welcome, stage.pages, stage.wish, stage.samples = stage, pages, wish, samples
end

function O.ShowWelcome()
	if not stage then Build() end
	OwnProfile()
	for _, own in ipairs(PARTS) do wish.parts[own[1]] = C_AddOns.GetAddOnEnableState(own[1], UnitGUID("player")) > 0 end
	wish.bars = KaelUIDB.welcome or K:GetShared("unasked")[UnitGUID("player")] or false -- (asked again: what was moved by hand since stays, unless wanted)
	wish.chat = wish.bars
	Go(1)
	stage:Show()
end
