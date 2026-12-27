-- The shaman's totem bar: rounded icons with a thin edge in the element's colour (all there is of an empty place), and the
-- list a totem is chosen from. Buttons, clicks and the list itself stay the game's.
local _, B = ...
local K = KaelUI
local UI = K.UI

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local ELEMENTS = { "fire", "earth", "water", "air" } -- (the game's numbers for the four places)
local PLACES, BUTTONS = 4, 12

local places, arrows, choices = {}, {}, {}
local list -- the ground of the list
local AROUND = 90 -- (so far beside and above the open list a click does nothing)

-- The list opens over other bars: it lies in front of them, and a click beside it must not use what is behind.
local function InFront()
	MultiCastFlyoutFrame:SetFrameStrata("FULLSCREEN")
	MultiCastFlyoutFrame:EnableMouse(true)
	MultiCastFlyoutFrameOpenButton:SetFrameStrata("DIALOG")
	MultiCastSummonSpellButton.flyoutButton:SetFrameStrata("DIALOG")
	local shield = CreateFrame("Frame", nil, MultiCastFlyoutFrame)
	shield:SetFrameStrata("HIGH")
	shield:EnableMouse(true)
	shield:SetPoint("TOPLEFT", MultiCastFlyoutFrame, "TOPLEFT", -AROUND, AROUND)
	shield:SetPoint("BOTTOMRIGHT", MultiCastFlyoutFrame, "BOTTOMRIGHT", AROUND, 0)
	B.totemShield = shield
end

local function Arrow(button, up)
	UI.HideButtonArt(button)
	for layer, color in pairs({ ARTWORK = "muted", HIGHLIGHT = "ink" }) do
		local arrow = button:CreateTexture(nil, layer)
		arrow:SetTexture(MEDIA .. "arrow")
		if up then arrow:SetTexCoord(0, 1, 1, 0) end
		arrow:SetSize(14, 14)
		arrow:SetPoint("CENTER", button, "CENTER", 0, 0)
		arrows[arrow] = color
	end
end

local function PaintChoice(button)
	local own = choices[button]
	UI.Paint(own.edge, "menu", 0.9)
	UI.Paint(own.free, "ink", 0.3)
	UI.Paint(own.none, "muted")
	UI.Paint(button:GetHighlightTexture(), "ink", 0.6)
	-- (the first choice is "no totem": a cross instead of the game's picture)
	local none = button.spellId == 0
	button.icon:SetAlpha(none and 0 or 1)
	own.none:SetShown(none)
end

local function DressChoices()
	for _, button in ipairs(MultiCastFlyoutFrame.buttons or {}) do
		if not choices[button] then
			local own = B.Edge(button)
			choices[button] = own
			local mask = button:CreateMaskTexture()
			mask:SetTexture(MEDIA .. "slot_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetAllPoints(button)
			button.icon:AddMaskTexture(mask)
			own.none = button:CreateTexture(nil, "ARTWORK")
			own.none:SetTexture(MEDIA .. "close")
			own.none:SetSize(14, 14)
			own.none:SetPoint("CENTER", button, "CENTER", 0, 0)
			B.Ring(button:GetHighlightTexture(), button)
		end
		PaintChoice(button)
	end
end

local function Dress()
	for i = 1, PLACES do
		local place = _G["MultiCastSlotButton" .. i]
		UI.Discard(place.background, place.overlayTex)
		B.Ring(place:GetHighlightTexture(), place)
		places[i] = place:CreateTexture(nil, "BORDER")
		B.Ring(places[i], place)
	end
	for i = 1, BUTTONS do UI.Discard(_G["MultiCastActionButton" .. i].overlayTex) end
	for _, name in ipairs({ "MultiCastSummonSpellButton", "MultiCastRecallSpellButton" }) do UI.Discard(_G[name .. "Highlight"]) end
	UI.Discard(MultiCastFlyoutFrame.top, MultiCastFlyoutFrame.middle)
	list = UI.Shape(MultiCastFlyoutFrame, "BACKGROUND", "button")
	list:SetAllPoints(MultiCastFlyoutFrame)
	Arrow(MultiCastFlyoutFrameCloseButton)
	Arrow(MultiCastFlyoutFrameOpenButton, true)
	Arrow(MultiCastSummonSpellButton.flyoutButton, true)
	hooksecurefunc("MultiCastFlyoutFrame_ToggleFlyout", DressChoices)
	K:AfterCombat(InFront)
end

function B.PaintTotems()
	if not MultiCastActionBarFrame then return end
	if not list then Dress() end
	for i = 1, PLACES do
		local color = ELEMENTS[_G["MultiCastSlotButton" .. i]:GetID()] or "ink"
		UI.Paint(places[i], color, 0.9)
		UI.Paint(_G["MultiCastSlotButton" .. i]:GetHighlightTexture(), "ink", 0.6)
		for page = 0, BUTTONS / PLACES - 1 do B.PaintButton(_G["MultiCastActionButton" .. page * PLACES + i], color) end
	end
	B.PaintButton(MultiCastSummonSpellButton)
	B.PaintButton(MultiCastRecallSpellButton)
	UI.Paint(list, "menu")
	for arrow, color in pairs(arrows) do UI.Paint(arrow, color) end
	for button in pairs(choices) do PaintChoice(button) end
end
