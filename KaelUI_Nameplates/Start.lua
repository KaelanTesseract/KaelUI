-- The module's start: when plates come, go and change.
local _, N = ...
local K = KaelUI

local function All(part) for _, plate in pairs(N.plates) do N.Draw(plate, part) end end

local on = {
	NAME_PLATE_UNIT_ADDED = function(unit)
		N.Add(unit)
		N.FindTarget()
	end,
	NAME_PLATE_UNIT_REMOVED = function(unit) N.Remove(unit) end,
	PLAYER_TARGET_CHANGED = function() N.FindTarget() end,
	RAID_TARGET_UPDATE = function() All("Mark") end,
	PLAYER_LEVEL_CHANGED = function() All("Identity") end,
	-- What we are to the group decides what red means.
	GROUP_ROSTER_UPDATE = function() All("Line") end,
	PLAYER_ROLES_ASSIGNED = function() All("Line") end,
}

function K:RedrawNameplates()
	All("All")
	N.DrawExtras()
end

K:RegisterModule("Nameplates", {
	defaults = { size = 1, line = 2, length = 1, -- (line: its height; the target's is one more)
		 color = "attitude", effects = true, castbar = true, friendColor = "class", friendOwn = "7FCCFF" },
	OnEnable = function()
		local watch = CreateFrame("Frame")
		for event in pairs(on) do watch:RegisterEvent(event) end
		watch:SetScript("OnEvent", function(_, event, unit) K.Safe(on[event], unit) end)
		-- After /reload some are there already.
		for _, base in ipairs(C_NamePlate.GetNamePlates()) do
			local unit = base.unitToken
			if unit then K.Safe(N.Add, unit) end
		end
		N.FindTarget()
	end,
	OnStyle = function() K:RedrawNameplates() end,
})
