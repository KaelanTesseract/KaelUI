-- Our pieces on the game's frames: ground, button, tab, field, tick box, scroll bar. Only pictures are added and hidden;
-- nothing is written into the game's tables, and no frame of its is moved, shown or hidden.
local _, M = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

M.own = setmetatable({}, { __mode = "k" }) -- (pictures of ours: never touched by the walk)
local painted, fonts, ours = {}, {}, {} -- (ours: [font] = true)

local function Add(frame, layer, sub, shape, color, alpha)
	local texture = UI.Shape(frame, layer, shape)
	texture:SetDrawLayer(layer, sub)
	M.own[texture] = true
	painted[#painted + 1] = { texture, color, alpha }
	UI.Paint(texture, color, alpha)
	return texture
end

M.Add = Add

-- Words on the game's buttons take their colour from a font, one for each state.
local function ButtonFont(size, color)
	size = math.floor(size + 0.5)
	local key = "KaelUISkin" .. color .. size
	if not fonts[key] then
		fonts[key] = { CreateFont(key), size, color }
		ours[fonts[key][1]] = true
		M.DressFont(fonts[key])
	end
	return fonts[key][1]
end
function M.DressFont(font)
	local r, g, b = Style.Color(font[3])
	Style.Face(font[1], font[2])
	font[1]:SetTextColor(r, g, b, font[4] or 1)
end

-- The game (and AceGUI) gives a button its own fonts again now and then: a tab each time it is chosen. So ours follow at once. A grey
-- one says that it can't be clicked, and stays grey.
local STATES = { "Normal", "Highlight", "Disabled" }
local kept = setmetatable({}, { __mode = "k" }) -- [button] = { size = , [state] = colour }
local listening = setmetatable({}, { __mode = "k" })
local function Grey(font)
	if type(font) == "string" then font = _G[font] end
	if type(font) ~= "table" or not font.GetTextColor then return false end
	local r, g, b = font:GetTextColor()
	return not issecretvalue(r) and type(r) == "number" and math.max(r, g, b) < 0.65
end
local function Give(button, state, font)
	local own = kept[button]
	if not own then return end
	local color = state == "Disabled" and font and Grey(font) and "muted" or own[state]
	button["Set" .. state .. "FontObject"](button, ButtonFont(own.size, color))
end

local function Words(button, plain, off)
	local text = button:GetFontString()
	if not text then return end
	local _, size = text:GetFont()
	kept[button] = { size = type(size) == "number" and size > 5 and size or 13, Normal = plain, Highlight = "highlight", Disabled = off }
	for _, state in ipairs(STATES) do Give(button, state) end
	if listening[button] then return end
	listening[button] = true
	for _, state in ipairs(STATES) do
		hooksecurefunc(button, "Set" .. state .. "FontObject", function(_, font)
			if kept[button] and not ours[font] then Give(button, state, font) end
		end)
	end
end

M.ButtonWords = Words

-- A colour of the game's as we show it: dark words (made for parchment) and golden ones turn light; every other colour means something.
function M.Lighter(r, g, b)
	local dark = r * 0.3 + g * 0.59 + b * 0.11 < 0.36 and math.max(r, g, b) - math.min(r, g, b) < 0.45
	local gold = r > 0.9 and g > 0.7 and g < 0.9 and b < 0.2
	if dark or gold then return Style.Color("ink") end
end

-- A line or button without a piece of ours that changes its font under the mouse: each of its fonts gets our letters, in its own size and
-- colour, and so does one the game gives later.
local twins = setmetatable({}, { __mode = "k" })
local function Twin(button, state, font)
	if type(font) == "string" then font = _G[font] end
	if kept[button] or type(font) ~= "table" or not font.GetTextColor then return end
	local r, g, b = font:GetTextColor()
	if issecretvalue(r) or type(r) ~= "number" then return end
	if M.Lighter(r, g, b) and not (state == "Disabled" and r == g and g == b) then r, g, b = Style.Color("ink") end -- (grey: can't be clicked)
	local own = Style.Twin(font, r, g, b)
	if own and own ~= font then button["Set" .. state .. "FontObject"](button, own) end
end
function M.TwinWords(button)
	local label = button:GetFontString()
	if not label or kept[button] then return end
	local normal = button:GetNormalFontObject()
	local r, g, b, a = label:GetTextColor()
	local own = issecretvalue(r) -- (a colour that isn't its font's, as a friend's class)
	if not own and normal and normal.GetTextColor then
		local r2, g2, b2 = normal:GetTextColor()
		own = not issecretvalue(r2) and type(r) == "number" and type(r2) == "number" and math.abs(r - r2) + math.abs(g - g2) + math.abs(b - b2) > 0.02
	end
	for _, state in ipairs(STATES) do Twin(button, state, button["Get" .. state .. "FontObject"](button)) end
	if own then label:SetTextColor(r, g, b, a) end
	if twins[button] then return end
	twins[button] = true
	for _, state in ipairs(STATES) do
		hooksecurefunc(button, "Set" .. state .. "FontObject", function(_, font) K.Safe(Twin, button, state, font) end)
	end
end
function M.FreeWords(button) kept[button] = nil end -- (its fonts are the owner's again)

local Piece = {}
M.Piece = Piece

function Piece.window(frame)
	Add(frame, "BACKGROUND", -8, "card", "menu", 0.97):SetAllPoints(frame)
end
function Piece.inset(frame)
	Add(frame, "BACKGROUND", -7, "button", "ink", 0.035):SetAllPoints(frame)
end
function Piece.button(frame)
	local back = Add(frame, "BACKGROUND", -6, "button", "ink", 0.10)
	back:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	back:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
	if not frame:IsObjectType("Button") then return end
	Add(frame, "HIGHLIGHT", 0, "button", "ink", 0.08):SetAllPoints(back)
	Words(frame, "ink", "muted")
end
function Piece.close(frame)
	local cross = Add(frame, "ARTWORK", 1, "close", "muted", 1)
	cross:SetSize(13, 13)
	cross:SetPoint("CENTER", frame, "CENTER", 0, 0)
	local lit = Add(frame, "HIGHLIGHT", 1, "close", "ink", 1)
	lit:SetAllPoints(cross)
end
-- A tab: the chosen one is lighter. (Its "active" pictures are shown then, though unseen.)
function Piece.tab(frame)
	local back = Add(frame, "BACKGROUND", -6, "button", "menu", 0.97)
	back:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
	back:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
	local on = Add(frame, "BACKGROUND", -5, "button", "ink", 0.14)
	on:SetAllPoints(back)
	Add(frame, "HIGHLIGHT", 0, "button", "ink", 0.07):SetAllPoints(back)
	if frame:IsObjectType("Button") then Words(frame, "muted", "ink") end -- (the chosen tab is a disabled one)
	local active = frame.LeftActive or frame.LeftDisabled
	return function() on:SetShown(active ~= nil and active:IsShown()) end
end
function Piece.field(frame)
	local back = Add(frame, "BACKGROUND", -6, "button", "ink", 0.08)
	back:SetPoint("TOPLEFT", frame, "TOPLEFT", -5, 0)
	back:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 2, 0)
end
function Piece.check(frame)
	local box = Add(frame, "BACKGROUND", -6, "tip_flat", "ink", 0.16)
	local size = math.max(12, math.min(18, frame:GetHeight() * 0.62))
	box:SetSize(size, size)
	box:SetPoint("CENTER", frame, "CENTER", 0, 0)
	Add(frame, "HIGHLIGHT", 0, "tip_flat", "ink", 0.12):SetAllPoints(box)
end
function Piece.thumb(frame)
	local bar = Add(frame, "ARTWORK", 1, "tip_flat", "ink", 0.35)
	bar:SetPoint("TOP", frame, "TOP", 0, 0)
	bar:SetPoint("BOTTOM", frame, "BOTTOM", 0, 0)
	bar:SetWidth(5)
end

function M.Repaint()
	for _, one in ipairs(painted) do UI.Paint(one[1], one[2], one[3]) end
	for _, font in pairs(fonts) do M.DressFont(font) end
end
