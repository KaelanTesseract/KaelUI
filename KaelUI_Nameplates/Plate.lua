-- One plate: a name with a fine line under it. The game's own plate stays below, unseen, because the game takes its place
-- for clicks; ours lies on its health line.
local _, N = ...
local K = KaelUI
local Style = K.Style

local WIDTH, WIDTH_TARGET, GAP = 124, 190, 3
local EVENTS = { UNIT_HEALTH = "Health", UNIT_MAXHEALTH = "Health", UNIT_NAME_UPDATE = "Identity", UNIT_LEVEL = "Identity",
	UNIT_FACTION = "All", UNIT_FLAGS = "All", UNIT_THREAT_LIST_UPDATE = "Line" }

local percentCurve
local spare = {}
N.plates = {} -- unit -> ours
local unseen = {} -- the game's plates we hide

-- ---- the game's plate -----------------------------------------------------------------------------------------
local hooked = {}
local function Unseen(blizzard)
	unseen[blizzard] = true
	if not hooked[blizzard] then
		hooked[blizzard] = true
		-- (the game sets it back to 1 now and then)
		local busy = false
		hooksecurefunc(blizzard, "SetAlpha", function(frame)
			if busy or not unseen[frame] then return end
			busy = true
			frame:SetAlpha(0)
			busy = false
		end)
		-- The sign for "talk to" and the quests' own bars stay.
		for _, key in ipairs({ "SoftTargetFrame", "WidgetContainer" }) do
			if blizzard[key] then blizzard[key]:SetIgnoreParentAlpha(true) end
		end
	end
	blizzard:SetAlpha(0)
end

local function Seen(blizzard)
	if not unseen[blizzard] then return end
	unseen[blizzard] = nil
	blizzard:SetAlpha(1)
end

-- ---- drawing --------------------------------------------------------------------------------------------------
local draw = {}

function draw.Health(plate)
	if plate.friend then return end
	local unit = plate.unit
	plate.bar:SetMinMaxValues(0, UnitHealthMax(unit))
	plate.bar:SetValue(UnitHealth(unit))
	if plate.target then plate.side:SetFormattedText("%.0f %%", UnitHealthPercent(unit, true, percentCurve)) end
end

function draw.Line(plate)
	if not plate.friend then plate.bar:SetStatusBarColor(N.LineColor(plate.unit)) end
end

local RANKED = { elite = true, rareelite = true, rare = true, worldboss = true }

function draw.Identity(plate)
	local unit = plate.unit
	plate.name:SetText((UnitName(unit)))
	plate.name:SetTextColor(N.NameColor(unit))
	if plate.friend or plate.target then return end
	local level, rank = UnitLevel(unit), UnitClassification(unit)
	local text = level > 0 and tostring(level) or "??"
	plate.side:SetText(RANKED[rank] and text .. "+" or text)
	local r, g, b = K.UI.LevelColor(unit)
	if not r then r, g, b = Style.Color("muted") end
	plate.side:SetTextColor(r, g, b)
end

function draw.Mark(plate)
	local index = GetRaidTargetIndex(plate.unit)
	local marked = type(index) ~= "nil" -- (it is secret)
	if marked then plate.mark:SetSpriteSheetCell(index, 4, 4) end
	plate.mark:SetShown(marked)
end

-- Sizes and places: the target's is bigger and shows percent, a friend's is only the name.
function draw.Shape(plate)
	local friend, target = plate.friend, plate.target
	local db = K:GetDB("Nameplates")
	plate:SetScale(768 / 1080 * db.size)
	plate:SetWidth((target and WIDTH_TARGET or WIDTH) * db.length)
	local font = target and "plateTarget" or "plate"
	Style.ApplyFont(plate.name, font)
	Style.ApplyFont(plate.side, font)
	plate.bar:SetHeight(target and db.line + 1 or db.line)
	plate.bar:SetShown(not friend)
	plate.side:SetShown(not friend)
	plate.name:ClearAllPoints()
	if friend then
		plate.name:SetPoint("BOTTOM", plate.bar, "TOP", 0, GAP)
		plate.name:SetJustifyH("CENTER")
	else
		plate.name:SetPoint("BOTTOMLEFT", plate.bar, "TOPLEFT", 0, GAP)
		plate.name:SetPoint("RIGHT", plate.side, "LEFT", -6, 0)
		plate.name:SetJustifyH("LEFT")
	end
	if target then plate.side:SetTextColor(Style.Color("muted")) end
