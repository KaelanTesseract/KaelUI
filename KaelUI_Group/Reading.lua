-- What the game tells about each player. Much of it is secret: it's only handed on to bars, texts and transparency.
local _, GR = ...
local K = KaelUI
local L, Style = K.L, K.Style

local units = {} -- unit -> cell
local dirty, waiting = {}, false
local calculator, percents, colors
local parts = {}
local Mark

function GR.RefreshCurves()
	percents = percents or C_CurveUtil.CreateCurve()
	percents:ClearPoints()
	percents:AddPoint(0, 0)
	percents:AddPoint(1, 100)
	-- The number turns red when it gets dangerous, and isn't there while nothing is missing.
	colors = C_CurveUtil.CreateColorCurve()
	colors:SetType(Enum.LuaCurveType.Step)
	for _, step in ipairs({ { 0, "bad", 1 }, { 0.5, "ink", 1 }, { 1, "ink", 0 } }) do
		local r, g, b = Style.Color(step[2])
		colors:AddPoint(step[1], CreateColor(r, g, b, step[3]))
	end
	calculator = calculator or CreateUnitHealPredictionCalculator()
end

local MANA = 0 -- (Enum.PowerType.Mana)
local WITHOUT = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true } -- (asked only when the game keeps the amount secret)
local function Known(value) return value ~= nil and not issecretvalue(value) end

-- Being brought back. The game tells of it only while the spell is cast. Whether it was finished then shows in somebody of the
-- group having cast such a spell just now: after that the dead one has a minute to say yes. In a raid that cast often isn't told
-- (too far away, or secret): a sign that stayed as long as the spell takes, ten seconds, counts as finished too.
local JUST, LONG, OFFER = 1.2, 8.8, 60 -- (a change may be noticed up to a second late)
local ended, revived = -JUST, -JUST -- (when the game last took back such a sign; when somebody finished such a spell)
local revives
local function Offered(cell)
	cell.offered = GetTime()
	Mark(cell, "health")
	C_Timer.After(OFFER, function() Mark(cell, "health") end)
end

local function Coming(unit)
	local now = UnitHasIncomingResurrection(unit)
	return Known(now) and now or false
end

-- Asked anew each time a dead one is drawn: the event may name him by another unit ("party2" for "raid7"), or not come at all.
local function Rez(cell, unit)
	local now, time = Coming(unit), GetTime()
	if now and not cell.coming then cell.since = time end
	if cell.coming and not now then
		cell.ended, ended = time, time
		if time - revived < JUST or time - (cell.since or time) >= LONG then Offered(cell) end
	end
	cell.coming = now
end

local function Casted(spell)
	local now, any = GetTime(), false
	for _, cell in pairs(units) do if cell.coming then any = true break end end
	if not any and now - ended >= JUST or not Known(spell) then return end
	local name = C_Spell.GetSpellName(spell)
	revives = revives or GR.Revives()
	if not Known(name) or not revives[name] then return end
	revived = now
	for _, cell in pairs(units) do if cell.ended and now - cell.ended < JUST and not cell.coming then Offered(cell) end end
end

local function Forget(cell) cell.coming, cell.offered, cell.ended, cell.since = false, nil, nil, nil end
-- (perhaps somebody else stands behind the unit now)
local function Meet(cell, unit)
	local who = unit and UnitGUID(unit)
	who = Known(who) and who or nil
	if not who or who ~= cell.who then Forget(cell) end
	cell.who = who
	if unit then Rez(cell, unit) end
end

