-- The card beside the list: one addon or group with its parts, what it costs and what it needs.
local _, O = ...
local K = KaelUI
local L = K.L
local Style = K.Style
local State = K.State
local UI = K.UI

local WIDTH, PAD, ROW, MOST = 290, 20, 30, 12
local INNER = WIDTH - 2 * PAD

-- api: IsOn(addon), Set(members, on), Cost(group), Measuring(), Changed()
function O.CreateCard(parent, api)
	local card = UI.Panel(parent, WIDTH, 200, "HIGH", "card")
	card:SetPoint("TOPRIGHT", O.window, "TOPLEFT", -6, -110)
	card:SetClampedToScreen(true)
	card.title = UI.Text(card, "title")
	card.title:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -18)
	card.state = UI.Text(card, "note", "muted")
	card.state:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -46)
	card.cost = UI.Text(card, "note", "muted")
	card.cost:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -46)

	card.parts = O.List(card, INNER + 8, MOST, ROW, function(row)
		row.switch = O.Switch(row, function() api.Set({ row.item.addon }, not api.IsOn(row.item.addon)) end)
		row.switch:SetPoint("LEFT", row, "LEFT", 4, 0)
		row.name = UI.Text(row, "body")
		row.name:SetPoint("LEFT", row, "LEFT", 42, 0)
		row:SetScript("OnClick", function() if row.switch:IsEnabled() then api.Set({ row.item.addon }, not api.IsOn(row.item.addon)) end end)
	end, function(row, item)
		local on = api.IsOn(item.addon)
		row.switch.Set(on and "on" or "off", State.CanDisable(item.addon.name))
		row.name:SetText((State.Plain(item.addon.title):gsub("^<.->%s*", "")))
		row.name:SetTextColor(Style.Color(on and "ink" or "muted"))
		O.Fit(row.name, INNER - 48)
	end)
	card.parts:SetPoint("TOPLEFT", card, "TOPLEFT", PAD - 4, -76)

	card.info = UI.Text(card, "note", "warn")
	card.info:SetWidth(INNER)
	card.free = O.Switch(card, function()
		local exempt = card.free.state == "on"
		for _, addon in ipairs(card.group.members) do State.SetExempt(addon.name, exempt) end
		api.Changed()
	end)
	card.freeText = UI.Text(card, "body")
	card.freeText:SetPoint("LEFT", card.free, "RIGHT", 10, 0)
	card.freeText:SetText(L["Profiles switch it"])
	card.all = UI.Button(card, L["All on"], function() api.Set(card.group.members, true) end)
	card.none = UI.Button(card, L["All off"], function() api.Set(card.group.members, false) end)
	card.all:SetWidth(INNER / 2 - 4)
	card.none:SetWidth(INNER / 2 - 4)

	function card.ShowCost()
		card.cost:SetShown(api.Measuring())
		card.cost:SetFormattedText(L["%.2f ms per frame"], api.Cost(card.group))
	end

	function card.Fill(group)
		card.group = group
		local members, y = group.members, -76
		local lead = members[1]
		card.title:SetText(State.Plain(group.title))
		O.Fit(card.title, INNER)
		if #members > 1 then
			card.state:SetFormattedText(L["%d of %d parts on"], group.on, #members)
		else
			card.state:SetText(L[api.IsOn(lead) and "Switched on" or "Switched off"])
		end
		card.ShowCost()

		card.parts:SetShown(#members > 1)
		if #members > 1 then
			local items = {}
			for _, addon in ipairs(members) do items[#items + 1] = { addon = addon } end
			card.parts.Set(items)
			y = y - math.min(#members, MOST) * ROW - 12
		end

		local missing, needs, shown = {}, {}, {}
		for _, addon in ipairs(members) do
			if addon.missing and not shown[addon.missing] then
				shown[addon.missing] = true
				missing[#missing + 1] = addon.missing
			end
			for _, dep in ipairs(#members == 1 and addon.deps or {}) do needs[#needs + 1] = dep end
		end
		local text = ""
		if #missing > 0 then
			text = L["needs %s, not installed"]:format(table.concat(missing, ", "))
		elseif #needs > 0 then
			text = L["needs %s"]:format(table.concat(needs, ", "))
		end
		card.info:SetText(text)
		card.info:SetTextColor(Style.Color(#missing > 0 and "warn" or "muted"))
		card.info:ClearAllPoints()
		card.info:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, y)
		if text ~= "" then y = y - card.info:GetStringHeight() - 14 end

		local exempt = true
		for _, addon in ipairs(members) do exempt = exempt and State.IsExempt(addon.name) end
		card.free:ClearAllPoints()
		card.free:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, y - 4)
		card.free.Set(exempt and "off" or "on")
		y = y - 32

		card.all:SetShown(#members > 1)
		card.none:SetShown(#members > 1)
		if #members > 1 then
			card.all:ClearAllPoints()
			card.all:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, y)
			card.none:ClearAllPoints()
			card.none:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, y)
			y = y - 40
		end
		card:SetHeight(-y + 10)
		card:Show()
	end
	return card
end
