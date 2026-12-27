-- Quality of Life: small helpers, a switch for each.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("QoL") then return end

local HELPERS = {
	{ head = "At vendors" },
	{ key = "sell", name = "Sell junk automatically", note = "Sells all grey items as soon as you open a vendor." },
	{ key = "repair", name = "Repair automatically", note = "Repairs everything at vendors who can." },
	{ head = "Quests" },
	{ key = "quests", name = "Take quests and hand them in", note = "Rewards you can choose from stay your choice. Hold Shift to pause it." },
	{ key = "best", name = "Mark the best paid reward", note = "Among a quest's rewards, the one a vendor pays most for." },
	{ key = "ownQuests", module = "Map", name = "In dungeons and raids only their quests", note = "Your other quests leave the list while you are inside and come back when you go out." },
	{ key = "films", name = "Skip films already seen", note = "Films and scenes one of your characters has seen before." },
	{ head = "With others" },
	{ key = "invites", name = "Accept invitations of friends", note = "Joins groups of friends and guild members. Others still have to ask." },
	{ key = "layerLeave", name = "Leave the group after a layer change", note = "Only the group you joined with the layer button at the map." },
	{ key = "raise", name = "Accept resurrections", note = "Not while the one who raises you is still fighting." },
	{ key = "duels", name = "Decline duels with strangers", note = "Friends and guild members may still ask." },
	{ head = "Gear and loot" },
	{ key = "wear", name = "Warn about worn gear", note = "A small note once something you wear is nearly broken. A click hides it." },
	{ key = "loot", name = "Loot faster", note = "With automatic looting, everything is taken at once." },
	{ head = "On the screen" },
	{ key = "errors", name = "Hide error texts in combat", note = "The red lines above, such as not being ready yet. Important ones stay." },
	{ key = "pictures", name = "Screenshot of great moments", note = "With each new level and each achievement." },
}
local ROW = 64

O.AddTab("qol", L["Quality of Life"], function(page)
	page.switches = {}
	local y = -44
	local function Helper(helper)
		local name = UI.Text(page, "body")
		name:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y)
		name:SetText(L[helper.name])
		local note = UI.Text(page, "note", "muted")
		note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y - 20)
		note:SetWidth(O.INNER - 50)
		note:SetText(L[helper.note])
		local switch = O.Switch(page, function()
			local db = K:GetDB(helper.module or "QoL")
			db[helper.key] = not db[helper.key]
			if helper.module and K.RedrawQuestList then K:RedrawQuestList() end
			if helper.key == "wear" then K:RedrawHelpers() end
			page.Refresh()
		end)
		switch:SetPoint("TOPRIGHT", page, "TOPRIGHT", -2, y - 4)
		page.switches[helper.key] = switch
		O.Mark(page, L[helper.name], y, L[helper.note])
		y = y - ROW
	end
	for _, helper in ipairs(HELPERS) do
		if helper.head then y = O.Heading(page, L[helper.head], y) else Helper(helper) end
	end
	function page.Refresh()
		for _, helper in ipairs(HELPERS) do
			if helper.key then page.switches[helper.key].Set(K:GetDB(helper.module or "QoL")[helper.key] and "on" or "off") end
		end
	end
end)
