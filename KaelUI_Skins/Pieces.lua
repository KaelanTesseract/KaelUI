-- Our pieces on the game's frames: ground, button, tab, field, tick box, scroll bar. Only pictures are added and hidden;
-- nothing is written into the game's tables, and no frame of its is moved, shown or hidden.
local _, M = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

M.own = setmetatable({}, { __mode = "k" }) -- (pictures of ours: never touched by the walk)
local painted, fonts = {}, {}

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
		M.DressFont(fonts[key])
	end
	return fonts[key][1]
end
function M.DressFont(font)
	local r, g, b = Style.Color(font[3])
	Style.Face(font[1], font[2])
	font[1]:SetTextColor(r, g, b, font[4] or 1)
end

local function Words(button, plain, off)
	local text = button:GetFontString()
	if not text then return end
	local _, size = text:GetFont()
	size = type(size) == "number" and size > 5 and size or 13
	button:SetNormalFontObject(ButtonFont(size, plain))
	button:SetHighlightFontObject(ButtonFont(size, "highlight"))
	button:SetDisabledFontObject(ButtonFont(size, off))
end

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
