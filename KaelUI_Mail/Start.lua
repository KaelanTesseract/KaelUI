-- The module's start. The game still runs the mailbox: its own window stays open, unseen, and closing it ends the visit.
local _, M = ...
local K = KaelUI

local X, Y = 60, -150

local function AtMailbox() return MailFrame:IsShown() end

local function Close()
	if AtMailbox() then C_PlayerInteractionManager.ClearInteraction(Enum.PlayerInteractionType.MailInfo) else M.window:Hide() end
end

local function Follow()
	local at, ours = AtMailbox(), K:GetDB("Mail").on
	K.UI.Unseen(MailFrame, ours)
	if at and ours then
		if M.window:IsShown() then return M.Draw() end
		M.page, M.open, M.offset, M.filter = "inbox", nil, 0, "all"
		M.window.search:SetText("")
		M.window:Show()
		M.Draw()
	elseif M.window:IsShown() then
		M.StopCollecting()
		M.LeaveSend()
		M.window:Hide()
		M.Space(false)
	end
end

local on = {
	MAIL_INBOX_UPDATE = function() M.Draw() end,
	MAIL_SEND_INFO_UPDATE = function() M.Draw() end,
	MAIL_SUCCESS = function() M.Draw() end,
	MAIL_SEND_SUCCESS = function() M.Sent() end,
	MAIL_FAILED = function() M.SetSending(false) end,
	MAIL_LOCK_SEND_ITEMS = function() M.SetSending(true) end, -- (the game asks: this can't be given back to the vendor afterwards)
	MAIL_UNLOCK_SEND_ITEMS = function() M.SetSending(false) end,
	PLAYER_REGEN_DISABLED = function() M.Space(false) end,
	PLAYER_REGEN_ENABLED = function() M.Space(true) end,
	PLAYER_MONEY = function() M.Draw() end,
}

function K:RedrawMail() K.Safe(Follow) end
function K:ResetMail()
	local db = K:GetDB("Mail")
	db.x, db.y = X, Y
	K:RedrawMail()
end

K:RegisterModule("Mail", {
	defaults = { on = true, look = "split", edge = "left", scale = 0.9, x = X, y = Y },
	OnEnable = function()
		M.Create(Close)
		M.StartBook()
		MailFrame:HookScript("OnShow", function() K.Safe(Follow) end)
		MailFrame:HookScript("OnHide", function() K.Safe(Follow) end)
		local watch = CreateFrame("Frame")
		for event in pairs(on) do watch:RegisterEvent(event) end
		watch:SetScript("OnEvent", function(_, event)
			if M.window:IsShown() then K.Safe(on[event]) end
		end)
	end,
	OnStyle = function() M.Draw() end,
})
