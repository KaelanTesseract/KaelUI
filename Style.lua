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

-- ---- letters of other alphabets -------------------------------------------------------------------------------------
-- Players write their names in Cyrillic, Korean or Chinese too, whatever our letters can do. A font family says which file writes which
-- alphabet, and the game chooses by the text, even by a secret one. It never lets go of a family: each is made once, sizes in steps.
local OTHERS = { korean = "Fonts\\2002.TTF", simplifiedchinese = "Fonts\\ARKai_T.TTF", traditionalchinese = "Fonts\\blei00d.TTF", russian = "Fonts\\ARIALN.TTF" }
local ALPHABET = { ruRU = "russian", koKR = "korean", zhCN = "simplifiedchinese", zhTW = "traditionalchinese" }
local families, count = {}, 0
local given = setmetatable({}, { __mode = "k" }) -- [text] = the family it got
local there, probe = {}, nil -- [file] = whether the game can read it

local function There(file)
	if there[file] == nil then
		probe = probe or UIParent:CreateFontString()
		there[file] = probe:SetFont(file, 12, "") ~= false
	end
	return there[file]
end

local function Plain(file) return type(file) == "string" and file:gsub("/", "\\"):lower() or "" end

-- look: what a chat window keeps in its font and not in its lines, { alpha of the shadow, indent, spacing, justify }; a button's font has
-- its colour too, { ..., "r g b" }.
local function Family(file, size, flags, look)
	local own = ALPHABET[K:Language()] or ALPHABET[GetLocale()]
	local key = table.concat({ file, size, flags, own or "" }, "|") .. (look and "|" .. table.concat({ look[1], tostring(look[2]), look[3], look[4], look[5] }, "|") or "")
	local family = families[key]
	if family then return family end
	local members, files = { { alphabet = "roman", file = file, height = size, flags = flags } }, { [Plain(file)] = true }
	for alphabet, other in pairs(OTHERS) do
		other = alphabet == own and file or other
		members[#members + 1], files[Plain(other)] = { alphabet = alphabet, file = other, height = size, flags = flags }, true
	end
	count = count + 1
	family = { font = CreateFontFamily("KaelUIFont" .. count, members), files = files, size = size }
	families[key] = family
	if look then
		for _, member in ipairs(members) do
			local font = family.font:GetFontObjectForAlphabet(member.alphabet)
			font:SetShadowOffset(1, -1)
			font:SetShadowColor(0, 0, 0, look[1])
			font:SetIndentedWordWrap(look[2])
			font:SetSpacing(look[3])
			font:SetJustifyH(look[4])
			if look[5] then
				local r, g, b = look[5]:match("(%S+) (%S+) (%S+)")
				font:SetTextColor(tonumber(r), tonumber(g), tonumber(b))
			end
		end
	end
	return family
end

-- Our letters in place of a font object of the game's, in its size and with this colour. The same one again if it has them already;
-- nil: it can't be done.
function Style.Twin(font, r, g, b)
	local file, size, flags = font:GetFont()
	local ours = Style.File("text")
	if file == ours then return font end
	if not CreateFontFamily or type(size) ~= "number" or size <= 0 or not There(ours) then return end
	local side = font.GetJustifyH and font:GetJustifyH() or "CENTER"
	return Family(ours, math.floor(size * 20 + 0.5) / 20, flags or "", { 0.9, false, 0, side, ("%.2f %.2f %.2f"):format(r, g, b) }).font
end

-- A button of the game's has a font for its label and gives it back whenever it likes (shown, clicked). So ours becomes the button's own.
local labels = setmetatable({}, { __mode = "k" }) -- [text] = the font its button had
local function Button(text)
	local button = text.GetParent and text.GetObjectType and text:GetObjectType() == "FontString" and text:GetParent()
	if button and button.GetFontString and button.GetNormalFontObject and button:GetFontString() == text then return button, button:GetNormalFontObject() end
end

-- Gives a text (a field, a chat window, a font) these letters; false: the game can't read the file. use: the widget's own methods, where
-- the game has put others in their place.
local function Letter(text, file, size, flags, alpha, use)
	use = use or text
	if not CreateFontFamily or not use.SetFontObject or use.CopyFontObject then return use.SetFont(text, file, size, flags) end -- (a font: numbers and the game's own words)
	if not There(file) then return false end
	size = math.floor(size * 20 + 0.5) / 20
	if text.MakeFontObjectCustom then -- (a chat window: any change of its own would make it a font without the other alphabets)
		text:SetFontObject(Family(file, size, flags, { alpha, text:GetIndentedWordWrap() and true or false, text:GetSpacing() or 0, text:GetJustifyH() or "LEFT" }).font)
		return true
	end
	local family = Family(file, size, flags)
	local again = given[text] == family
	if again then
		local now, height = use.GetFont(text)
		if family.files[Plain(now)] and type(height) == "number" and math.abs(height - size) < 0.2 then return true end
	end
	-- A font object brings its colour, shadow and place along: they stay what they were.
	local r, g, b, a = use.GetTextColor(text)
	local x, y = use.GetShadowOffset(text)
	local sr, sg, sb, sa = use.GetShadowColor(text)
	local across, down, spacing = use.GetJustifyH(text), use.GetJustifyV(text), use.GetSpacing(text)
	if again then use.SetFontObject(text, GameFontNormal) end -- (somebody gave it a font since, and the same family once more would not undo that)
	local button, own = Button(text)
	if own and own ~= family.font then
		labels[text] = labels[text] or own
		button:SetNormalFontObject(family.font)
	end
	use.SetFontObject(text, family.font)
	given[text] = family
	if issecretvalue(r) or r then use.SetTextColor(text, r, g, b, a) end
	if not issecretvalue(x) and x then use.SetShadowOffset(text, x, y) end
	if not issecretvalue(sr) and sr then use.SetShadowColor(text, sr, sg, sb, sa) end
	if across then use.SetJustifyH(text, across) end
	if down then use.SetJustifyV(text, down) end
	if spacing then use.SetSpacing(text, spacing) end
	return true
end

-- Our letters for words (or a font) of the game's, in the size they have.
function Style.Face(text, size, flags, use)
	if Letter(text, Style.File("text"), size, flags or "", 0.9, use) == false then Letter(text, STANDARD_TEXT_FONT, size, flags or "", 0.9, use) end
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
	local alpha = weight and 0.45 or 0.9
	if Letter(text, Style.File(key, weight), size, "", alpha) == false then Letter(text, STANDARD_TEXT_FONT, size, "", alpha) end
	if text.MakeFontObjectCustom and CreateFontFamily then return end
	text:SetShadowOffset(1, -1)
	text:SetShadowColor(0, 0, 0, alpha)
end

-- Gives a text of the game's its own font back. (Its font object alone would not undo a font once set.)
function Style.FontBack(text, font)
	local ours = given[text]
	given[text] = nil
	if labels[text] then
		Button(text):SetNormalFontObject(labels[text])
		labels[text] = nil
	end
	text:SetFontObject(font)
	if ours and ours.font ~= font then return end -- (another object does undo it, and the game's knows the other alphabets)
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
