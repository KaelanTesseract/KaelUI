-- The view while the player is away: whether, which one, what ends it, and a look at it.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Away") then return end

O.AddTab("away", L["Away"], function(page)
	local function DB() return K:GetDB("Away") end
	local rows = O.Rows(page, -44)
	rows.Head(L["While you are away"])
	rows.Add(L["Away screen"], { { text = L["On"], value = true }, { text = L["Off"], value = false } }, DB, "on", function()
		K:RedrawAway()
		page.Refresh()
	end)
	rows.Add(L["View"], { { text = L["Campfire"], value = "fire" }, { text = L["Cover"], value = "cover" }, { text = L["Ghost wolf in the stars"], value = "wolf" }, { text = L["Film of the world"], value = "film" },
		{ text = L["Your day"], value = "day" } }, DB, "look", function()
		K:RedrawAway()
		page.Refresh()
	end)
	rows.Add(L["What ends it"], { { text = L["Mouse, click or key"], value = true }, { text = L["Only a click or key"], value = false } }, DB, "mouse")
	page.drops = rows.drops
	page.show = UI.Button(page, L["Show the preview"], function() K:ShowAway() end, true)
	page.show:SetWidth(O.INNER)
	page.show:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, rows.y - 60)
	note:SetWidth(O.INNER - 50)
	note:SetText(L["A click ends the preview."] .. " " .. L["It comes by itself once the game marks you as away, never in a fight. Invitations, ready checks and the like end it."])
	page.Refresh = rows.Refresh
end)
