-- Action bars: arranging them, and when they fade out.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Bars") then return end

O.AddTab("bars", L["Action bars"], function(page)
	local rows = O.Rows(page, -44)
	local function DB() return K:GetDB("Bars") end
	rows.Head(L["When the bars fade out:"])
	for _, group in ipairs({ { "left", "Left bar" }, { "right", "Right bar" }, { "middle", "Middle bars" },
		{ "menu", "Menu and bags" } }) do
		rows.Add(L[group[2]], O.WHEN, function() return DB().fade end, group[1])
	end
	rows.Add(L["Still visible"], O.VISIBLE, DB, "alpha")
	rows.Add(L["Fade after"], O.After(), DB, "delay")
	local y = rows.y

	local text = UI.Text(page, "body")
	text:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y - 6)
	text:SetWidth(O.INNER - 60)
	text:SetText(L["The game's cooldown manager"])
	O.Mark(page, L["The game's cooldown manager"], y)
	page.manager = O.Switch(page, function()
		C_CVar.SetCVar("cooldownViewerEnabled", C_CVar.GetCVarBool("cooldownViewerEnabled") and "0" or "1")
		page.Refresh()
	end)
	page.manager:SetPoint("TOPRIGHT", page, "TOPRIGHT", -2, y - 8)
	y = y - 44

	page.arrange = UI.Button(page, L["Arrange the bars + reload"], function() K:ArrangeBars() end)
	page.arrange:SetWidth(O.INNER)
	page.arrange:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y - 8)
	page.drops = rows.drops

	function page.Refresh()
		rows.Refresh()
		page.manager.Set(C_CVar.GetCVarBool("cooldownViewerEnabled") and "on" or "off")
	end
end)
