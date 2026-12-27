-- The chat: text size, tabs, and when it fades out.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Chat") then return end

O.AddTab("chat", L["Chat"], function(page)
	local rows = O.Rows(page, -44)
	local function DB() return K:GetDB("Chat") end
	page.drops = rows.drops
	rows.Add(L["Text size of the chat"], { { text = L["Small"], value = 0.88 }, { text = L["Normal"], value = 1 }, { text = L["Large"], value = 1.18 },
		{ text = L["Very large"], value = 1.4 } }, DB, "scale", function() K:RefreshStyle() end)
	rows.Add(L["Fade out"], O.WHEN, DB, "fade")
	rows.Add(L["Still visible"], O.VISIBLE, DB, "alpha")
	rows.Add(L["Fade after"], O.After(), DB, "delay")
	local whisper = { { text = L["No"], value = 0 } }
	for _, seconds in ipairs({ 5, 10, 20, 60 }) do whisper[#whisper + 1] = { text = L["For %d s"]:format(seconds), value = seconds } end
	rows.Add(L["Show at a whisper"], whisper, DB, "whisper")
	page.tabs = UI.Button(page, L["Chat windows into tabs + reload"], function() K:ArrangeChat() end)
	page.tabs:SetWidth(O.INNER)
	page.tabs:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	page.Refresh = rows.Refresh
end)
