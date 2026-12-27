-- A list of names with a bar each: a fine line under them, or a full bar behind them. The wheel moves through a long one.
local _, M = ...
local K = KaelUI
local L = K.L
local Style, UI = K.Style, K.UI

local FINE, FULL, GAP = 24, 22, 3
local LIGHT = 0.18 -- (the class colours a little lighter: the shaman's blue is hard to read on dark ground)

local function Tooltip(row)
	local entry = row.entry
	if not entry or entry.percent then return end
	GameTooltip:SetOwner(row, "ANCHOR_LEFT")
	GameTooltip:SetText(entry.name)
	GameTooltip:AddDoubleLine(L["Total"], AbbreviateNumbers(entry.value), nil, nil, nil, 1, 1, 1)
	GameTooltip:AddDoubleLine(L["Per second"], AbbreviateNumbers(entry.second), nil, nil, nil, 1, 1, 1)
	if not issecretvalue(entry.value) and not issecretvalue(entry.total) and entry.total > 0 then -- (after the fight)
		GameTooltip:AddDoubleLine(L["Share"], ("%.0f %%"):format(entry.value / entry.total * 100), nil, nil, nil, 1, 1, 1)
	end
	GameTooltip:Show()
end

local function Row(list)
	local row = CreateFrame("Frame", nil, list)
	row:EnableMouse(true)
	row.bar = Style.Bar(row, "hair")
	row.front = CreateFrame("Frame", nil, row) -- (the texts, over the full bar)
	row.front:SetAllPoints(row)
	row.front:SetFrameLevel(row.bar:GetFrameLevel() + 1)
	row.value = Style.Font(row.front:CreateFontString(nil, "OVERLAY"), "meter")
	row.second = Style.Font(row.front:CreateFontString(nil, "OVERLAY"), "meter")
	row.name = Style.Font(row.front:CreateFontString(nil, "OVERLAY"), "meter")
	row.value:SetJustifyH("RIGHT")
	row.second:SetJustifyH("RIGHT")
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.second:SetPoint("RIGHT", row.value, "LEFT", 0, 0)
	row.name:SetPoint("RIGHT", row.second, "LEFT", -4, 0)
	row:SetScript("OnEnter", Tooltip)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return row
end

local function Dress(row, full)
	local inset = full and 8 or 0
	row:SetHeight(full and FULL or FINE)
	row.bar:ClearAllPoints()
	row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.bar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.bar:SetHeight(full and FULL or Style.Size("hair"))
	row.bar.back:SetAlpha(full and 0.5 or 1)
	row.value:SetPoint("RIGHT", row, "RIGHT", -inset, 0)
	row.name:SetPoint("LEFT", row, "LEFT", inset, 0)
	row.value:SetTextColor(Style.Color("ink"))
	row.second:SetTextColor(Style.Color(full and "ink" or "muted"))
end

local function Fill(row, entry, full)
	row.entry = entry
	local color = entry.class and RAID_CLASS_COLORS[entry.class]
	local r, g, b = Style.Color("highlight")
	if color then r, g, b = color.r + (1 - color.r) * LIGHT, color.g + (1 - color.g) * LIGHT, color.b + (1 - color.b) * LIGHT end
	row.bar:SetStatusBarColor(r, g, b, full and 0.6 or 0.9)
	row.bar:SetMinMaxValues(0, entry.max)
	row.bar:SetValue(entry.value)
	row.name:SetText(entry.name)
	if full then r, g, b = Style.Color("ink") end
	row.name:SetTextColor(r, g, b)
	row.value:SetWidth(entry.percent and 48 or 50)
	row.second:SetWidth(entry.percent and 1 or 44)
	if entry.percent then
		row.value:SetFormattedText("%.0f %%", entry.value)
		row.value:SetTextColor(Style.Color(entry.color or "ink"))
		row.second:SetText("")
	else
		row.value:SetText(AbbreviateNumbers(entry.value))
		row.second:SetText(AbbreviateNumbers(entry.second))
	end
end

function M.List(parent, empty)
	local list = CreateFrame("Frame", nil, parent)
	list.rows, list.offset, list.entries = {}, 0, {}
	list.empty = UI.Text(list, "meter", "muted")
	list.empty:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -4)
	list.empty:SetText(empty)

	-- Shows up to max of the entries. Returns the height it takes.
	function list.Draw(entries, max, full)
		list.entries, list.max, list.full = entries, max, full
		list.offset = math.max(0, math.min(list.offset, #entries - max))
		local step, shown = full and FULL + GAP or FINE, math.min(#entries, max)
		for i = 1, math.max(shown, #list.rows) do
			local row = list.rows[i]
			if i > shown then
				row.entry = nil
				row:Hide()
			else
				if not row then
					row = Row(list)
					list.rows[i] = row
				end
				if row.full ~= full or row.style ~= M.style then
					row.full, row.style = full, M.style
					Dress(row, full)
				end
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * step)
				row:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, -(i - 1) * step)
				Fill(row, entries[i + list.offset], full)
				row:Show()
			end
		end
		list.empty:SetShown(shown == 0)
		local height = math.max(shown, 1) * step
		list:SetHeight(height)
		return height
	end
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(_, delta)
		list.offset = list.offset - delta
		list.Draw(list.entries, list.max, list.full)
	end)
	return list
end
