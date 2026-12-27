-- Damage and threat: which look, when, and how long.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Meter") then return end

O.AddTab("meter", L["Damage and threat"], function(page)
	local choose = O.Rows(page, -44)
	local function Row(label, key, choices) choose.Add(label, choices, function() return K:GetDB("Meter") end, key, function() K:RedrawMeter() end) end
	Row(L["Look"], "view", { { text = L["One list with tabs"], value = "tabs" }, { text = L["Side by side"], value = "side" },
		{ text = L["Full bars, own threat"], value = "full" } })
	Row(L["Background"], "ground", { { text = L["Soft haze"], value = "haze" }, { text = L["Dark card"], value = "card" }, { text = L["None"], value = "none" } })
	Row(L["Show"], "show", { { text = L["Always"], value = "always" }, { text = L["In a group"], value = "group" }, { text = L["In combat"], value = "combat" } })
	local rows = {}
	for _, n in ipairs({ 3, 5, 8, 10 }) do rows[#rows + 1] = { text = tostring(n), value = n } end
	Row(L["Rows at most"], "rows", rows)
	page.drops = choose.drops
	local y = choose.y

	if K.ArrangeBars then
		local note = UI.Text(page, "note", "muted")
		note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y - 8)
		note:SetWidth(O.INNER - 8)
		note:SetText(L["With another look or more rows, arrange the bars once: the quest list then ends above the window."])
		page.arrange = UI.Button(page, L["Arrange the bars + reload"], function() K:ArrangeBars() end)
		page.arrange:SetWidth(O.INNER)
		page.arrange:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y - 54)
	end

	page.Refresh = choose.Refresh
end)
