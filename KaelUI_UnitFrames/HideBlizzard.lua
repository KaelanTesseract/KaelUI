-- Puts Blizzard's player, target and pet displays, the player's cast bar and the breath bar away. Not in combat; back at /reload.
local _, UF = ...

function UF.HideBlizzard()
	local attic = CreateFrame("Frame")
	attic:Hide()
	local away = { PlayerFrame, TargetFrame, PetFrame, PlayerCastingBarFrame }
	if UF.timerPlace and MirrorTimerContainer then away[#away + 1] = MirrorTimerContainer end
	for _, frame in ipairs(away) do
		frame:UnregisterAllEvents()
		frame:SetParent(attic)
	end
end
