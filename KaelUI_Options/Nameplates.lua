-- Nameplates: size, what colours the line, and what the target's shows.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Nameplates") then return end

O.AddTab("plates", L["Nameplates"], function(page)
	local choose = O.Rows(page, -44)
	local function Row(label, key, choices)
		choose.Add(label, choices, function() return K:GetDB("Nameplates") end, key, function()
			K:RedrawNameplates()
			page.Refresh()
		end)
	end
	local shown = { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }
	Row(L["Size of the plates"], "size", { { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 },
		{ text = "130 %", value = 1.3 }, { text = "150 %", value = 1.5 } })
	local heights = {}
	for _, n in ipairs({ 1, 2, 3, 4, 6, 8 }) do heights[#heights + 1] = { text = L["%d pixels"]:format(n), value = n } end
	Row(L["Thickness of the line"], "line", heights)
	Row(L["Length of the line"], "length", { { text = "60 %", value = 0.6 }, { text = "80 %", value = 0.8 }, { text = "100 %", value = 1 },
		{ text = "120 %", value = 1.2 }, { text = "150 %", value = 1.5 } })
	Row(L["Colour of the line"], "color", { { text = L["Friend or enemy"], value = "attitude" }, { text = L["Threat"], value = "threat" } })
	Row(L["My effects (dots)"], "effects", { { text = L["On all enemies"], value = true }, { text = L["Only on the target"], value = "target" },
		{ text = L["Hide"], value = false } })
	Row(L["Cast bar at the target"], "castbar", shown)
	page.drops = choose.drops

	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - 8)
	note:SetWidth(O.INNER - 8)
	function page.Refresh()
		choose.Refresh()
		note:SetText(K:GetDB("Nameplates").color == "threat"
			and L["Red attacks you, orange soon will, light fights someone else. For tanks it is the other way round."]
			or L["Red attacks on sight, yellow is neutral, green is friendly."])
	end
end)
