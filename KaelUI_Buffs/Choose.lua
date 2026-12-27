-- What someone wants to be reminded of: a row for each thing this class knows, then every other helpful spell. Kept per class.
local _, B = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH, ROW, EDGE, ICON, SEEN = 330, 30, 14, 20, 14
local rows, from = {}, 0
local panel

local function Row(i)
	local row = CreateFrame("Button", nil, panel)
	row:SetSize(WIDTH - 2 * EDGE, ROW - 3)
	row:SetPoint("TOPLEFT", panel, "TOPLEFT", EDGE, -46 - (i - 1) * ROW)
	local back = UI.Shape(row, "BACKGROUND", "button")
	back:SetAllPoints(row)
	row.dot = UI.Shape(row, "ARTWORK", "dot")
	row.dot:SetSize(10, 10)
	row.dot:SetPoint("LEFT", row, "LEFT", 10, 0)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(ICON, ICON)
	row.icon:SetPoint("LEFT", row, "LEFT", 32, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = UI.Text(row, "note")
	row.name:SetPoint("LEFT", row, "LEFT", 62, 0)
	row.name:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	function row.Draw()
		local on = B.Wants(row.kind)
		row.on = on
		UI.Paint(back, "ink", row.hover and 0.12 or on and 0.07 or 0)
		UI.Paint(row.dot, on and "rep" or "muted", on and 1 or 0.35)
		row.name:SetTextColor(Style.Color(on and "ink" or "muted"))
		row.icon:SetAlpha(on and 1 or 0.4)
	end
	row:SetScript("OnEnter", function() row.hover = true; row.Draw() end)
	row:SetScript("OnLeave", function() row.hover = false; row.Draw() end)
	row:SetScript("OnClick", function() B.Toggle(row.kind) end)
	return row
end

function B.DrawChooser()
	if not panel or not panel:IsShown() then return end
	from = math.max(0, math.min(from, #B.kinds - SEEN))
	local shown = math.min(SEEN, #B.kinds)
	for i = 1, SEEN do
		rows[i] = rows[i] or Row(i)
		local row, kind = rows[i], B.kinds[from + i]
		row:SetShown(kind ~= nil)
		if kind then
			row.kind = kind
			row.icon:SetTexture(kind.icon)
			row.name:SetText(kind.name)
			row.Draw()
		end
	end
	panel.more:SetText(#B.kinds > SEEN and L["%d to %d of %d"]:format(from + 1, from + shown, #B.kinds) or "")
	panel:SetHeight(46 + shown * ROW + 52)
end

function B.Choose()
	if not panel then
		panel = UI.Panel(UIParent, WIDTH, 400, "HIGH", "menu")
		panel:Hide()
		B.chooser, B.rows = panel, rows
		panel:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
		panel:SetClampedToScreen(true)
		panel:EnableMouseWheel(true)
		panel:SetScript("OnMouseWheel", function(_, delta)
			from = from - delta * 3
			B.DrawChooser()
		end)
		local title = UI.Text(panel, "title")
		title:SetPoint("TOPLEFT", panel, "TOPLEFT", EDGE, -12)
		title:SetText(L["Remind me of"])
		panel.more = UI.Text(panel, "note", "muted")
		panel.more:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", EDGE, 17)
		local done = UI.SmallButton(panel, L["Done"], function() panel:Hide() end, true)
		done:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -EDGE, 12)
		panel:SetScript("OnShow", function() B.DrawChooser() end)
	end
	panel:SetShown(not panel:IsShown())
end
