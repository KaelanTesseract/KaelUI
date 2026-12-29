-- Buffs and tooltips: which look, how big.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

local buffs, tips = K:GetModule("Buffs"), K:GetModule("Tooltips")
if not (buffs or tips) then return end

-- One page of rows for both.
local function Page(page)
	local choose = O.Rows(page, -44)
	page.drops, page.Refresh = choose.drops, choose.Refresh
	return choose, function(own, label, key, choices, redraw)
		choose.Add(label, choices, function() return K:GetDB(own) end, key, function()
			redraw()
			page.Refresh()
		end)
	end
end
local sizes = {}
for _, n in ipairs({ 85, 100, 115, 130 }) do sizes[#sizes + 1] = { text = n .. " %", value = n / 100 } end

if buffs then O.AddTab("auras", L["My buffs"], function(page)
	local choose, Row = Page(page)
	local function Redraw() K:RedrawBuffs() end
	Row("Buffs", L["Look of the buffs"], "look", { { text = L["Row"], value = "row" }, { text = L["List with names"], value = "list" },
		{ text = L["Quiet"], value = "quiet" } }, Redraw)
	Row("Buffs", L["Size of the buffs"], "size", sizes, Redraw)
	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - 8)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["Right-click a buff to take it away. The quiet look is pale until the mouse is over it."])
end) end

if tips then O.AddTab("tips", L["Tooltips"], function(page)
	local _, Row = Page(page)
	local function Redraw() K:RedrawTooltips() end
	Row("Tooltips", L["Look of the tooltips"], "look", { { text = L["Card"], value = "card" }, { text = L["Fine line"], value = "line" },
		{ text = L["Haze"], value = "haze" } }, Redraw)
	Row("Tooltips", L["Place of the tooltips"], "place", { { text = L["As in the game"], value = "game" }, { text = L["At the mouse"], value = "mouse" } }, Redraw)
	Row("Tooltips", L["Text in the tooltips"], "size", sizes, Redraw)
	Row("Tooltips", L["Letters in the tooltips"], "weight", { { text = L["Very fine"], value = "extralight" }, { text = L["Fine"], value = "light" }, { text = L["Normal"], value = "regular" },
		{ text = L["Strong"], value = "medium" } }, Redraw)
	Row("Tooltips", L["Order in the tooltips"], "order", { { text = L["Symbol and tiles"], value = "tiles" }, { text = L["As in the game"], value = "game" } }, Redraw)
	Row("Tooltips", L["Who has it"], "owners", { { text = L["Shown"], value = true }, { text = L["Hidden"], value = false } }, Redraw)
	Row("Tooltips", L["Skinning skill it takes"], "skinning", { { text = L["If you have skinning"], value = "own" }, { text = L["Always"], value = "always" }, { text = L["No"], value = "no" } }, function() end)
	Row("Tooltips", L["Bonuses"], "short", { { text = L["Short"], value = true }, { text = L["As in the game"], value = false } }, Redraw)
	if K:GetModule("Windows") then
		Row("Windows", L["Prices in tooltips"], "marketTips", { { text = L["Show them"], value = true }, { text = L["No"], value = false } }, function() end)
	end
end) end
