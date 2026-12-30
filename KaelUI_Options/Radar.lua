-- What only a shaman has: the ankh, and the totem radar with how, when, and what it shows.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Radar") then return end

O.AddTab("radar", (UnitClass("player")), function(page)
	local function DB() return K:GetDB("Radar") end
	local rows = O.Rows(page, -44, 38)
	local function Row(label, key, choices)
		rows.Add(label, choices, DB, key, function()
			K:RedrawRadar()
			page.Refresh()
		end)
	end
	local function YesNo() return { { text = L["Show"], value = true }, { text = L["Leave out"], value = false } } end
	local function Ankh(label, key, choices)
		rows.Add(label, choices, function() return K:GetDB("Ankh") end, key, function()
			K:RedrawAnkh()
			page.Refresh()
		end)
	end
	rows.Head(L["Ankh"])
	Ankh(L["Reincarnation and ankhs"], "show", { { text = L["Always"], value = "always" }, { text = L["While it isn't ready"], value = "waiting" }, { text = L["No"], value = "no" } })
	Ankh(L["Size of the ankh"], "size", { { text = "70 %", value = 0.7 }, { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 },
		{ text = "150 %", value = 1.5 } })
	rows.Head(L["Where your totems stand"])
	Row(L["Totem radar"], "on", { { text = L["On"], value = true }, { text = L["Off"], value = false } })
	Row(L["Look"], "look", { { text = L["Glass"], value = "glass" }, { text = L["Compass"], value = "compass" }, { text = L["Arcs"], value = "arcs" }, { text = L["Sonar"], value = "sonar" },
		{ text = L["Pool of light"], value = "light" },
		{ text = L["Row with arrows"], value = "row" } })
	Row(L["When it shows"], "when", { { text = L["While totems stand"], value = "totems" }, { text = L["In combat too"], value = "fight" }, { text = L["Always"], value = "always" } })
	Row(L["Size"], "size", { { text = "70 %", value = 0.7 }, { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 },
		{ text = "150 %", value = 1.5 } })
	Row(L["How far it looks"], "yards", { { text = L["%d yd"]:format(30), value = 30 }, { text = L["%d yd"]:format(40), value = 40 }, { text = L["%d yd"]:format(60), value = 60 } })
	Row(L["Up is"], "turns", { { text = L["Where I look"], value = true }, { text = L["North"], value = false } })
	Row(L["Reach of totems"], "reach", YesNo())
	Row(L["My group"], "mates", YesNo())
	Row(L["In dungeons and raids"], "inside", { { text = L["Totems and their time"], value = true }, { text = L["Leave out"], value = false } })
	Row(L["Their reach there"], "ask", { { text = L["By their buffs"], value = true }, { text = L["Leave out"], value = false } })
	page.drops = rows.drops
	page.example = UI.Button(page, L["Example: a walk"], function() K:ShowRadarExample() end, true)
	page.example:SetWidth(O.INNER)
	page.example:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	page.note = UI.Text(page, "note", "muted")
	page.note:SetPoint("TOPLEFT", page.example, "BOTTOMLEFT", 0, -10)
	page.note:SetWidth(O.INNER)
	page.note:SetJustifyH("LEFT")
	page.note:SetText(L["In dungeons and raids the game does not tell addons where you stand: there the radar shows which totems stand and how long they last. Whether they reach you is told by their buff on you: red is too far, faint is not certain. For that, set each totem once out of combat."])
	page.Refresh = rows.Refresh
end)
