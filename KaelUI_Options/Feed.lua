-- The loot list: whether, how, and what is told.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Feed") then return end

O.AddTab("feed", L["Loot list"], function(page)
	local function DB() return K:GetDB("Feed") end
	local rows = O.Rows(page, -44, 38)
	local function Row(label, key, choices)
		rows.Add(label, choices, DB, key, function()
			K:RedrawFeed()
			K:ShowFeedExample()
			page.Refresh()
		end)
	end
	local function YesNo() return { { text = L["Show"], value = true }, { text = L["Leave out"], value = false } } end
	local function Numbers(form, ...)
		local list = {}
		for i, n in ipairs({ ... }) do list[i] = { text = form:format(n), value = n } end
		return list
	end
	rows.Head(L["The list"])
	Row(L["Loot list"], "on", { { text = L["On"], value = true }, { text = L["Off"], value = false } })
	Row(L["Look"], "look", { { text = L["Without background"], value = "plain" }, { text = L["Cards"], value = "cards" }, { text = L["Haze"], value = "haze" } })
	Row(L["Newest line"], "newest", { { text = L["At the bottom"], value = "bottom" }, { text = L["At the top"], value = "top" } })
	Row(L["Most lines"], "lines", Numbers("%d", 4, 6, 8, 10, 12, 16))
	Row(L["A line stays"], "stays", Numbers(L["%d s"], 4, 8, 15, 30, 60))
	Row(L["Size"], "size", { { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 } })
	Row(L["Other loot lists"], "hideGame", { { text = L["Hide"], value = true }, { text = L["Show"], value = false } })
	rows.Head(L["What it tells"])
	Row(L["Items"], "items", YesNo())
	Row(L["Grey items"], "junk", YesNo())
	Row(L["How many I have"], "total", YesNo())
	Row(L["Money"], "money", YesNo())
	Row(L["Experience"], "xp", YesNo())
	Row(L["Reputation"], "rep", YesNo())
	Row(L["Skills"], "skills", YesNo())
	Row(L["What others loot"], "others", { { text = L["Leave out"], value = "none" }, { text = L["Rare and better"], value = "good" }, { text = L["Everything"], value = "all" } })
	page.drops = rows.drops
	page.example = UI.Button(page, L["Example: loot"], function() K:ShowFeedExample() end, true)
	page.example:SetWidth(O.INNER)
	page.example:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	page.Refresh = rows.Refresh
end)
