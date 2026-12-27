-- Healing by click: choose a mouse button, then what it does alone and with Shift, Ctrl and Alt.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Group") then return end

local BUTTONS = { "Left button", "Right button", "Middle button", "Button 4", "Button 5" }
local ROWS = { { "", "Only the click" }, { "shift-", "Shift" }, { "ctrl-", "Ctrl" }, { "alt-", "Alt" }, { "ctrl-shift-", "Shift + Ctrl" }, { "alt-shift-", "Shift + Alt" },
	{ "alt-ctrl-", "Ctrl + Alt" } }

O.AddTab("clicks", L["Healing by click"], function(page)
	local choose = O.Rows(page, -44)
	page.button = 1
	local function Refresh() choose.Refresh() end

	choose.Add(L["Mouse button"], function()
		local list = {}
		for i, name in ipairs(BUTTONS) do
			local n = K:CountClicks(i)
			list[i] = { text = n > 0 and L[name] .. " (" .. n .. ")" or L[name], value = i }
		end
		return list
	end, function() return page end, "button", Refresh)
	for _, row in ipairs(ROWS) do
		local slot = setmetatable({}, {
			__index = function() return K:GetClick(row[1] .. page.button) end,
			__newindex = function(_, _, value) K:SetClick(row[1] .. page.button, value) end,
		})
		choose.Add(L[row[2]], function() return K:ClickChoices(row[1] .. page.button) end, function() return slot end, "value", Refresh)
	end
	choose.Add(L["Ranks in the list"], { { text = L["Only the highest"], value = false }, { text = L["All"], value = true } }, function() return K:GetDB("Group") end, "ranks", Refresh)
	local function Card() K:RedrawClickCard() end
	choose.Add(L["Card of my clicks"], { { text = L["Only with the key"], value = "key" }, { text = L["In combat"], value = "fight" }, { text = L["In a group"], value = "group" }, { text = L["Always"], value = "always" } }, function() return K:GetDB("Group") end, "card", Card)
	choose.Add(L["Look of the card"], { { text = L["Symbols and names"], value = "names" }, { text = L["Only symbols"], value = "icons" } }, function() return K:GetDB("Group") end, "cardLook", Card)
	choose.Add(L["Size of the card"], { { text = L["Small"], value = 0.65 }, { text = L["Medium"], value = 0.8 }, { text = L["Large"], value = 1 } }, function() return K:GetDB("Group") end, "cardScale", Card)
	page.drops = choose.drops

	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - 8)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["For the party and raid frames, for all characters of this class. A heal on the plain click moves target or menu to Shift. Two spells on one click: choose a macro with @mouseover."])
	page.clear = UI.Button(page, L["Clear all clicks"], function()
		if page.sure then K:ClearClicks() end
		page.sure = not page.sure
		page.clear.label:SetText(page.sure and L["Really clear all?"] or L["Clear all clicks"])
		Refresh()
	end)
	page.clear:SetWidth(O.INNER)
	page.clear:SetPoint("TOPLEFT", page, "TOPLEFT", 0, choose.y - 98)
	page.card = UI.Button(page, L["Show or hide the card now"], function() K:ToggleClickCard() end)
	page.card:SetWidth(O.INNER)
	page.card:SetPoint("TOPLEFT", page.clear, "BOTTOMLEFT", 0, -8)
	page.Refresh = function()
		page.sure = false
		page.clear.label:SetText(L["Clear all clicks"])
		Refresh()
	end
end)
