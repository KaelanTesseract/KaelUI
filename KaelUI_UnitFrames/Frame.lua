-- One unit's display: a secure button with its texts and bars, redrawn part by part when something changed.
-- Health and much else are secret: they're only handed on to bars and texts, never compared or calculated with.
local _, UF = ...
local K = KaelUI
local L, Style = K.L, K.Style

UF.frames = {}
local percentCurve, healthCurve
local POWER_COLORS = { MANA = "mana", RAGE = "bad", ENERGY = "warn", FOCUS = "warn" }

local function DB(unit) return K:GetDB("UnitFrames").units[unit] end
UF.DB = DB
-- Every display follows the common size, and its own on top.
function UF.Scale(unit) return K:GetDB("UnitFrames").scale * DB(unit).size end

-- ---- redrawing ------------------------------------------------------------------------------------------------
local parts = {} -- "health", "power", "identity", "status" -> function(frame)
local waiting, scheduled = {}, false

local function Flush()
	scheduled = false
	local list = waiting
	waiting = {}
	for frame, dirty in pairs(list) do
		if UnitExists(frame.unit) then
			for part in pairs(dirty) do K.Safe(parts[part], frame) end
		end
	end
end

-- Several changes within one frame of the game are drawn once.
function UF.MarkDirty(frame, part)
	waiting[frame] = waiting[frame] or {}
	waiting[frame][part] = true
	if not scheduled then
		scheduled = true
		C_Timer.After(0, Flush)
	end
end

function UF.MarkAll(frame)
	for part in pairs(parts) do UF.MarkDirty(frame, part) end
end

function parts.health(frame)
	local unit = frame.unit
	frame.health:SetMinMaxValues(0, UnitHealthMax(unit))
	frame.health:SetValue(UnitHealth(unit))
	local color = UnitHealthPercent(unit, true, healthCurve)
	frame.health:SetStatusBarColor(color:GetRGB())
	if frame.small then return end
	frame.value:SetTextColor(color:GetRGB())
	local text = DB(unit).text
	local gone = UnitIsDeadOrGhost(unit) or not UnitIsConnected(unit)
	frame.PlacePercent(gone)
	if gone then
		frame.value:SetText("")
		frame.percent:SetText(UnitIsConnected(unit) and L["Dead"] or L["Offline"])
	elseif text == "percent" then
		frame.value:SetFormattedText("%.0f", UnitHealthPercent(unit, true, percentCurve))
		frame.percent:SetText("%")
	else
		frame.value:SetFormattedText("%d", UnitHealth(unit))
		if text == "number" then
			frame.percent:SetText("")
		else
			frame.percent:SetFormattedText("%.0f %%", UnitHealthPercent(unit, true, percentCurve))
		end
	end
end

function parts.power(frame)
	if frame.small then return end
	local unit = frame.unit
	local most = UnitPowerMax(unit)
	local none = not issecretvalue(most) and most == 0
	frame.power:SetShown(not none)
	frame.powerValue:SetShown(not none)
	frame.powerPercent:SetShown(not none)
	if none then return end
	local _, kind = UnitPowerType(unit)
	local color = POWER_COLORS[kind] or "muted"
	frame.power:SetStatusBarColor(Style.Color(color))
	frame.powerValue:SetTextColor(Style.Color(color))
	frame.powerPercent:SetTextColor(Style.Color(color))
	frame.power:SetMinMaxValues(0, most)
	frame.power:SetValue(UnitPower(unit))
	frame.powerValue:SetFormattedText("%d", UnitPower(unit))
	frame.powerPercent:SetFormattedText("%.0f %%", UnitPowerPercent(unit, nil, false, percentCurve))
end

-- The name's colour: class for players, else how the unit feels about you.
local function NameColor(unit)
	if UnitIsTapDenied(unit) then return Style.Color("muted") end
	if UnitIsPlayer(unit) then
		local _, class = UnitClass(unit)
		if not issecretvalue(class) and RAID_CLASS_COLORS[class] then
			local color = RAID_CLASS_COLORS[class]
			return color.r, color.g, color.b
		end
	end
	local reaction = UnitReaction(unit, "player")
	if reaction and reaction <= 3 then return Style.Color("bad") end
	if reaction == 4 then return Style.Color("warn") end
	return Style.Color("ink")
end

local RANKS = { elite = "Elite", rareelite = "Rare elite", rare = "Rare", worldboss = "Boss" }

function parts.identity(frame)
	local unit = frame.unit
	local name, surname = UnitName(unit)
	if type(surname) == "nil" or issecretvalue(surname) or surname == "" or frame.small then
		frame.name:SetText(name)
	else
		frame.name:SetFormattedText("%s %s", name, surname)
	end
	frame.name:SetTextColor(NameColor(unit))
	if frame.small then return end
	local level = UnitLevel(unit)
	local text = level > 0 and tostring(level) or "??"
	local rank = RANKS[UnitClassification(unit)]
	frame.level:SetText(rank and (text .. " " .. L[rank]) or text)
	local r, g, b = K.UI.LevelColor(unit)
	if not r then r, g, b = Style.Color(rank and "warn" or "muted") end
	frame.level:SetTextColor(r, g, b)
