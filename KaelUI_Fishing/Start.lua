-- The module, its command and what the settings call.
local _, F = ...
local K = KaelUI

K:RegisterModule("Fishing", {
	defaults = { key = "SPACE", auto = true, lure = "click", sound = true, loot = true, quiet = 0, size = 1, spots = true, share = false },
	OnEnable = function()
		F.CreateBar()
		F.CreateMode()
		F.PlaceCast()
		F.CreateSigns()
		F.CreateShare()
		-- New prices while the guide is open.
		local prices = CreateFrame("Frame")
		prices:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
		prices:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
		prices:SetScript("OnEvent", function() F.Changed() end)
		F.ready = true
	end,
})

-- Something was changed in the settings.
function K:RedrawFishing()
	if not F.ready then return end
	F.SetSharing()
	F.SpotsChanged()
	if F.on then
		F.ResetGame()
		F.SetGame()
		F.Update()
	end
	K:NudgePosition("fishing", 0, 0)
end

-- The button at the map: left the guide, right the mode.
function K:PickFish(_, which)
	if which == "RightButton" then K:ToggleFishing() else K:ToggleFishGuide() end
end

K:RegisterCommand("fish", "Start or stop fishing", function(rest)
	if rest == "guide" then K:ToggleFishGuide() else K:ToggleFishing() end
end)
