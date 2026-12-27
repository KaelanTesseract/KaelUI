-- The names of zones: whether, how, and how long.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Zone") then return end

O.AddTab("zone", L["Zone names"], function(page)
	local function DB() return K:GetDB("Zone") end
	local rows = O.Rows(page, -44, 38)
	local function Row(label, key, choices, small)
		rows.Add(label, choices, DB, key, function()
			K:RedrawZone()
			if key == "look" then K:MoveZoneHome() end
			K:ShowZoneExample(small)
			page.Refresh()
		end)
	end
	local function YesNo() return { { text = L["Show"], value = true }, { text = L["Leave out"], value = false } } end
	rows.Head(L["When I walk into a zone"])
	Row(L["Zone names"], "on", { { text = L["On"], value = true }, { text = L["Off"], value = false } })
	Row(L["Look"], "look", { { text = L["Haze"], value = "haze" }, { text = L["Line"], value = "line" }, { text = L["Card at the map"], value = "card" },
		{ text = L["Film title"], value = "film" }, { text = L["Band"], value = "band" } })
	Row(L["It stays"], "stays", { { text = L["%d s"]:format(2), value = 2 }, { text = L["%d s"]:format(3), value = 3 }, { text = L["%d s"]:format(5), value = 5 }, { text = L["%d s"]:format(8), value = 8 } })
	Row(L["Size"], "size", { { text = "70 %", value = 0.7 }, { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 } })
	Row(L["Whose land it is"], "land", YesNo())
	Row(L["Places within a zone"], "places", YesNo(), true)
	page.drops = rows.drops
	page.example = UI.Button(page, L["Example: a zone"], function() K:ShowZoneExample() end, true)
	page.example:SetWidth(O.INNER)
	page.example:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	page.small = UI.Button(page, L["Example: a place"], function() K:ShowZoneExample(true) end)
	page.small:SetWidth(O.INNER)
	page.small:SetPoint("TOPLEFT", page.example, "BOTTOMLEFT", 0, -8)
	page.Refresh = rows.Refresh
end)