-- A summon that waits for a yes, was taken or turned down. (The ritual itself the game doesn't tell of.)
local function Summon(unit)
	local there = C_IncomingSummon.HasIncomingSummon(unit)
	if not Known(there) or not there then return end
	local status, kinds = C_IncomingSummon.IncomingSummonStatus(unit), Enum.SummonStatus
	if not Known(status) then return end
	return status == kinds.Pending and "pending" or status == kinds.Accepted and "accepted" or status == kinds.Declined and "declined" or nil
end

-- (eating and drinking: Meals.lua)
function parts.meal(cell, unit)
	if cell.pet then return end
	local now = GR.Meal(unit)
	if now == cell.meals then return end
	cell.meals = now
	parts.health(cell, unit)
end

function parts.health(cell, unit)
	local most = UnitHealthMax(unit)
	cell.health:SetMinMaxValues(0, most)
	cell.heal:SetMinMaxValues(0, most)
	local connected, dead = UnitIsConnected(unit), UnitIsDeadOrGhost(unit)
	local gone = not cell.pet and Known(connected) and not connected
	cell.dead = not gone and Known(dead) and dead or false
	local ghost = cell.dead and UnitIsGhost(unit) -- (has let the spirit go)
	ghost = Known(ghost) and ghost
	local text = gone and L["Offline"] or ghost and L["Ghost"] or cell.dead and L["Dead"]
	cell.health:SetValue(text and 0 or UnitHealth(unit))
	if not text then Forget(cell) elseif cell.dead then Rez(cell, unit) end -- (alive, or perhaps being brought back)
	if cell.offered and GetTime() - cell.offered >= OFFER then cell.offered = nil end
	if text then
		cell.heal:SetValue(0)
		cell.value:SetText(text)
		cell.value:SetTextColor(Style.Color(ghost and "air" or "muted"))
		GR.ShowRez(cell, cell.dead and (cell.coming and "coming" or cell.offered and "offered") or nil)
		GR.ShowSummon(cell, Summon(unit), true)
		GR.ShowMeal(cell)
		return
	end
	GR.ShowRez(cell)
	UnitGetDetailedHealPrediction(unit, "player", calculator)
	cell.heal:SetValue((calculator:GetIncomingHeals()))
	cell.value:SetFormattedText("%.0f", UnitHealthPercent(unit, true, percents))
	cell.value:SetTextColor(UnitHealthPercent(unit, true, colors):GetRGBA())
	GR.ShowSummon(cell, Summon(unit), InCombatLockdown()) -- (in a fight the health stays to be read)
	GR.ShowMeal(cell, cell.meals)
end

-- "partypet2" belongs to "party2".
local function Master(unit) return unit == "pet" and "player" or (unit:gsub("pet", "")) end

function parts.identity(cell, unit)
	cell.name:SetText((UnitName(unit)))
	local _, class = UnitClass(cell.pet and Master(unit) or unit) -- (a pet in its master's colour)
	GR.PaintClass(cell, Known(class) and class or nil)
end

function parts.status(cell, unit)
	local mark = GetRaidTargetIndex(unit)
	cell.mark:SetShown(type(mark) ~= "nil")
	if type(mark) ~= "nil" then cell.mark:SetSpriteSheetCell(mark, 4, 4) end
	local threat = UnitThreatSituation(unit)
	cell.threat:SetShown(Known(threat) and threat >= 2)
	local same = UnitIsUnit(unit, "target")
	for _, line in ipairs(cell.target) do
		if cell.look == "lines" and line ~= cell.target[2] or type(same) == "nil" then line:SetAlpha(0) else line:SetAlphaFromBoolean(same, 1, 0) end
	end
end

function parts.range(cell, unit)
	local me = UnitIsUnit(unit, "player")
	if Known(me) and me then return cell.body:SetAlpha(1) end
	local near, checked = UnitInRange(unit)
	cell.body:SetAlpha(C_CurveUtil.EvaluateColorValueFromBoolean(checked, C_CurveUtil.EvaluateColorValueFromBoolean(near, 1, 0.4), 1))
end

-- A druid's mana too while a bear or a cat.
function parts.mana(cell, unit)
	local wanted = GR.ManaWanted(cell)
	local most
	local on = wanted == "all" or wanted == "healer" and cell.role == "HEALER"
	if on then
		most = UnitPowerMax(unit, MANA)
		if Known(most) then on = most > 0 else on = cell.class ~= nil and not WITHOUT[cell.class] end
	end
	GR.ShowMana(cell, on)
	if not on then return end
	cell.mana:SetMinMaxValues(0, most)
	cell.mana:SetValue(UnitPower(unit, MANA))
end

-- The role taken in the group window; in a raid also who was named main tank.
function parts.role(cell, unit)
	if cell.pet then return GR.ShowRole(cell, "") end
	local role = UnitGroupRolesAssigned(unit)
	if not Known(role) then role = "" end
	if role ~= "TANK" and role ~= "HEALER" then
		local tank = GetPartyAssignment("MAINTANK", unit)
		if Known(tank) and tank then role = "TANK" end
	end
	GR.ShowRole(cell, role)
	parts.mana(cell, unit) -- (perhaps only the healers' is wanted)
end

local CHECKS = { ready = "Interface\\RaidFrame\\ReadyCheck-Ready", notready = "Interface\\RaidFrame\\ReadyCheck-NotReady", waiting = "Interface\\RaidFrame\\ReadyCheck-Waiting" }
function parts.check(cell, unit)
	local picture = GR.checking and CHECKS[GetReadyCheckStatus(unit) or ""]
	cell.check:SetShown(picture ~= nil and picture ~= false)
	if picture then cell.check:SetTexture(picture) end
end

local function Flush()
	waiting = false
	local list = dirty
	dirty = {}
	for cell, which in pairs(list) do
		if cell.unit and UnitExists(cell.unit) then
			for part in pairs(which) do K.Safe(parts[part], cell, cell.unit) end
		end
	end
end

function Mark(cell, part)
	dirty[cell] = dirty[cell] or {}
	dirty[cell][part] = true
	if not waiting then
		waiting = true
		C_Timer.After(0, Flush)
	end
end

local function MarkEach(part)
	for _, cell in pairs(units) do Mark(cell, part) end
end

function GR.Redraw(cell)
	for part in pairs(parts) do Mark(cell, part) end
end

function GR.Follow(cell, unit)
	if cell.unit and units[cell.unit] == cell then units[cell.unit] = nil end
	cell.unit = unit
	Meet(cell, unit)
	-- Whom a change of range is about is secret. A listener for just this player knows it without being told.
	cell.nearby = cell.nearby or CreateFrame("Frame")
	cell.nearby:SetScript("OnEvent", function() Mark(cell, "range") end)
	cell.nearby:UnregisterAllEvents()
	if unit then
		cell.nearby:RegisterUnitEvent("UNIT_IN_RANGE_UPDATE", unit)
		units[unit] = cell
		GR.Redraw(cell)
	end
	GR.ShowEffects(cell, unit)
end

local OWN = { UNIT_HEALTH = "health", UNIT_MAXHEALTH = "health", UNIT_CONNECTION = "health", UNIT_HEAL_PREDICTION = "health", UNIT_FLAGS = "health",
	UNIT_NAME_UPDATE = "identity", UNIT_THREAT_SITUATION_UPDATE = "status", UNIT_POWER_UPDATE = "mana", UNIT_MAXPOWER = "mana", UNIT_DISPLAYPOWER = "mana" }
local ALL = { PLAYER_TARGET_CHANGED = "status", RAID_TARGET_UPDATE = "status", PLAYER_ROLES_ASSIGNED = "role", READY_CHECK = "check", READY_CHECK_CONFIRM = "check", READY_CHECK_FINISHED = "check" }

function GR.Watch()
	local events = CreateFrame("Frame")
	for event in pairs(OWN) do events:RegisterEvent(event) end
	for event in pairs(ALL) do events:RegisterEvent(event) end
	C_Timer.NewTicker(1, function()
		MarkEach("range") -- (should the game leave out a change: nobody stays pale for long)
		for _, cell in pairs(units) do if cell.dead then Mark(cell, "health") end end -- (no event tells for certain that a spirit was let go)
	end)
	events:RegisterEvent("INCOMING_RESURRECT_CHANGED")
	events:RegisterEvent("INCOMING_SUMMON_CHANGED")
	events:RegisterEvent("UNIT_PET")
	events:RegisterEvent("UNIT_AURA")
	events:RegisterEvent("PLAYER_REGEN_DISABLED")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
	events:RegisterEvent("GROUP_ROSTER_UPDATE")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:SetScript("OnEvent", function(_, event, unit, _, spell)
		if event == "UNIT_SPELLCAST_SUCCEEDED" then
			K.Safe(Casted, spell)
		elseif event == "INCOMING_RESURRECT_CHANGED" then
			MarkEach("health")
		elseif event == "UNIT_PET" then -- (another one behind the same unit)
			for one, cell in pairs(units) do
				if cell.pet and Master(one) == unit then
					Meet(cell, one)
					GR.Redraw(cell)
				end
			end
		elseif event == "UNIT_AURA" then
			local cell = units[unit]
			if cell and not InCombatLockdown() then Mark(cell, "meal") end
		elseif event == "INCOMING_SUMMON_CHANGED" then
			local cell = units[unit]
			if cell then Mark(cell, "health") else MarkEach("health") end
		elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
			for _, cell in pairs(units) do
				if cell.summon:IsShown() then Mark(cell, "health") end
				Mark(cell, "meal")
			end
		elseif OWN[event] then
			local cell = units[unit]
			if cell then Mark(cell, OWN[event]) end
		elseif ALL[event] then
			if event == "READY_CHECK" then GR.checking, GR.round = true, (GR.round or 0) + 1 end
			if event == "READY_CHECK_FINISHED" then -- (the answers stay up a little)
				local round = GR.round
				C_Timer.After(5, function()
					if GR.round ~= round then return end -- (the next one is on already)
					GR.checking = false
					MarkEach("check")
				end)
			end
			MarkEach(ALL[event])
		else -- (somebody else may now stand behind the same unit)
			for one, cell in pairs(units) do
				Meet(cell, one)
				GR.Redraw(cell)
				for _, box in pairs(cell.effects or {}) do box:UpdateAllAuras() end
			end
		end
	end)
end
