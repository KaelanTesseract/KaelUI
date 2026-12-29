-- Looks: the only place with colours, fonts and sizes; all of them come from the active profile.
-- One unit is 1/1080 of the screen's height, whatever the game's UI scale (frames get Style.Scale).
local K = KaelUI
local Style = {}
K.Style = Style

local FONTS = "Interface\\AddOns\\KaelUI\\media\\fonts\\"
local FLAT = "Interface\\Buttons\\WHITE8X8"
local DEFAULTS = {
	colors = { ink = "#F2F0EA", muted = "#9AA3AD", soft = "#C3C8CE", panel = "#0E1116", mana = "#4C8DFF", warn = "#FFB454", bad = "#FF5C5C", cast = "#FFD98A",
		menu = "#0F1012", card = "#1D1F22", highlight = "#D3D6DA", xp = "#B48CF0", rep = "#5FBF8A", neutral = "#FFD24A",
		fire = "#FF7A45", earth = "#C2924F", water = "#4C9BFF", air = "#BFDCF5", night = "#000000", cloud = "#EBEFF5", sonar = "#7FB8D8", deep = "#0B1C27", plan = "#0E2749", planCard = "#1A3F70" },
	face = "barlow", letters = "medium", textScale = 1, corners = "round", solid = 1, design = "simple", classSigns = "fabledclass", -- (chosen on the page "Look"; the signs are another addon\'s, ours where it isn\'t there)
	panelAlpha = 0.92,
	backAlpha = 0.6,
	sizes = { number = 48, percent = 20, name = 19, small = 17, aura = 16, auraMine = 18,
		title = 20, body = 17, note = 15, tipTitle = 17, tip = 15, tipSmall = 13, tipGap = 7, tile = 17, tileWord = 12, -- (windows)
		chat = 15,
		flightHuge = 112, flightBig = 80, flightName = 46, flight = 32, flightSmall = 26, -- (over the whole screen)
		awayClock = 210, awayMiddle = 150, awayLine = 35, awayNote = 26, awaySmall = 23, welcome = 20,
		zone = 44, zoneNote = 18, -- (the name of a zone)
		map = 14, meter = 14, plate = 14, plateTarget = 15, bag = 14, bagCount = 14, bagBind = 12, groupTime = 13, questTitle = 14, quest = 13,
		barKey = 14, barCount = 16, barTime = 21, -- (of a button 45 high)
		bar = 7, thin = 4, hair = 2, auraIcon = 26, auraIconMine = 36, auraIconPlate = 26, plateBar = 3, plateCast = 2, castIcon = 26 },
	texture = FLAT,
}
Style.DEFAULTS = DEFAULTS
-- The same letters, finer or stronger (where that can be chosen).
local GEOMETRY = { bar = true, thin = true, hair = true, auraIcon = true, auraIconMine = true, auraIconPlate = true, plateBar = true, plateCast = true, castIcon = true } -- (no letters)
-- What the page "Look" offers. A tone: the ground, what lies on it, and the displays' ground.
Style.TONES = {
	{ key = "graphite", name = "Graphite", menu = "#0F1012", card = "#1D1F22", panel = "#0E1116" },
	{ key = "black", name = "Black", menu = "#040405", card = "#141517", panel = "#040405" },
	{ key = "slate", name = "Slate", menu = "#10151C", card = "#1D2530", panel = "#0E141B" },
	{ key = "stone", name = "Light graphite", menu = "#1B1C1F", card = "#2B2D31", panel = "#191B1E" },
}
Style.ACCENTS = {
	{ key = "grey", name = "Light grey", color = "#D3D6DA" }, { key = "class", name = "My class's colour", color = "class" }, { key = "blue", name = "Blue", color = "#7FB0FF" },
	{ key = "green", name = "Green", color = "#7CCB9B" }, { key = "violet", name = "Violet", color = "#B9A0F2" }, { key = "gold", name = "Gold", color = "#E6C36A" }, { key = "red", name = "Red", color = "#FF8A80" },
}
Style.BARS = { flat = FLAT, soft = "Interface\\AddOns\\KaelUI\\media\\ui\\bar_soft", gloss = "Interface\\AddOns\\KaelUI\\media\\ui\\bar_gloss" }
local WEIGHTS = { extralight = "ExtraLight", light = "Light", regular = "Regular", medium = "Medium" }

local fonts, bars = {}, {} -- what Style made: redrawn when the profile changes

local function DB() return K:GetDB("Style") end

-- Our letters are Latin only: for the others the game's, narrow and as it writes itself.
local SCRIPTS = {
	ruRU = { "Fonts\\ARIALN.TTF", "Fonts\\FRIZQT___CYR.TTF" }, koKR = { "Fonts\\2002.TTF" }, zhCN = { "Fonts\\ARKai_T.TTF" }, zhTW = { "Fonts\\blei00d.TTF" },
}
-- (the game's language counts too: with English words chosen, names and things still come in the game's)
function Style.Script() return SCRIPTS[K:Language()] or SCRIPTS[GetLocale()] end

-- The file of our letters. Numbers are a step finer than words.
local FINER = { medium = "regular", regular = "light", light = "extralight" }
function Style.File(key, weight)
	local db, script = DB(), Style.Script()
	if script then return db.face == "game" and script[2] or script[1] end
	if (db.design == "steel" or db.design == "glass" or db.design == "deco") and (key == "title" or key == "tipTitle") then return STANDARD_TEXT_FONT end -- (headings in the game's own letters)
	if db.design == "stars" and key == "title" and db.face == "barlow" then weight = "light" end
	if db.face == "arial" then return "Fonts\\ARIALN.TTF" elseif db.face == "game" then return STANDARD_TEXT_FONT end
	local letters = WEIGHTS[db.letters] and db.letters or "medium"
	weight = WEIGHTS[weight] and weight or key == "number" and FINER[letters] or letters
	return FONTS .. "BarlowCondensed-" .. (WEIGHTS[weight] or WEIGHTS.regular) .. ".ttf"
end

-- ---- values -----------------------------------------------------------------------------------------------------
local function Hex(text)
	local r, g, b = text:match("^#(%x%x)(%x%x)(%x%x)$")
	if r then return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 end
end

-- "accent" is the player's class colour.
function Style.Color(key)
	if key == "accent" or key == "highlight" and DB().colors.highlight == "class" then
		local _, class = UnitClass("player")
		local color = RAID_CLASS_COLORS[class]
		if color then return color.r, color.g, color.b, 1 end
		key = "ink"
	end
	local r, g, b = Hex(DB().colors[key])
	if not r then r, g, b = Hex(DEFAULTS.colors[key]) end
	return r, g, b, key == "panel" and DB().panelAlpha or 1
end

function Style.Size(key)
	return DB().sizes[key] * (GEOMETRY[key] and 1 or DB().textScale)
end

-- The scale that makes a frame on UIParent measure in 1/1080 of the screen's height.
function Style.Scale(size)
	return 768 / 1080 / UIParent:GetEffectiveScale() * (size or 1)
end

-- n physical pixels, in the frame's units.
function Style.Pixel(frame, n)
	local _, height = GetPhysicalScreenSize()
	return n * 768 / height / frame:GetEffectiveScale()
end

-- Text colour, warning under 35 %, danger under 20 %. (UnitHealthPercent evaluates it, from 0 to 1.)
function Style.HealthCurve()
	local curve = C_CurveUtil.CreateColorCurve()
	curve:SetType(Enum.LuaCurveType.Step)
	for _, step in ipairs({ { 0, "bad" }, { 0.20, "warn" }, { 0.35, "ink" } }) do
		curve:AddPoint(step[1], CreateColor(Style.Color(step[2])))
	end
	return curve
end

-- Our letters for words (or a font) of the game's, in the size they have.
function Style.Face(text, size, flags, Set) -- (Set: the widget's own method, where the game has put another in its place)
	Set = Set or text.SetFont
	if Set(text, Style.File("text"), size, flags or "") == false then Set(text, STANDARD_TEXT_FONT, size, flags or "") end
end

-- A colour chosen in the game's picker; nil gives the one it comes with.
function Style.SetColor(key, r, g, b)
	DB().colors[key] = r and ("#%02X%02X%02X"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5) or nil
end

-- ---- pieces -----------------------------------------------------------------------------------------------------
-- weight: one of WEIGHTS; then with a softer shadow, which makes letters look thick.
function Style.ApplyFont(text, key, scale, weight)
	local size = Style.Size(key) * (scale or 1)
	-- (only false is a refusal: the chat's message windows answer nothing)
	if text:SetFont(Style.File(key, weight), size, "") == false then
		text:SetFont(STANDARD_TEXT_FONT, size, "")
	end
	text:SetShadowOffset(1, -1)
	text:SetShadowColor(0, 0, 0, weight and 0.45 or 0.9)
end

-- Gives a text of the game's its own font back. (Its font object alone would not undo a font once set.)
function Style.FontBack(text, font)
	text:SetFontObject(font)
	local file, size, flags = font:GetFont()
	if file then text:SetFont(file, size, flags) end
end

-- The letters of a field of the game's that we borrow, and back again. Only as file, size, flags and colour, never as the object
-- GetFontObject gives: a field answers with the one it keeps for itself, and given that one it leads back to itself without end. The
-- whole game went down with it (STACK_OVERFLOW, 2026-12-25).
function Style.Letters(box) return { font = { box:GetFont() }, color = { box:GetTextColor() } } end
function Style.LettersBack(box, own)
	if own.font[1] then box:SetFont(unpack(own.font)) end
	if own.color[1] then box:SetTextColor(unpack(own.color)) end
end

function Style.Font(text, key)
	fonts[text] = key
	Style.ApplyFont(text, key)
	text:SetTextColor(Style.Color("ink"))
	return text
end

local function PlaceMarks(bar)
	local width = bar:GetWidth()
	for i, mark in ipairs(bar.marks) do
		mark:ClearAllPoints()
		mark:SetPoint("TOP", bar, "TOPLEFT", width * i / 4, 0)
		mark:SetPoint("BOTTOM", bar, "BOTTOMLEFT", width * i / 4, 0)
		mark:SetWidth(Style.Pixel(bar, 1))
	end
end

-- What a bar made elsewhere is filled with, now and after a change.
local filled = setmetatable({}, { __mode = "k" })
function Style.Fill(bar)
	filled[bar] = true
	bar:SetStatusBarTexture(DB().texture)
end

local function ApplyBar(bar, key)
	local db = DB()
	bar:SetStatusBarTexture(db.texture)
	bar:SetHeight(db.sizes[key])
	bar.back:SetColorTexture(0, 0, 0, db.backAlpha)
	if bar.marks then PlaceMarks(bar) end
end

-- heightKey "bar" has fine marks at 25, 50 and 75 %; "thin" has none.
function Style.Bar(parent, heightKey)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar.back = bar:CreateTexture(nil, "BACKGROUND")
	bar.back:SetAllPoints(bar)
	if heightKey == "bar" then
		bar.marks = {}
		for i = 1, 3 do
			bar.marks[i] = bar:CreateTexture(nil, "OVERLAY")
			bar.marks[i]:SetColorTexture(0, 0, 0, 0.7)
		end
		bar:SetScript("OnSizeChanged", PlaceMarks)
	end
	bars[bar] = heightKey
	ApplyBar(bar, heightKey)
	return bar
end

-- The first module: its pieces are redrawn before the others place them.
K:RegisterModule("Style", { defaults = DEFAULTS, OnStyle = function()
	for text, key in pairs(fonts) do Style.ApplyFont(text, key) end
	for bar, key in pairs(bars) do ApplyBar(bar, key) end
	for bar in pairs(filled) do Style.Fill(bar) end
end })

local events = CreateFrame("Frame")
events:RegisterEvent("UI_SCALE_CHANGED")
events:RegisterEvent("DISPLAY_SIZE_CHANGED")
events:SetScript("OnEvent", function() if KaelUIDB then K:RefreshStyle() end end)
