-- A small window with the mana of all healers: a name, a thin bar, the percent. Theirs is secret in a fight: it's only handed on to
-- bars and texts.
local _, GR = ...
local K = KaelUI
local L, UI, Style = K.L, K.UI, K.Style

local MANA = 0 -- (Enum.PowerType.Mana)
local WIDE, ROW, PAD, BAR = 176, 25, 8, 3
local CAN = { PRIEST = true, DRUID = true, SHAMAN = true, PALADIN = true }
local EXAMPLE = { { "Mira", "PRIEST", 82 }, { "Nell", "PRIEST", 47, "drink" }, { "Pia", "DRUID", 18 }, { "Ruk", "SHAMAN", 64 } }
local WORDS = { eat = "Eating", drink = "Drinking", both = "Drinking" }
local window, ground, percents, colors
local rows, shown = {}, {} -- (shown: unit -> row)
GR.healerRows = rows

local function DB() return K:GetDB("Group") end
local function Known(value) return value ~= nil and not issecretvalue(value) end

local function Wanted()
	local db = DB()
	if not db.on or db.healers == "off" then return false end
	return IsInRaid() or db.healers == "both" and IsInGroup()
end

-- Those with the role; where nobody has taken it (or as chosen) everybody whose class can heal.
local function Healers()
	local db, raid = DB(), IsInRaid()
	local role, class = {}, {}
	for i = raid and 1 or 0, raid and GetNumGroupMembers() or 4 do
		local unit = raid and "raid" .. i or i == 0 and "player" or "party" .. i
		local me = UnitIsUnit(unit, "player")
		if UnitExists(unit) and (db.healersMe or not (Known(me) and me)) then
			local own, _, kind = UnitGroupRolesAssigned(unit), UnitClass(unit)
			if Known(own) and own == "HEALER" then role[#role + 1] = unit end
			if Known(kind) and CAN[kind] then class[#class + 1] = unit end
		end
	end
	return db.healersWho == "role" and #role > 0 and role or class
end

local function Row(i)
	if rows[i] then return rows[i] end
	local row = CreateFrame("Frame", nil, window)
	row:SetHeight(ROW)
	row:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -PAD - (i - 1) * ROW)
	row:SetPoint("RIGHT", window, "RIGHT", -PAD, 0)
	row.value = UI.Text(row, "note", "ink")
	row.value:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -1)
	row.value:SetJustifyH("RIGHT")
	row.state = UI.Text(row, "tipSmall", "muted")
	row.state:SetPoint("TOPRIGHT", row, "TOPRIGHT", -50, -3)
	row.name = UI.Text(row, "note")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
	row.name:SetPoint("RIGHT", row.state, "LEFT", -6, 0)
	row.name:SetWordWrap(false)
	row.bar = CreateFrame("StatusBar", nil, row)
	Style.Fill(row.bar)
	row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 3)
	row.bar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 3)
	row.bar:SetHeight(BAR)
	row.back = row.bar:CreateTexture(nil, "BACKGROUND")
	row.back:SetAllPoints(row.bar)
	row.back:SetColorTexture(0, 0, 0, 0.6)
	rows[i] = row
	return row
end

local function Name(row, name, class)
	row.name:SetText(name)
	local own = class and RAID_CLASS_COLORS[class]
	if own then row.name:SetTextColor(own.r, own.g, own.b) else row.name:SetTextColor(Style.Color("ink")) end
	row.bar:SetStatusBarColor(Style.Color("mana"))
end

local function Amount(row, unit)
	row.bar:SetMinMaxValues(0, UnitPowerMax(unit, MANA))
	row.bar:SetValue(UnitPower(unit, MANA))
	if row.gone then return end
	row.value:SetFormattedText("%.0f %%", UnitPowerPercent(unit, MANA, false, percents))
	row.value:SetTextColor(UnitPowerPercent(unit, MANA, false, colors):GetRGBA())
end

