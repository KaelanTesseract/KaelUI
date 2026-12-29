-- What the colours say. The line: red attacks on sight, yellow is neutral, green friendly. Or, as a choice, the threat: red
-- attacks us, orange soon will (the other way round for tanks), light fights someone else or nobody.
-- The name: class for players, green for friends, yellow for the neutral. Friendly players also in a colour of one's choice.
local _, N = ...
local K = KaelUI
local Style = K.Style

local function Known(value) return not issecretvalue(value) end

function N.IsFriend(unit) return not UnitCanAttack("player", unit) end

local function ClassColor(unit)
	if not UnitIsPlayer(unit) then return end
	local _, class = UnitClass(unit)
	local color = Known(class) and RAID_CLASS_COLORS[class]
	if color then return color.r, color.g, color.b end
end

-- "class", "green", "white", or "own": the colour in friendOwn, as "RRGGBB".
local function FriendColor()
	local db = K:GetDB("Nameplates")
	if db.friendColor == "green" then return Style.Color("rep") end
	if db.friendColor == "white" then return 1, 1, 1 end
	if db.friendColor == "own" then
		local r, g, b = db.friendOwn:match("^(%x%x)(%x%x)(%x%x)$")
		if r then return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 end
	end
end

function N.NameColor(unit)
	if UnitIsTapDenied(unit) then return Style.Color("muted") end
	local r, g, b
	if UnitIsPlayer(unit) and N.IsFriend(unit) then r, g, b = FriendColor() end
	if not r then r, g, b = ClassColor(unit) end
	if r then return r, g, b end
	if N.IsFriend(unit) then return Style.Color("rep") end
	return Style.Color(UnitReaction(unit, "player") == 4 and "neutral" or "ink")
end

-- 1 to 3 attack on sight, 4 only when attacked, from 5 on friendly.
local function AttitudeKey(unit)
	local reaction = UnitReaction(unit, "player") or 1
	return reaction <= 3 and "bad" or reaction == 4 and "neutral" or "rep"
end

local function ThreatKey(unit)
	local threat = UnitThreatSituation("player", unit)
	-- Against bosses it's secret: then nothing is claimed.
	if not Known(threat) or threat == nil then return "highlight" end
	local role = UnitGroupRolesAssigned("player")
	if Known(role) and role == "TANK" and IsInGroup() then
		return threat == 3 and "highlight" or threat == 0 and "bad" or "warn"
	end
	return threat >= 2 and "bad" or threat == 1 and "warn" or "highlight"
end

function N.LineColor(unit)
	if UnitIsTapDenied(unit) then return Style.Color("muted") end
	return Style.Color(K:GetDB("Nameplates").color == "threat" and ThreatKey(unit) or AttitudeKey(unit))
end
