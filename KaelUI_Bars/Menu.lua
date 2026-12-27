-- The game's menu and bags as small grey symbols in the lower right corner. The bag slots come out over the backpack when
-- the mouse is there (Fade.lua).
local _, B = ...
local K = KaelUI
local Style, UI = K.Style, K.UI

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local SYMBOL, BAG = 24, 22
local MENU = { Character = "character", Profession = "profession", Spellbook = "spellbook", Talent = "talent", Legacy = "legacy",
	QuestLog = "quest", Housing = "housing", Guild = "guild", LFD = "group", Collections = "collections", EJ = "journal", Help = "help",
	Store = "store", MainMenu = "menu" }

B.SLOTS = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton" }

local symbols, edges = {}, {}

-- The same symbol twice: grey, and light in the layer the game shows under the mouse.
local function Symbol(button, shape, size, point)
	for layer, color in pairs({ ARTWORK = "muted", HIGHLIGHT = "ink" }) do
		local texture = button:CreateTexture(nil, layer)
		texture:SetTexture(MEDIA .. "menu_" .. shape)
		texture:SetSize(size, size)
		texture:SetPoint(point, button, point, 0, 0)
		symbols[texture] = color
	end
end

local function DressMenu()
	UI.Discard(MicroMenu.BorderArt, MicroMenu.BackgroundArt)
	for name, shape in pairs(MENU) do
		local button = _G[name .. "MicroButton"]
		if button then
			UI.HideButtonArt(button)
			UI.Discard(button.Background, button.PushedBackground, button.Portrait, button.Shadow, button.PushedShadow, button.Emblem,
				button.HighlightEmblem, button.MainMenuBarPerformanceBar)
			Symbol(button, shape, SYMBOL, "CENTER")
		end
	end
end

local function DressBags()
	UI.Discard(BagsBar.BorderArt)
	local pack = MainMenuBarBackpackButton
	UI.HideButtonArt(pack)
	UI.Discard(pack.icon, pack.SlotHighlightTexture)
	Symbol(pack, "bag", BAG, "LEFT")
	pack.Count:ClearAllPoints()
	pack.Count:SetPoint("RIGHT", pack, "RIGHT", 0, 0)
	for _, name in ipairs(B.SLOTS) do
		local slot = _G[name]
		if slot then
			UI.HideButtonArt(slot)
			if slot.SquareMask then B.Round(slot.icon, slot.SquareMask, slot) end
			edges[slot] = B.Edge(slot)
		end
	end
end

-- (The game makes new lines between the bags whenever it lays them out.)
local function HideLines()
	for _, child in ipairs({ BagsBar:GetChildren() }) do
		if not child.icon then child:SetAlpha(0) end
	end
end

function B.PaintMenu()
	if not next(symbols) then
		DressMenu()
		DressBags()
	end
	for texture, color in pairs(symbols) do UI.Paint(texture, color) end
	for _, own in pairs(edges) do
		UI.Paint(own.edge, "menu", 0.9)
		UI.Paint(own.free, "ink", 0.3)
	end
	Style.ApplyFont(MainMenuBarBackpackButton.Count, "barCount")
	HideLines()
end
