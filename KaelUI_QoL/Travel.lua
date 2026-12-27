-- Films seen before are skipped.
local _, Q = ...
local K = KaelUI

-- ---- films --------------------------------------------------------------------------------------------------------
-- A film has a number. A scene played in the world has none: it is known by where it begins.
local function Seen(key)
	local seen = K:GetShared("Films")
	local before = seen[key]
	seen[key] = true
	return before
end

local function Place()
	local map = C_Map.GetBestMapForUnit("player")
	local spot = map and C_Map.GetPlayerMapPosition(map, "player")
	local x, y = 0, 0
	if spot then x, y = spot:GetXY() end
	return ("%d %s %d %d"):format(map or 0, GetSubZoneText() or "", math.floor((x or 0) * 50 + 0.5), math.floor((y or 0) * 50 + 0.5))
end

-- (They are remembered with the switch off, too: so it knows them once it is on.)
Q.On("PLAY_MOVIE", nil, function(id)
	if not Seen("film " .. id) or not Q.DB().films then return end
	C_Timer.After(0, function() if MovieFrame:IsShown() and not InCombatLockdown() then MovieFrame.CloseDialog.Buttons.ConfirmButton:Click() end end)
end)
Q.On("CINEMATIC_START", nil, function(real)
	local scene = not real and IsInCinematicScene() and CanCancelScene()
	if not real and not scene then return end -- (a ride: getting out would end it)
	if not Seen(Place()) or not Q.DB().films then return end
	C_Timer.After(0, function() if real then StopCinematic() elseif CanCancelScene() then CancelScene() end end)
end)
