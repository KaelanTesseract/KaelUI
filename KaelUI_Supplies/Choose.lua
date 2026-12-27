-- The choice: a row for each kind of consumable. A click puts everything of that kind on the bar or takes it off again.
local _, S = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH, ROW, EDGE, ICON = 330, 30, 14, 22
local rows = {}

local function Row(panel, i, kind)
	local row = CreateFrame("Button", nil, panel)
	row:SetSize(WIDTH - 2 * EDGE, ROW - 3)
	row:SetPoint("TOPLEFT", panel, "TOPLEFT", EDGE, -46 - (i - 1) * ROW)
	local back = UI.Shape(row, "BACKGROUND", "button")
	back:SetAllPoints(row)
	row.dot = UI.Shape(row, "ARTWORK", "dot")
	row.dot:SetSize(10, 10)
	row.dot:SetPoint("LEFT", row, "LEFT", 10, 0)
	row.name = UI.Text(row, "note")
	row.name:SetPoint("LEFT", row, "LEFT", 30, 0)
	row.name:SetText(L[kind.name])
	row.count = UI.Text(row, "note", "muted")
	row.count:SetPoint("RIGHT", row, "RIGHT", -10, 0)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(ICON, ICON)
	row.icon:SetPoint("RIGHT", row, "RIGHT", -36, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	function row.Draw()
		local on = S.Wants(kind.key)
		row.on = on
		UI.Paint(back, "ink", row.hover and 0.12 or on and 0.07 or 0)
		UI.Paint(row.dot, on and "rep" or "muted", on and 1 or 0.35)
		row.name:SetTextColor(Style.Color(on and "ink" or "muted"))
		row.icon:SetAlpha(on and 1 or 0.4)
	end
	row:SetScript("OnEnter", function() row.hover = true; row.Draw() end)
	row:SetScript("OnLeave", function() row.hover = false; row.Draw() end)
	row:SetScript("OnClick", function() S.Toggle(kind.key) end)
	return row
end

function S.DrawChooser()
	if not S.chooser or not S.chooser:IsShown() then return end
	local count, first = {}, {}
	for _, thing in ipairs(S.Things(true)) do
		count[thing.kind] = (count[thing.kind] or 0) + 1
		first[thing.kind] = first[thing.kind] or thing.id
	end
	for i, kind in ipairs(S.KINDS) do
		local row, id = rows[i], first[kind.key]
		row.count:SetText(count[kind.key] or "")
		row.icon:SetShown(id ~= nil)
		if id then row.icon:SetTexture(C_Item.GetItemIconByID(id)) end
		row.Draw()
	end
end

local function Create()
	local panel = UI.Panel(UIParent, WIDTH, 46 + #S.KINDS * ROW + 52, "HIGH", "menu")
	S.chooser = panel
	panel:SetPoint("BOTTOM", S.holder, "TOP", 0, 14)
	panel:SetClampedToScreen(true)
	local title = UI.Text(panel, "title")
	title:SetPoint("TOPLEFT", panel, "TOPLEFT", EDGE, -12)
	title:SetText(L["Consumables"])
	for i, kind in ipairs(S.KINDS) do rows[i] = Row(panel, i, kind) end
	local note = UI.Text(panel, "note", "muted")
	note:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", EDGE, 17)
	note:SetText(L["Shown by itself from your bags."])
	local done = UI.SmallButton(panel, L["Done"], function() panel:Hide() end, true)
	done:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -EDGE, 12)
	panel:SetScript("OnShow", function() S.DrawChooser() end)
	S.rows = rows
end

function S.Choose()
	if not S.chooser then Create() end
	S.chooser:SetShown(not S.chooser:IsShown())
	S.DrawPlus()
end
