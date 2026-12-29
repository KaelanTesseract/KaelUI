-- What lies on a player: our own running heals, and what harms them. What we can take away also draws a ring in its kind's colour.
-- Addons may not read any of it in combat, so the game's own container finds and draws it.
local _, GR = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

local GAP = 2
local BIG = 1.27 -- (what harms, where a tile has the room for it)
-- The game marks the heals it wants on raid frames, but not all of them (Riptide is missing): so every short effect of our own
-- counts too. Longer ones are blessings and the like, except for the shaman's shields: Earth, Water, Lightning (with their ranks).
local SHORT = 30
local SHIELDS = {}
for _, id in ipairs({ 974, 32593, 32594, 408510, 52127, 24398, 33736, 324, 325, 905, 945, 8134, 10431, 10432 }) do SHIELDS[id] = true end
local KINDS = { Magic = "mana", Curse = "xp", Disease = "earth", Poison = "rep", Bleed = "bad" }

-- Only the number: the game's own "39 s" is wider than such a small icon.
local short
local function Short()
	if short then return short end
	short = C_StringUtil.CreateNumericRuleFormatter()
	short:SetBreakpoints({
		{ threshold = 0, step = 1, rounding = Enum.NumericRuleFormatRounding.Up, format = "%d" },
		{ threshold = 91, format = "%dm", components = { { div = 60, step = 1, rounding = Enum.NumericRuleFormatRounding.Nearest } } },
	})
	return short
end

local function Icon(button, stacks)
	button:SetSize(GR.ICON, GR.ICON)
	button:EnableMouse(false)
	button:SetIcon(UI.IconTexture(button))
	local time = button:CreateFontString(nil, "OVERLAY")
	Style.ApplyFont(time, "groupTime")
	time:SetPoint("CENTER", button, "CENTER", 0, 0)
	button:SetDurationText(time, { textFormatter = Short() })
	if not stacks then return end
	local count = button:CreateFontString(nil, "OVERLAY")
	Style.ApplyFont(count, "groupTime")
	count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
	button:SetApplicationCount(count)
	time:ClearAllPoints()
	time:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 2)
end

local function Colors()
	local map = {}
	for kind, key in pairs(KINDS) do map[kind] = CreateColor(Style.Color(key)) end
	return map
end

-- One container for each corner; `ring` is what the coloured ring goes around.
local function Container(cell, groups)
	local box = CreateFrame("AuraContainer", nil, cell.front, "CustomAuraContainerTemplate")
	box:SetFlowLayoutAnchorPoint("TOPRIGHT")
	box:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left, AnchorUtil.FlowDirection.Down)
	box:SetFlowLayoutMaximumLineSize(200)
	for i, group in ipairs(groups) do
		box:AddAuraGroup("group" .. i, group.filter, {
			maxFrameCount = group.max,
			candidateFilters = group.only,
			initializeFrame = function(button)
				Icon(button, group.stacks)
				if not group.ring then return end
				for _, line in ipairs(GR.Ring(button, 2, "OVERLAY", cell.edge)) do
					line:SetColorTexture(1, 1, 1, 1)
					button:AddDispelTypeTexture(line, { style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset, customDispelColorMap = Colors() })
				end
			end,
			layout = { elementSpacing = GAP, lineSpacing = GAP, groupSpacing = GAP, elementWidth = GR.ICON, elementHeight = GR.ICON },
		})
	end
	return box
end

function GR.CreateEffects(cell)
	cell.effects = {
		heals = Container(cell, {
			{ filter = "HELPFUL|PLAYER|RAID_IN_COMBAT", max = 3 },
			{ filter = "HELPFUL|PLAYER|!RAID_IN_COMBAT", max = 3, only = { maxDuration = SHORT } },
			{ filter = "HELPFUL|PLAYER|!RAID_IN_COMBAT", max = 2, only = { includeSpellIDs = SHIELDS } },
		}),
		harm = Container(cell, { { filter = "HARMFUL|RAID", max = 2, ring = true, stacks = true }, { filter = "HARMFUL|!RAID", max = 2, stacks = true } }),
	}
end

function GR.PlaceEffects(cell)
	local heals, harm, front = cell.effects.heals, cell.effects.harm, cell.front
	heals:ClearAllPoints()
	harm:ClearAllPoints()
	harm:SetFlowLayoutMaximumLineSize(cell.look == "tiles" and 2 * GR.ICON + GAP or 200) -- (two by two: the name stays readable)
	harm:SetScale(cell.look == "tiles" and BIG or 1)
	if cell.look == "tiles" then
		harm:SetPoint("TOPRIGHT", front, "TOPRIGHT", -3 / BIG, -3 / BIG)
		heals:SetPoint("BOTTOMRIGHT", front, "BOTTOMRIGHT", -3, 3 + GR.Lift(cell))
	else
		local y = cell.look == "lines" and 3 or 0
		harm:SetPoint("RIGHT", front, "RIGHT", -34, y)
		heals:SetPoint("RIGHT", harm, "LEFT", -GAP, 0)
	end
end

function GR.ShowEffects(cell, unit)
	if not cell.effects then return end
	local db = K:GetDB("Group")
	cell.effects.harm:SetAuraGroupEnabled("group2", db.harm == "all")
	for key, box in pairs(cell.effects) do
		local on = unit ~= nil and (key == "harm" or db.heals)
		if on then box:SetUnit(unit) end
		box:SetEnabled(on)
		box:SetShown(on)
	end
end
