-- The arrow to a quest and the way on both maps: whether, how, and when.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Way") then return end

O.AddTab("way", L["Quest arrow"], function(page)
	local function DB() return K:GetDB("Way") end
	local rows = O.Rows(page, -44, 38)
	local function Row(label, key, choices) rows.Add(label, choices, DB, key, function() K:RedrawWay() end) end
	local function YesNo() return { { text = L["Show"], value = true }, { text = L["Leave out"], value = false } } end
	local function Trails()
		return { { text = L["Pearls of light"], value = "beads" }, { text = L["Small arrows"], value = "arrows" }, { text = L["Line"], value = "line" }, { text = L["Leave out"], value = "none" } }
	end
	rows.Head(L["The arrow"])
	Row(L["Quest arrow"], "on", { { text = L["On"], value = true }, { text = L["Off"], value = false } })
	Row(L["Look"], "look", { { text = L["Solid, in 3D"], value = "solid" }, { text = L["Chevrons"], value = "chevrons" }, { text = L["Ring"], value = "ring" },
		{ text = L["Drop of light"], value = "light" }, { text = L["Compass band"], value = "band" } })
	Row(L["Colour"], "color", { { text = L["Gold"], value = "gold" }, { text = L["By direction"], value = "way" }, { text = L["Class colour"], value = "class" }, { text = L["White"], value = "white" },
		{ text = L["Blue"], value = "blue" } })
	Row(L["Size"], "size", { { text = "70 %", value = 0.7 }, { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 },
		{ text = "150 %", value = 1.5 } })
	Row(L["When it shows"], "when", { { text = L["Always"], value = "always" }, { text = L["Not in combat"], value = "calm" } })
	Row(L["No quest chosen"], "nearest", { { text = L["The nearest one"], value = true }, { text = L["No arrow"], value = false } })
	Row(L["As a ghost"], "corpse", { { text = L["To your corpse"], value = true }, { text = L["As always"], value = false } })
	Row(L["Name of the quest"], "name", YesNo())
	Row(L["Time until there"], "time", YesNo())
	rows.Head(L["The way on the maps"])
	Row(L["The way"], "walk", { { text = L["As one walks"], value = true }, { text = L["Straight line"], value = false } })
	Row(L["Minimap"], "mini", Trails())
	Row(L["World map"], "map", Trails())
	page.drops = rows.drops
	page.example = UI.Button(page, L["Example: arrow"], function() K:ShowWayExample() end, true)
	page.example:SetWidth(O.INNER)
	page.example:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	page.note = UI.Text(page, "note", "muted")
	page.note:SetPoint("TOPLEFT", page.example, "BOTTOMLEFT", 0, -10)
	page.note:SetWidth(O.INNER)
	page.note:SetJustifyH("LEFT")
	page.note:SetText(L["Choose a quest with a click on its sign in the quest list or on the map. The way follows the roads, round hills and water. In dungeons the game tells no positions, so there is no arrow."])
	page.Refresh = rows.Refresh
end)