-- Dead or away instead of the percent; beside it who is drinking.
local function State(row, unit)
	local there, dead, ghost = UnitIsConnected(unit), UnitIsDeadOrGhost(unit), UnitIsGhost(unit)
	row.gone = Known(there) and not there and L["Offline"] or Known(ghost) and ghost and L["Ghost"] or Known(dead) and dead and L["Dead"] or nil
	local meal = not row.gone and WORDS[GR.Meal(unit)]
	row.state:SetText(meal and L[meal] or "")
	if not row.gone then return Amount(row, unit) end
	row.value:SetText(row.gone)
	row.value:SetTextColor(Style.Color("muted"))
end

local function Curves()
	percents = percents or C_CurveUtil.CreateCurve()
	percents:ClearPoints()
	percents:AddPoint(0, 0)
	percents:AddPoint(1, 100)
	colors = C_CurveUtil.CreateColorCurve()
	colors:SetType(Enum.LuaCurveType.Step)
	for _, step in ipairs({ { 0, "bad" }, { 0.2, "warn" }, { 0.4, "ink" } }) do
		local r, g, b = Style.Color(step[2])
		colors:AddPoint(step[1], CreateColor(r, g, b, 1))
	end
end

local function Example(row, own)
	Name(row, own[1], own[2])
	row.bar:SetMinMaxValues(0, 100)
	row.bar:SetValue(own[3])
	row.value:SetText(own[3] .. " %")
	row.value:SetTextColor(Style.Color(own[3] < 20 and "bad" or own[3] < 40 and "warn" or "ink"))
	row.state:SetText(own[4] and L[WORDS[own[4]]] or "")
end

local function List()
	shown = {}
	local example = GR.example and DB().on and DB().healers ~= "off"
	local list = example and EXAMPLE or Wanted() and Healers() or {}
	for i, own in ipairs(list) do
		local row = Row(i)
		if example then Example(row, own) else
			shown[own] = row
			local _, class = UnitClass(own)
			Name(row, UnitName(own), Known(class) and class or nil)
			State(row, own)
		end
		row:Show()
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	window:SetSize(WIDE, 2 * PAD + math.max(1, #list) * ROW - 2)
	window:SetShown(#list > 0)
end

local waiting = false
local function Later()
	if waiting then return end
	waiting = true
	C_Timer.After(0, function()
		waiting = false
		K.Safe(List)
	end)
end

-- The settings or the look changed.
function GR.DrawHealers()
	if not window then return end
	if DB().healers ~= "off" then
		K:RegisterMover(window, "healers", L["Mana of the healers"], { "TOPRIGHT", "RIGHT", -300, 120 }, function() return DB().healersSize end)
	end
	Curves()
	List()
end

local POWER = { UNIT_POWER_UPDATE = true, UNIT_MAXPOWER = true }
local STATE = { UNIT_FLAGS = true, UNIT_CONNECTION = true, UNIT_AURA = true }
function GR.WatchHealers()
	window = CreateFrame("Frame", nil, UIParent)
	GR.healerWindow = window
	window:Hide()
	window:SetFrameStrata("LOW")
	window:SetClampedToScreen(true)
	ground = UI.Shape(window, "BACKGROUND", "card")
	ground:SetAllPoints(window)
	UI.OnStyle(function() UI.Paint(ground, "menu", 0.86) end)
	K:MoveBy(window, "healers")
	for event in pairs(POWER) do window:RegisterEvent(event) end
	for event in pairs(STATE) do window:RegisterEvent(event) end
	for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PLAYER_ENTERING_WORLD", "UNIT_NAME_UPDATE", "PLAYER_REGEN_DISABLED" }) do window:RegisterEvent(event) end
	window:SetScript("OnEvent", function(_, event, unit)
		if not POWER[event] and not STATE[event] then return Later() end
		local row = shown[unit]
		if not row or event == "UNIT_AURA" and InCombatLockdown() then return end
		K.Safe(POWER[event] and Amount or State, row, unit)
	end)
end
