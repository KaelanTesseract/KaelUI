local _, M = ...
local K = KaelUI

local waiting = false -- (for the addons' buttons)

local function Paint()
	M.PaintMap()
	M.DrawState()
	M.DrawGold()
	M.DrawFriends()
	M.PaintQuests()
	M.PaintButtons()
	M.PaintQueue()
end

K:RegisterModule("Map", {
	defaults = { ownQuests = true, mounts = true, pets = true, toys = true, books = true, layer = true, fish = true, fold = true },
	OnEnable = function()
		M.CreateMap()
		M.CreateState()
		M.CreateGold()
		M.CreateFriends()
		M.CreateQuests()
		M.CreateDungeon()
		M.CreateButtons()
		M.CreateQueue()
		local watch = CreateFrame("Frame")
		watch:RegisterEvent("PLAYER_ENTERING_WORLD") -- (the clock may come late)
		watch:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
		watch:RegisterEvent("ADDON_LOADED") -- (it may bring a button)
		watch:SetScript("OnEvent", function(_, event)
			if event ~= "ADDON_LOADED" then C_Timer.After(0, Paint) end
			if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(1.5, M.WakeMap) end
			if waiting then return end
			waiting = true
			C_Timer.After(2, function()
				waiting = false
				M.CollectButtons()
			end)
		end)
		M.watch = watch
	end,
	OnStyle = function() if M.watch then Paint() end end,
})
