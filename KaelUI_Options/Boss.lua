-- Defeated bosses: whether, how, and what is told of them.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Boss") then return end

O.AddTab("boss", L["Bosses"], function(page)
	local function DB() return K:GetDB("Boss") end
	local rows = O.Rows(page, -44, 38)
	local function Row(label, key, choices)
		rows.Add(label, choices, DB, key, function()
			K:RedrawBoss()
			K:ShowBossExample()
			page.Refresh()
		end)
	end
	local function YesNo() return { { text = L["Show"], value = true }, { text = L["Leave out"], value = false } } end
	local function Seconds(...)
		local list = {}
		for i, n in ipairs({ ... }) do list[i] = { text = L["%d s"]:format(n), value = n } end
		return list
	end
	rows.Head(L["When a boss is defeated"])
	Row(L["Defeated bosses"], "on", { { text = L["On"], value = true }, { text = L["Off"], value = false } })
	Row(L["Look"], "look", { { text = L["Haze"], value = "haze" }, { text = L["Golden lines"], value = "lines" }, { text = L["Crossed out"], value = "cut" },
		{ text = L["Progress"], value = "band" }, { text = L["Result card"], value = "card" } })
	Row(L["It stays"], "stays", Seconds(2, 3, 4, 6, 8, 12))
	Row(L["Size"], "size", { { text = "70 %", value = 0.7 }, { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 } })
	Row(L["The boss in 3D"], "model", YesNo())
	Row(L["The boss's size"], "modelSize", { { text = L["Small"], value = 0.75 }, { text = L["Medium"], value = 1 }, { text = L["Large"], value = 1.3 } })
	Row(L["Fight's length"], "time", YesNo())
	Row(L["Bosses done"], "progress", YesNo())
	page.drops = rows.drops
	page.example = UI.Button(page, L["Example: a boss"], function() K:ShowBossExample() end, true)
	page.example:SetWidth(O.INNER)
	page.example:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	page.whole = UI.Button(page, L["Example: the last boss"], function() K:ShowBossExample(true) end)
	page.whole:SetWidth(O.INNER)
	page.whole:SetPoint("TOPLEFT", page.example, "BOTTOMLEFT", 0, -8)
	page.Refresh = rows.Refresh
end)
