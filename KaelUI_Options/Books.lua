-- The library books: whether one nearby is told, from how far, and the list of all of them with what this character has.
local _, O = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

if not K:GetModule("Books") then return end

local ROW, ROWS = 40, 10

local function Create(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(26, 26)
	row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name, row.note, row.far = UI.Text(row, "body"), UI.Text(row, "note", "muted"), UI.Text(row, "note", "muted")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 42, -4)
	row.note:SetPoint("TOPLEFT", row, "TOPLEFT", 42, -22)
	row.far:SetPoint("TOPRIGHT", row, "TOPRIGHT", -16, -5)
end

local function Fill(row, it)
	local have = it.state ~= nil
	row.icon:SetTexture(it.icon)
	row.icon:SetDesaturated(have)
	row.icon:SetAlpha(have and 0.5 or 1)
	row.far:SetText(it.state == "handed" and L["Handed in"] or have and L["You have it"] or it.far and L["%d yd"]:format(it.far + 0.5) or "")
	row.name:SetText(it.name)
	row.name:SetTextColor(Style.Color(have and "muted" or "ink"))
	O.Fit(row.name, O.INNER - 64 - row.far:GetStringWidth())
	row.note:SetText(it.hint ~= "" and it.zone .. "  –  " .. it.hint or it.zone)
	O.Fit(row.note, O.INNER - 56)
end

O.AddTab("books", L["Library books"], function(page)
	local function DB() return K:GetDB("Books") end
	local rows = O.Rows(page, -44, 38)
	local function Row(label, key, choices) rows.Add(label, choices, DB, key, function() K:RedrawBooks() end) end
	Row(L["Tell of books nearby"], "on", { { text = L["On"], value = true }, { text = L["Off"], value = false } })
	local ways = {}
	for _, far in ipairs({ 100, 150, 200, 300, 500 }) do ways[#ways + 1] = { text = L["%d yd"]:format(far), value = far } end
	Row(L["From how far"], "reach", ways)
	Row(L["Sound"], "sound", { { text = L["None"], value = "none" }, { text = L["The game's"], value = "game" } })
	Row(L["Size"], "size", { { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 } })
	if K:GetModule("Map") then
		rows.Add(L["Book button at the map"], { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }, function() return K:GetDB("Map") end, "books", function() K:RedrawMountButton() end)
	end
	page.drops = rows.drops
	page.example = UI.Button(page, L["Example: book"], function() K:ShowBookExample() end, true)
	page.example:SetWidth(O.INNER)
	page.example:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 4)
	page.count = UI.Text(page, "body")
	page.count:SetPoint("TOPLEFT", page.example, "BOTTOMLEFT", 4, -16)
	page.note = UI.Text(page, "note", "muted")
	page.note:SetPoint("TOPLEFT", page.count, "BOTTOMLEFT", 0, -6)
	page.note:SetWidth(O.INNER - 8)
	page.note:SetJustifyH("LEFT")
	page.note:SetText(L["Click a book and the arrow leads you there. The librarians: Garion Wendell (Stormwind), Owen Thadd (Undercity)."])
	page.list = O.List(page, O.INNER + 8, ROWS, ROW, function(row)
		Create(row)
		row:SetScript("OnClick", function()
			local it = row.item
			if it.state then return end
			if not K:GoToBook(it.book) then K:Print(L["There is no way from here to %s: it is on another continent, or you are in a dungeon."]:format(it.name)) end
		end)
	end, Fill)
	page.list:SetPoint("TOPLEFT", page.count, "BOTTOMLEFT", -4, -56) -- (room for three lines)
	function page.Refresh()
		rows.Refresh()
		local list, have = K:ListBooks()
		page.count:SetText(L["%d of %d collected on this character"]:format(have, #list))
		page.list.Set(list)
	end
	K:WatchBooks(function() if page:IsVisible() then page.Refresh() end end)
end)
