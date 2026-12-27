-- The looks of the game's action buttons: rounded icons with a thin edge, no frames, nothing at all where a slot is empty.
-- Only pictures and texts change. The buttons, their keys and their clicks stay the game's.
local _, B = ...
local K = KaelUI
local Style, UI = K.Style, K.UI

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local TIME_FONT = "KaelUIBarsTime"
local CROP = 0.07

B.BARS = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6",
	"MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar" }

local dressed = {} -- button -> our textures

function B.Ring(texture, button, inset)
	texture:SetTexture(MEDIA .. "slot_ring")
	texture:SetTexCoord(0, 1, 0, 1)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", button, "TOPLEFT", inset or 0, -(inset or 0))
	texture:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -(inset or 0), inset or 0)
end

function B.Round(icon, mask, button)
	mask:SetTexture(MEDIA .. "slot_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:ClearAllPoints()
	mask:SetAllPoints(button)
	icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP)
end

-- An edge for the icon, and under the icon a faint one: that shows free slots while a spell is dragged.
function B.Edge(button)
	local edge = button:CreateTexture(nil, "BORDER")
	B.Ring(edge, button)
	local free = button:CreateTexture(nil, "BACKGROUND", nil, -7)
	B.Ring(free, button, 3)
	return { edge = edge, free = free }
end

local function Dress(button)
	dressed[button] = B.Edge(button)
	UI.Discard(button.NormalTexture, button.SlotArt, button.SlotBackground)
	B.Round(button.icon, button.IconMask, button)
	button.Name:SetAlpha(0) -- (a macro's name)
	for _, key in ipairs({ "cooldown", "lossOfControlCooldown", "chargeCooldown" }) do
		local swipe = button[key]
		if swipe then
			swipe:ClearAllPoints()
			swipe:SetAllPoints(button)
			if key ~= "chargeCooldown" then swipe:SetSwipeTexture(MEDIA .. "slot_mask", 0, 0, 0, 0.7) end
		end
	end
	button.cooldown:SetCountdownFont(TIME_FONT)
end

-- edge: the colour of its edge, dark by default.
function B.PaintButton(button, edge)
	if not dressed[button] then Dress(button) end
	local own = dressed[button]
	UI.Paint(own.edge, edge or "menu", 0.9)
	UI.Paint(own.free, "ink", 0.3)
	-- (the game puts its pictures back when its layout changes)
	for key, alpha in pairs({ PushedTexture = 1, HighlightTexture = 0.6, CheckedTexture = 0.9, NewActionTexture = 0.5, SpellHighlightTexture = 0.8 }) do
		local texture = button[key]
		if texture then
			B.Ring(texture, button)
			UI.Paint(texture, "ink", alpha)
		end
	end
	if button.Border then B.Ring(button.Border, button) end -- (worn items: the game colours it)
	if button.Flash then
		B.Ring(button.Flash, button)
		UI.Paint(button.Flash, "bad")
	end
	Style.ApplyFont(button.HotKey, "barKey")
	Style.ApplyFont(button.Count, "barCount")
end

-- The lions beside the main bar are parts of their own here: Edit Mode's "hide bar art" leaves them.
local function RemoveLions()
	local caps = MainActionBar.EndCaps
	for _, key in ipairs({ "LeftEndCap", "RightEndCap" }) do
		if caps and caps[key] then UI.Discard(caps[key].Texture) end
	end
end

function B.PaintButtons()
	RemoveLions()
	if not B.font then B.font = CreateFont(TIME_FONT) end
	Style.ApplyFont(B.font, "barTime")
	B.font:SetTextColor(Style.Color("ink"))
	for _, name in ipairs(B.BARS) do
		local bar = _G[name]
		for _, button in pairs(bar and bar.actionButtons or {}) do
			B.PaintButton(button)
		end
	end
end
