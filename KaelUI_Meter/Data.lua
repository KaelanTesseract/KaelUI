-- Damage and healing. The game counts them itself; in a fight its numbers are secret: they may be shown, but not compared or
-- calculated with. So nothing here does more than hand them on (the game has sorted them already).
local _, M = ...
local K = KaelUI

local TYPES = { damage = "DamageDone", healing = "HealingDone" }

local function Session()
	return Enum.DamageMeterSessionType[K:GetDB("Meter").overall and "Overall" or "Current"]
end

-- The rows for M.List, and how long it took (nil: not known).
function M.Fight(kind)
	local session = C_DamageMeter.GetCombatSessionFromType(Session(), Enum.DamageMeterType[TYPES[kind]])
	local entries = {}
	for i, source in ipairs(session and session.combatSources or {}) do
		entries[i] = { name = source.name, class = source.classFilename, value = source.totalAmount, max = session.maxAmount,
			second = source.amountPerSecond, total = session.totalAmount, me = source.isLocalPlayer }
	end
	return entries
end

function M.Duration()
	local seconds = C_DamageMeter.GetSessionDurationSeconds(Session())
	if issecretvalue(seconds) or not seconds then return end
	return ("%d:%02d"):format(math.floor(seconds / 60), math.floor(seconds % 60))
end

function M.StartOver() C_DamageMeter.ResetAllCombatSessions() end
