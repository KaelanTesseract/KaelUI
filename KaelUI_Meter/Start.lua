-- The module's start, and when the window draws again: at most four times a second, and only when something changed.
local _, M = ...
local K = KaelUI

local PAUSE, SECOND = 0.25, 1

local dirty, since, clock = false, 0, 0

local function Update(_, elapsed)
	since, clock = since + elapsed, clock + elapsed
	if since < PAUSE or not dirty and not (M.fighting and clock >= SECOND) then return end -- (in a fight the time runs on)
	dirty, since, clock = false, 0, 0
	K.Safe(M.Draw)
end

function K:RedrawMeter() if M.panel then M.Draw() end end

K:RegisterModule("Meter", {
	defaults = { view = "side", ground = "haze", show = "always", rows = 5, kind = "damage", overall = false },
	OnEnable = function()
		M.fighting = InCombatLockdown()
		M.Create()
		local watch = CreateFrame("Frame")
		for _, event in ipairs({ "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED", "DAMAGE_METER_RESET",
			"UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED",
			"PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "EDIT_MODE_LAYOUTS_UPDATED" }) do watch:RegisterEvent(event) end
		watch:SetScript("OnEvent", function(_, event)
			if event == "PLAYER_REGEN_DISABLED" then M.fighting = true elseif event == "PLAYER_REGEN_ENABLED" then M.fighting = false end
			dirty = true
		end)
		watch:SetScript("OnUpdate", Update)
		M.watch = watch
	end,
	OnStyle = function() if M.panel then M.Paint() end end,
})