end

function parts.status(frame)
	if frame.small then return end
	local unit = frame.unit
	local index = GetRaidTargetIndex(unit)
	local marked = type(index) ~= "nil"
	if marked then frame.mark:SetSpriteSheetCell(index, 4, 4) end
	frame.mark:SetShown(marked)
	local leader = UnitIsGroupLeader(unit)
	frame.leader:SetShown(not issecretvalue(leader) and leader and true or false)
	if unit == "player" then
		local fighting = UnitAffectingCombat("player")
		-- Swords in a fight, a moon while resting. (On the highest level rest brings nothing.)
		local resting = not fighting and IsResting() and UnitLevel("player") < GetMaxPlayerLevel()
		frame.fight:SetShown(fighting)
		frame.rest:SetShown(resting)
	end
end

-- ---- building -------------------------------------------------------------------------------------------------
local WIDTH = { player = 310, target = 310, targettarget = 140, pet = 140 }
local HEIGHT = { player = 114, target = 114, targettarget = 24, pet = 24 }

local function Text(frame, sizeKey, side, y)
	local text = Style.Font(frame:CreateFontString(nil, "OVERLAY"), sizeKey)
	text:SetPoint("TOP" .. side, frame, "TOP" .. side, 0, y)
	text:SetJustifyH(side)
	text:SetWordWrap(false)
	return text
end

local function Icon(frame, texture)
	local icon = frame:CreateTexture(nil, "OVERLAY")
	icon:SetSize(18, 18)
	icon:SetTexture(texture)
	icon:Hide()
	return icon
end

local function Bar(frame, heightKey, y, mirrored)
	local bar = Style.Bar(frame, heightKey)
	bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, y)
	bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, y)
	bar:SetReverseFill(mirrored == true) -- (nil is refused)
	return bar
end

-- Not in combat. mirrored: the right-hand side's display, aligned to the right.
function UF.Create(unit, mirrored)
	local frame = CreateFrame("Button", "KaelUI_" .. unit, UIParent, "SecureUnitButtonTemplate")
	frame.unit, frame.small = unit, HEIGHT[unit] < 50
	frame:SetSize(WIDTH[unit], HEIGHT[unit])
	frame:RegisterForClicks("AnyUp")
	frame:SetAttribute("unit", unit)
	frame:SetAttribute("*type1", "target")
	frame:SetAttribute("*type2", "togglemenu")

	local near, far = mirrored and "RIGHT" or "LEFT", mirrored and "LEFT" or "RIGHT"
	if frame.small then
		frame.name = Text(frame, "small", near, 0)
		frame.name:SetWidth(WIDTH[unit])
		frame.health = Bar(frame, "thin", -20, mirrored)
	else
		frame.name = Text(frame, "name", near, 0)
		frame.name:SetWidth(200)
		frame.level = Text(frame, "name", far, 0)
		frame.value = Text(frame, "number", near, -18)
		frame.percent = Style.Font(frame:CreateFontString(nil, "OVERLAY"), "percent")
		-- Beside the number; a word instead of a number stands in its place (an empty number has no height to stand beside).
		local alone
		function frame.PlacePercent(word)
			word = word and true or false
			if alone == word then return end
			alone = word
			frame.percent:ClearAllPoints()
			if word then
				frame.percent:SetPoint("TOP" .. near, frame, "TOP" .. near, 0, -42)
			else
				frame.percent:SetPoint("BOTTOM" .. near, frame.value, "BOTTOM" .. far, mirrored and -10 or 10, 8)
			end
		end
		frame.PlacePercent(false)
		frame.health = Bar(frame, "bar", -78, mirrored)
		frame.power = Bar(frame, "thin", -90, mirrored)
		frame.powerValue = Text(frame, "small", near, -97)
		frame.powerPercent = Text(frame, "small", far, -97)
		frame.mark = Icon(frame, "Interface\\TargetingFrame\\UI-RaidTargetingIcons")
		frame.leader = Icon(frame, "Interface\\GroupFrame\\UI-Group-LeaderIcon")
		frame.mark:SetPoint("TOP" .. far, frame, "TOP" .. far, 0, -24)
		frame.leader:SetPoint("TOP" .. far, frame, "TOP" .. far, mirrored and 22 or -22, -24)
		if unit == "player" then
			for key, shape in pairs({ fight = "state_fight", rest = "state_rest" }) do
				local sign = K.UI.Shape(frame, "OVERLAY", shape)
				sign:SetSize(20, 20)
				sign:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -43, -23)
				sign:Hide()
				K.UI.OnStyle(function() K.UI.Paint(sign, key == "fight" and "bad" or "muted") end)
				frame[key] = sign
			end
		end
	end
	UF.frames[unit] = frame
	return frame
end

function UF.RefreshCurves()
	healthCurve = Style.HealthCurve()
	if not percentCurve then
		percentCurve = C_CurveUtil.CreateCurve()
		percentCurve:AddPoint(0, 0)
		percentCurve:AddPoint(1, 100)
	end
end
