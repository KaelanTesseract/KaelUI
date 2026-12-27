-- The game's other windows: a switch for each group of them.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Skins") then return end

local ROW, TOP = 34, -98

O.AddTab("skins", L["The game's windows"], function(page)
	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -44)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["These windows stay the game's, in the colours of KaelUI. If one looks wrong, switch it off here."])

	page.switches = {}
	local list = K:SkinList()
	for i, window in ipairs(list) do
		local key = window[1]
		local y = TOP - (i - 1) * ROW
		local name = UI.Text(page, "body")
		name:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y)
		name:SetText(L[window[2]])
		O.Mark(page, L[window[2]], y)
		local switch = O.Switch(page, function()
			local db = K:GetDB("Skins")
			db[key] = not db[key]
			K:SkinChanged()
			page.stale = true
			page.Refresh()
		end)
		switch:SetPoint("TOPRIGHT", page, "TOPRIGHT", -2, y + 2)
		page.switches[key] = switch
	end
	page.reload = UI.Button(page, L["Load the interface anew"], function() ReloadUI() end)
	page.reload:SetWidth(O.INNER)
	page.reload:SetPoint("TOPLEFT", page, "TOPLEFT", 0, TOP - #list * ROW - 8)
	page.hint = UI.Text(page, "note", "warn")
	page.hint:SetPoint("TOPLEFT", page.reload, "BOTTOMLEFT", 4, -8)
	page.hint:SetWidth(O.INNER - 8)
	page.hint:SetText(L["A window that was switched off gets the game's look back when the interface is loaded anew."])
	function page.Refresh()
		for key, switch in pairs(page.switches) do switch.Set(K:GetDB("Skins")[key] and "on" or "off") end
		page.hint:SetShown(page.stale == true)
	end
end)
