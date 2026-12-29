-- The rares: how one in sight is told, and the list of all with a known place.
local _, O = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

if not K:GetModule("Rares") then return end

local ROW, ROWS = 40, 9

local function Create(row)
	row.name, row.note, row.far = UI.Text(row, "body"), UI.Text(row, "note", "muted"), UI.Text(row, "note", "muted")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -4)
	row.note:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -22)
	row.far:SetPoint("TOPRIGHT", row, "TOPRIGHT", -16, -5)
end

local function Fill(row, it)
	row.far:SetText(it.leads and L["The arrow leads there"] or it.far and L["%d yd"]:format(it.far + 0.5) or "")
	row.name:SetText(it.name)
	row.name:SetTextColor(Style.Color(it.leads and "highlight" or "ink"))
	O.Fit(row.name, O.INNER - 36 - row.far:GetStringWidth())
	local note = it.zone ~= "" and it.zone .. "  –  " .. it.rank or it.rank
	if it.dead then note = note .. "  –  " .. L["killed on %s"]:format(date("%d.%m. %H:%M", it.dead)) elseif it.seen then note = note .. "  –  " .. L["seen"] end
	row.note:SetText(note)
	O.Fit(row.note, O.INNER - 24)
end

O.AddTab("rares", L["Rares"], function(page)
	local function DB() return K:GetDB("Rares") end
	local rows = O.Rows(page, -44, 38)
	local yes = { { text = L["On"], value = true }, { text = L["Off"], value = false } }
	local function Row(label, key, choices) rows.Add(label, choices, DB, key, function() K:RedrawRares() end) end
	Row(L["Tell of rares in sight"], "on", yes)
	Row(L["The arrow leads there at once"], "arrow", yes)
	Row(L["Sign over its head"], "sign", yes)
	Row(L["Places on the world map"], "map", yes)
	Row(L["Sound"], "sound", { { text = L["None"], value = "none" }, { text = L["The game's"], value = "game" } })
	Row(L["Size"], "size", { { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 } })
	page.drops = rows.drops
	page.example = UI.Button(page, L["Example: rare"], function() K:ShowRareExample() end, true)
	page.example:SetWidth(O.INNER)
	page.example:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 4)
	page.count = UI.Text(page, "body")
	page.count:SetPoint("TOPLEFT", page.example, "BOTTOMLEFT", 4, -16)
	page.note = UI.Text(page, "note", "muted")
	page.note:SetPoint("TOPLEFT", page.count, "BOTTOMLEFT", 0, -6)
	page.note:SetWidth(O.INNER - 8)
	page.note:SetJustifyH("LEFT")
	page.list = O.List(page, O.INNER + 8, ROWS, ROW, function(row)
		Create(row)
		row:SetScript("OnClick", function()
			local it = row.item
			if not K:GoToRare(it.id) then K:NoWayToRare(it.id) end
		end)
	end, Fill)
	page.list:SetPoint("TOPLEFT", page.count, "BOTTOMLEFT", -4, -72) -- (room for four lines)
	function page.Refresh()
		rows.Refresh()
		local list, seen = K:ListRares()
		page.count:SetText(L["%d rares with a known place, %d of them seen by you"]:format(#list, seen))
		page.note:SetText(K:HasRareData() and L["Click a rare and the arrow leads you from one of its places to the next."]
			or L["Click a rare and the arrow leads you from one of its places to the next. With the addon QuestieDB installed, many more places are known."])
		page.list.Set(list)
	end
	K:WatchRares(function() if page:IsVisible() then page.Refresh() end end)
end)