end

function draw.All(plate)
	plate.friend = N.IsFriend(plate.unit)
	draw.Shape(plate)
	draw.Identity(plate)
	draw.Health(plate)
	draw.Line(plate)
	draw.Mark(plate)
	N.DrawEffects(plate)
end

function N.Draw(plate, part) K.Safe(draw[part], plate) end

-- ---- coming and going -----------------------------------------------------------------------------------------
local function Create()
	if not percentCurve then
		percentCurve = C_CurveUtil.CreateCurve()
		percentCurve:AddPoint(0, 0)
		percentCurve:AddPoint(1, 100)
	end
	local plate = CreateFrame("Frame", nil, UIParent)
	plate:SetIgnoreParentScale(true) -- (as large near as far)
	plate:SetHeight(30)
	plate.bar = Style.Bar(plate, "plateBar")
	plate.bar:SetPoint("LEFT", plate, "LEFT", 0, 0)
	plate.bar:SetPoint("RIGHT", plate, "RIGHT", 0, 0)
	plate.name = Style.Font(plate:CreateFontString(nil, "OVERLAY"), "plate")
	plate.name:SetWordWrap(false)
	plate.side = Style.Font(plate:CreateFontString(nil, "OVERLAY"), "plate")
	plate.side:SetPoint("BOTTOMRIGHT", plate.bar, "TOPRIGHT", 0, GAP)
	plate.side:SetJustifyH("RIGHT")
	plate.mark = plate:CreateTexture(nil, "OVERLAY")
	plate.mark:SetSize(20, 20)
	plate.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
	plate.mark:SetPoint("RIGHT", plate.bar, "LEFT", -5, 6)
	plate:SetScript("OnEvent", function(self, event)
		N.Draw(self, EVENTS[event])
		if EVENTS[event] == "All" and self.target then N.DrawExtras() end -- (a friend may have turned foe)
	end)
	return plate
end

function N.Add(unit)
	local base = C_NamePlate.GetNamePlateForUnit(unit)
	if not base then return end
	if N.plates[unit] then N.Remove(unit) end
	local blizzard = base.UnitFrame
	-- Some things only have a bar of a quest, no health: the game's plate stays.
	if UnitNameplateShowsWidgetsOnly(unit) then
		if blizzard then Seen(blizzard) end
		return
	end
	local plate = table.remove(spare) or Create()
	plate.unit, plate.base, plate.blizzard, plate.target = unit, base, blizzard, false
	plate:SetParent(base)
	plate:ClearAllPoints()
	local line = blizzard and blizzard.HealthBarsContainer and blizzard.HealthBarsContainer.healthBar
	plate:SetPoint("CENTER", line or base, "CENTER", 0, 0)
	if blizzard then Unseen(blizzard) end
	for event in pairs(EVENTS) do plate:RegisterUnitEvent(event, unit) end
	N.plates[unit] = plate
	N.Draw(plate, "All")
	plate:Show()
	return plate
end

function N.Remove(unit)
	local plate = N.plates[unit]
	if not plate then return end
	N.plates[unit] = nil
	N.LeaveTarget(plate)
	plate:UnregisterAllEvents()
	plate:Hide()
	plate:ClearAllPoints()
	plate:SetParent(UIParent)
	if plate.blizzard then Seen(plate.blizzard) end
	plate.unit, plate.base, plate.blizzard = nil, nil, nil
	N.DrawEffects(plate) -- (none without a unit)
	spare[#spare + 1] = plate
end
