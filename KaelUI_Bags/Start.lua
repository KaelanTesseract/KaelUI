-- The module's start, and when the window opens. The game decides that: its own bag windows go under a hidden frame and open
-- and close there as always; after each of its functions for it, ours does the same.
local _, B = ...
local K = KaelUI

local FUNCTIONS = { "OpenAllBags", "CloseAllBags", "ToggleAllBags", "OpenAllBagsMatchingContext", "OpenBackpack", "CloseBackpack",
	"ToggleBackpack", "ToggleBackpack_Combined", "OpenBag", "CloseBag", "ToggleBag" }
local theirs = {}

local function Follow()
	local open = IsAnyBagOpen()
	if open == B.window:IsShown() then return end
	B.window:SetShown(open)
	if open then B.Draw() end
end

-- (Only their Hide, which runs none of the game's code under a hidden frame.)
function B.Close()
	for _, frame in ipairs(theirs) do frame:Hide() end
	B.window:Hide()
end

local waiting = false
local function Later()
	if waiting or not (B.window:IsShown() or B.bank:IsShown() or B.AtBank()) then return end
	waiting = true
	C_Timer.After(0, function()
		waiting = false
		if B.AtBank() then K.Safe(B.SaveBank) end
		K.Safe(B.Draw)
	end)
end

-- Once more when the next new thing isn't new any more. (One timer at a time; an early one just sets the next.)
local timed = false
function B.DrawAfter(seconds)
	if timed then return end
	timed = true
	C_Timer.After(seconds + 0.1, function()
		timed = false
		Later()
	end)
end

-- While one of these is open, every stack is shown by itself: there one picks a certain one.
local TRADING = { [Enum.PlayerInteractionType.TradePartner] = true, [Enum.PlayerInteractionType.Merchant] = true,
	[Enum.PlayerInteractionType.MailInfo] = true, [Enum.PlayerInteractionType.Auctioneer] = true,
	[Enum.PlayerInteractionType.GuildBanker] = true }
B.trading = {}

function K:RedrawBags()
	if not B.window then return end
	B.Draw()
	B.RedrawBank()
end

function K:ResetBags()
	local db = self:GetDB("Bags")
	db.x, db.y = B.DEFAULTS.x, B.DEFAULTS.y
	self:RedrawBags()
end

B.DEFAULTS = { look = "shelf", view = "groups", columns = 10, size = 36, scale = 0.85, together = true, bank = true, fresh = 15, binds = true, dust = "one", keys = false, x = -16, y = 60 }

K:RegisterModule("Bags", {
	defaults = B.DEFAULTS,
	OnEnable = function()
		B.Create()
		local attic = CreateFrame("Frame")
		attic:Hide()
		theirs[1] = ContainerFrameCombinedBags
		local i = 1
		while _G["ContainerFrame" .. i] do
			theirs[#theirs + 1] = _G["ContainerFrame" .. i]
			i = i + 1
		end
		for _, frame in ipairs(theirs) do frame:SetParent(attic) end
		-- The bag bar's key button goes too: the keys are in our window, and it stayed behind as an empty frame.
		if KeyRingButton then K:AfterCombat(function() KeyRingButton:SetParent(attic) end) end
		for _, name in ipairs(FUNCTIONS) do
			if _G[name] then hooksecurefunc(name, function() K.Safe(Follow) end) end
		end

		local watch = CreateFrame("Frame")
		for _, event in ipairs({ "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "EQUIPMENT_SETS_CHANGED", "QUEST_ACCEPTED",
			"BAG_UPDATE_COOLDOWN", "PLAYER_MONEY", "PLAYER_ENTERING_WORLD",
			"PLAYERBANKSLOTS_CHANGED", "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED", "BANK_TABS_CHANGED",
			"PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }) do watch:RegisterEvent(event) end
		watch:SetScript("OnEvent", function(_, event, with, reload)
			if event == "PLAYER_ENTERING_WORLD" then
				if with or reload then C_Timer.After(2, function() K.Safe(B.ForgetNew) end) end -- (the bags are there by then)
				return
			end
			if event == "BAG_UPDATE_DELAYED" then K.Safe(B.NoteNew) end
			if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
				if not TRADING[with] then return end
				B.trading[with] = event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or nil
				Later()
			elseif event == "BAG_UPDATE_COOLDOWN" then
				if B.window:IsShown() then K.Safe(B.DrawCooldowns) end
			elseif event == "PLAYER_MONEY" then
				K.Safe(B.DrawMoney)
			else
				Later()
			end
		end)
	end,
	OnStyle = function() K:RedrawBags() end,
})
