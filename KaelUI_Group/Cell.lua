-- One player: the pieces and how each look arranges them. "tiles" fills a tile from below, "bars" a bar from the left, and
-- "lines" is a name with a thin line under it, like the other displays.
local _, GR = ...
local K = KaelUI
local L, UI, Style = K.L, K.UI, K.Style

-- width and height for a party and a raid; row: the party stands side by side
GR.LOOKS = {
	tiles = { party = { 104, 66 }, raid = { 88, 50 }, partypet = { 104, 38 }, raidpet = { 88, 36 }, gap = 4, row = true },
	lines = { party = { 190, 28 }, raid = { 118, 26 }, partypet = { 118, 26 }, raidpet = { 118, 26 }, gap = 10 },
	bars = { party = { 220, 36 }, raid = { 134, 26 }, partypet = { 134, 26 }, raidpet = { 134, 26 }, gap = 5 },
}
GR.COLUMN = 8 -- (between a raid's groups)
GR.BELOW = 14 -- (between groups one below the other)
GR.ICON = 15
local MANA = 4 -- (the mana bar in a tile or bar; under a line it is a little thinner)
GR.cells = {}

local function Bar(parent, level)
	local bar = CreateFrame("StatusBar", nil, parent)
	Style.Fill(bar)
	bar:SetFrameLevel(level)
	bar:EnableMouse(false)
	return bar
end

-- holder: the button (or, for the example, a plain frame) it all stands on.
function GR.NewCell(holder)
	local cell = { holder = holder }
	-- (everything stands on `body`: it goes pale when somebody is too far away)
	local body = CreateFrame("Frame", nil, holder)
	body:SetAllPoints(holder)
	body:EnableMouse(false)
	cell.body = body
	local level = holder:GetFrameLevel() + 1
	body:SetFrameLevel(level)
	cell.clip = CreateFrame("Frame", nil, body)
	cell.clip:SetFrameLevel(level)
	cell.clip:SetClipsChildren(true) -- (coming heals end where the bar ends)
	cell.clip:EnableMouse(false)
	cell.back = cell.clip:CreateTexture(nil, "BACKGROUND")
	cell.back:SetAllPoints(cell.clip)
	cell.health = Bar(cell.clip, level + 1)
	cell.health:SetAllPoints(cell.clip)
	cell.heal = Bar(cell.clip, level + 1)
	cell.mana = Bar(body, level + 1)
	cell.mana.back = cell.mana:CreateTexture(nil, "BACKGROUND")
	cell.mana.back:SetAllPoints(cell.mana)
	cell.mana:Hide()
	local front = CreateFrame("Frame", nil, body)
	front:SetAllPoints(body)
	front:SetFrameLevel(level + 3)
	front:EnableMouse(false)
	cell.front = front
	cell.edge = CreateFrame("Frame", nil, front) -- (what coloured rings go around)
	cell.edge:EnableMouse(false)
	cell.name = front:CreateFontString(nil, "OVERLAY")
	cell.name:SetWordWrap(false)
	cell.value = front:CreateFontString(nil, "OVERLAY")
	cell.threat = front:CreateTexture(nil, "OVERLAY")
	cell.threat:SetColorTexture(Style.Color("bad"))
	cell.threat:Hide()
	cell.mark = front:CreateTexture(nil, "OVERLAY")
	cell.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
	cell.mark:SetSize(14, 14)
	cell.mark:Hide()
	cell.roles = {}
	for role, shape in pairs({ TANK = "role_tank", HEALER = "role_healer" }) do
		local icon = UI.Shape(front, "OVERLAY", shape)
		icon:SetSize(12, 12)
		icon:Hide()
		UI.Paint(icon, "ink")
		cell.roles[role] = icon
	end
	cell.check = front:CreateTexture(nil, "OVERLAY")
	cell.check:SetSize(20, 20)
	cell.check:SetPoint("CENTER", front, "CENTER", 0, 0)
	cell.check:Hide()
	cell.rez = front:CreateTexture(nil, "OVERLAY")
	cell.rez:SetAtlas("RaidFrame-Icon-Rez")
	cell.rez:SetSize(16, 16)
	cell.rez:Hide()
	cell.summon = front:CreateTexture(nil, "OVERLAY")
	cell.summon:SetSize(16, 16)
	cell.summon:Hide()
	cell.meal = front:CreateTexture(nil, "OVERLAY")
	cell.meal:SetSize(14, 14)
	cell.meal:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	cell.meal:Hide()
	cell.target = GR.Ring(front, 1, "OVERLAY")
	for _, line in ipairs(cell.target) do line:SetColorTexture(Style.Color("ink")) end
	GR.cells[#GR.cells + 1] = cell
	return cell
end

-- Four lines around `over` (or its parent).
function GR.Ring(parent, width, layer, over)
	over = over or parent
	local ring = {}
	for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local line = parent:CreateTexture(nil, layer)
		if i < 3 then
			line:SetPoint(side .. "LEFT", over, side .. "LEFT", 0, 0)
			line:SetPoint(side .. "RIGHT", over, side .. "RIGHT", 0, 0)
			line:SetHeight(width)
		else
			line:SetPoint("TOP" .. side, over, "TOP" .. side, 0, 0)
			line:SetPoint("BOTTOM" .. side, over, "BOTTOM" .. side, 0, 0)
			line:SetWidth(width)
		end
		ring[i] = line
	end
	return ring
end

local function Put(region, ...)
	region:ClearAllPoints()
	region:SetPoint(...)
end

-- "TANK", "HEALER" or anything else for no sign. Beside a name it pushes the name to the right.
function GR.ShowRole(cell, role)
	cell.role = role
	for name, icon in pairs(cell.roles) do
		icon:SetShown(name == role)
		if cell.look == "tiles" then
			Put(icon, "BOTTOMLEFT", cell.front, "BOTTOMLEFT", 4, 4 + GR.Lift(cell))
		else
			Put(icon, "LEFT", cell.front, "LEFT", cell.look == "bars" and 7 or 0, cell.look == "lines" and 4 or 0)
		end
	end
	if cell.look == "tiles" then return end
	local x = (cell.look == "bars" and 8 or 0) + (cell.roles[role] and 15 or 0)
	local corner = cell.look == "bars" and "LEFT" or "BOTTOMLEFT"
	cell.name:SetPoint(corner, cell.front, corner, x, cell.look == "lines" and 8 or 0)
end

-- Somebody dead who is being brought back ("coming") or has only to say yes ("offered"). Anything else: no sign.
function GR.ShowRez(cell, state)
	cell.rez:SetShown(state ~= nil)
	if not state then return end
	if cell.look == "tiles" then
		Put(cell.rez, "BOTTOMRIGHT", cell.front, "BOTTOMRIGHT", -3, 4 + GR.Lift(cell))
	else
		Put(cell.rez, "RIGHT", cell.front, "RIGHT", -52, cell.look == "lines" and 3 or 0)
	end
	cell.value:SetText(state == "coming" and L["Rez"] or L["Rezzed"])
	cell.value:SetTextColor(Style.Color(state == "coming" and "cast" or "rep"))
end

-- Somebody who is being summoned: "pending", "accepted" or "declined"; anything else: no sign. quiet: the sign without the word.
local SUMMONS = { pending = { "RaidFrame-Icon-SummonPending", "Summoning" }, accepted = { "RaidFrame-Icon-SummonAccepted", "Summoned" },
	declined = { "RaidFrame-Icon-SummonDeclined", "Declined" } } -- (L["Summoning"], L["Summoned"], L["Declined"])
local function Aside(cell, sign)
	if cell.look == "tiles" then
		Put(sign, "TOPLEFT", cell.front, "TOPLEFT", 3, -3)
	else
		Put(sign, "RIGHT", cell.front, "RIGHT", -52, cell.look == "lines" and 3 or 0)
	end
end
function GR.ShowSummon(cell, state, quiet)
	local own = SUMMONS[state]
	if own and cell.look ~= "tiles" and cell.rez:IsShown() then own = nil end -- (no room for both)
	cell.summon:SetShown(own ~= nil)
	if not own then return end
	cell.summon:SetAtlas(own[1])
	Aside(cell, cell.summon)
	if quiet or cell.look ~= "tiles" then return end -- (in the narrow looks the word would cover the name)
	cell.value:SetText(L[own[2]])
	cell.value:SetTextColor(Style.Color("ink"))
end

-- Somebody who sits down to "eat", "drink" or "both"; anything else, or with one of the other signs: none.
local EAT, DRINK = 433, 430 -- (the spells whose pictures are shown)
local MEALS = { eat = { EAT, "Eating" }, drink = { DRINK, "Drinking" }, both = { DRINK, "Eating, drinking" } } -- (L["Eating"], L["Drinking"], L["Eating, drinking"])
function GR.ShowMeal(cell, state)
	local own = not cell.summon:IsShown() and not cell.rez:IsShown() and MEALS[state] or nil
	cell.meal:SetShown(own ~= nil and cell.look ~= "tiles") -- (a tile has room for the word, the narrow looks only for the picture)
	if not own then return end
	if cell.look ~= "tiles" then
		cell.meal:SetTexture(C_Spell.GetSpellTexture(own[1]))
		return Aside(cell, cell.meal)
	end
	cell.value:SetText(L[own[2]])
	cell.value:SetTextColor(Style.Color("ink"))
end

-- Whose mana is shown: "off", "healer" or "all" (of those who have any).
function GR.ManaWanted(cell) return not cell.pet and K:GetDB("Group")[cell.kind .. "Mana"] or "off" end
-- How far a tile's lower corners move up for it. The same for all, with mana or not: in combat nothing has to move.
function GR.Lift(cell) return cell.look == "tiles" and GR.ManaWanted(cell) ~= "off" and MANA + 1 or 0 end

-- The mana bar, and room for it.
function GR.ShowMana(cell, on)
	cell.mana:SetShown(on)
	if cell.look == "lines" then return end
	cell.clip:SetPoint("BOTTOMRIGHT", cell.body, "BOTTOMRIGHT", 0, on and MANA + 1 or 0)
end

local dress = {}
local function Full(cell)
	Put(cell.clip, "TOPLEFT", cell.body, "TOPLEFT", 0, 0)
	Put(cell.mana, "BOTTOMLEFT", cell.body, "BOTTOMLEFT", 0, 0)
	cell.mana:SetPoint("BOTTOMRIGHT", cell.body, "BOTTOMRIGHT", 0, 0)
	cell.mana:SetHeight(MANA)
end
function dress.tiles(cell)
	Full(cell)
	Put(cell.name, "BOTTOM", cell.front, "CENTER", 0, -1)
	cell.name:SetPoint("LEFT", cell.front, "LEFT", 4, 0)
	cell.name:SetPoint("RIGHT", cell.front, "RIGHT", -4, 0)
	cell.name:SetJustifyH("CENTER")
	Put(cell.value, "TOP", cell.front, "CENTER", 0, -2)
	Put(cell.threat, "TOPLEFT", cell.front, "TOPLEFT", 4, -4)
	cell.threat:SetSize(6, 6)
	Put(cell.mark, "TOP", cell.front, "TOP", 0, -1)
end
function dress.bars(cell)
	Full(cell)
	Put(cell.value, "RIGHT", cell.front, "RIGHT", -7, 0)
	Put(cell.name, "LEFT", cell.front, "LEFT", 8, 0)
	cell.name:SetPoint("RIGHT", cell.front, "RIGHT", -34, 0)
	cell.name:SetJustifyH("LEFT")
	Put(cell.threat, "RIGHT", cell.front, "LEFT", -3, 0)
	cell.threat:SetSize(3, 18)
	Put(cell.mark, "CENTER", cell.front, "TOP", 0, 0)
end
function dress.lines(cell)
	cell.clip:ClearAllPoints()
	cell.clip:SetPoint("BOTTOMLEFT", cell.body, "BOTTOMLEFT", 0, 3)
	cell.clip:SetPoint("BOTTOMRIGHT", cell.body, "BOTTOMRIGHT", 0, 3)
	cell.clip:SetHeight(Style.Size("thin"))
	Put(cell.mana, "TOPLEFT", cell.clip, "BOTTOMLEFT", 0, -1)
	cell.mana:SetPoint("TOPRIGHT", cell.clip, "BOTTOMRIGHT", 0, -1)
	cell.mana:SetHeight(MANA - 1)
	Put(cell.value, "BOTTOMRIGHT", cell.front, "BOTTOMRIGHT", 0, 8)
	Put(cell.name, "BOTTOMLEFT", cell.front, "BOTTOMLEFT", 0, 8)
	cell.name:SetPoint("RIGHT", cell.front, "RIGHT", -30, 0)
	cell.name:SetJustifyH("LEFT")
	Put(cell.threat, "RIGHT", cell.front, "LEFT", -7, 0)
	cell.threat:SetSize(3, 18)
	Put(cell.mark, "CENTER", cell.front, "TOP", 0, 0)
end

-- Puts on a look. (Not the button's size: that's the game's in combat.)
function GR.Dress(cell, look)
	cell.look = look
	local small = cell.pet or cell.kind == "raid"
	Style.ApplyFont(cell.name, "note")
	Style.ApplyFont(cell.value, "note", small and 0.93 or 1)
	dress[look](cell)
	local air = look == "lines" and 4 or 0
	cell.edge:ClearAllPoints()
	cell.edge:SetPoint("TOPLEFT", cell.front, "TOPLEFT", -air, air)
	cell.edge:SetPoint("BOTTOMRIGHT", cell.front, "BOTTOMRIGHT", air, -air)
	local up = look == "tiles" and K:GetDB("Group")[cell.kind .. "Fill"] ~= "side" -- (the other looks always fill sideways)
	for _, bar in ipairs({ cell.health, cell.heal }) do bar:SetOrientation(up and "VERTICAL" or "HORIZONTAL") end
	local fill = cell.health:GetStatusBarTexture()
	cell.heal:ClearAllPoints()
	if up then
		cell.heal:SetPoint("BOTTOMLEFT", fill, "TOPLEFT", 0, 0)
		cell.heal:SetPoint("BOTTOMRIGHT", fill, "TOPRIGHT", 0, 0)
		cell.heal:SetHeight(GR.LOOKS[look][cell.pet and cell.kind .. "pet" or cell.kind][2])
	else
		cell.heal:SetPoint("TOPLEFT", fill, "TOPRIGHT", 0, 0)
		cell.heal:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT", 0, 0)
		cell.heal:SetWidth(GR.LOOKS[look][cell.pet and cell.kind .. "pet" or cell.kind][1])
	end
	local r, g, b = Style.Color("rep")
	cell.heal:SetStatusBarColor(r, g, b, 0.65)
	if look == "lines" then cell.back:SetColorTexture(0, 0, 0, 0.6) else
		r, g, b = Style.Color("menu")
		cell.back:SetColorTexture(r, g, b, 0.86)
	end
	cell.mana:SetStatusBarColor(Style.Color("mana"))
	cell.mana.back:SetColorTexture(0, 0, 0, 0.6)
	GR.ShowMana(cell, cell.mana:IsShown())
	if cell.effects then GR.PlaceEffects(cell) end
	GR.ShowRole(cell, cell.role or "")
	GR.PaintClass(cell, cell.class)
end

-- The player's class: the fill in a tile or bar, the name over a line. Nothing: unknown.
function GR.PaintClass(cell, class)
	cell.class = class
	local r, g, b = Style.Color("muted")
	local own = class and RAID_CLASS_COLORS[class]
	if own then r, g, b = own.r, own.g, own.b end
	if cell.look == "lines" then
		cell.name:SetTextColor(r, g, b)
		cell.health:SetStatusBarColor(Style.Color("ink"))
	else
		cell.name:SetTextColor(Style.Color("ink"))
		cell.health:SetStatusBarColor(r, g, b, 0.5)
	end
end
