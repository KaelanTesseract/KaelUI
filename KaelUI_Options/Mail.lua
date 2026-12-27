-- The mailbox: whose window, which look, how big.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Mail") then return end

O.AddTab("mail", L["Mail"], function(page)
	local choose = O.Rows(page, -44)
	local function Row(label, key, choices) choose.Add(label, choices, function() return K:GetDB("Mail") end, key, function() K:RedrawMail() end) end
	Row(L["Mailbox"], "on", { { text = "KaelUI", value = true }, { text = L["The game's"], value = false } })
	Row(L["Look"], "look", { { text = L["Letter beside the list"], value = "split" }, { text = L["Side panel"], value = "side" }, { text = L["Compact"], value = "compact" } })
	Row(L["Side panel at"], "edge", { { text = L["Left edge"], value = "left" }, { text = L["Right edge"], value = "right" } })
	local scales = {}
	for _, n in ipairs({ 80, 90, 100, 115 }) do scales[#scales + 1] = { text = n .. " %", value = n / 100 } end
	Row(L["Size of the window"], "scale", scales)
	page.drops = choose.drops

	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - 8)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["Drag the window by its top edge to move it. Shift-click a letter to take what is in it, or open it and press the space bar."])
	page.back = UI.Button(page, L["Back to its place"], function() K:ResetMail() end)
	page.back:SetWidth(O.INNER)
	page.back:SetPoint("TOPLEFT", page, "TOPLEFT", 0, choose.y - 70)
	page.Refresh = choose.Refresh
end)
