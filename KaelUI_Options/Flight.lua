-- Flights: whether they are shown, how, and a preview.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("QoL") then return end

local VIEWS = { { "bar", "Only the small bar" }, { "cinema", "Cinema" }, { "line", "Flight line" }, { "map", "Living map" }, { "compass", "Compass" }, { "name", "Big name" },
	{ "clouds", "Through the clouds" }, { "sun", "Arc of the sun" }, { "stars", "Constellation" }, { "wind", "Wind" }, { "book", "Travel book" } }

O.AddTab("flight", L["Flight"], function(page)
	local function DB() return K:GetDB("QoL") end
	local function Note(y, text)
		local note = UI.Text(page, "note", "muted")
		note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y)
		note:SetWidth(O.INNER - 50)
		note:SetText(text)
	end
	local name = UI.Text(page, "body")
	name:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -44)
	name:SetText(L["Show the flight time"])
	Note(-64, L["A route's time is learned on its first flight."])
	O.Mark(page, L["Show the flight time"], -44)
	page.switch = O.Switch(page, function()
		DB().flights = not DB().flights
		page.Refresh()
	end)
	page.switch:SetPoint("TOPRIGHT", page, "TOPRIGHT", -2, -48)
	local rows = O.Rows(page, -116)
	local views = {}
	for i, view in ipairs(VIEWS) do views[i] = { text = L[view[2]], value = view[1] } end
	rows.Add(L["View"], views, DB, "view", function()
		K:RedrawFlight()
		page.Refresh()
	end)
	rows.Add(L["Interface comes back"], { { text = L["With windows only"], value = "windows" }, { text = L["With whispers too"], value = "whispers" },
		{ text = L["With the mouse too"], value = "mouse" } }, DB, "back")
	page.drops = rows.drops
	page.show = UI.Button(page, L["Show the preview"], function() K:ShowFlight() end, true)
	page.show:SetWidth(O.INNER)
	page.show:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	Note(rows.y - 60, L["A click ends the preview."] .. " " .. L["Everything else fades out during a flight. In a fight, for invitations and for ready checks it always comes back."])
	function page.Refresh()
		page.switch.Set(DB().flights and "on" or "off")
		page.show:SetShown(DB().view ~= "bar")
		rows.Refresh()
	end
end)
