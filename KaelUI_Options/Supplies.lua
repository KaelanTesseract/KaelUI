-- The bar of consumables: what is on it, how it looks and when it fades.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Supplies") then return end

O.AddTab("supplies", L["Consumables"], function(page)
	local rows = O.Rows(page, -96)
	local function DB() return K:GetDB("Supplies") end
	local function Redraw() K:RedrawSupplies() end
	page.choose = UI.Button(page, L["Choose the kinds"], function() K:ChooseSupplies() end, true)
	page.choose:SetWidth(O.INNER)
	page.choose:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -44)
	local across = {}
	for _, n in ipairs({ 1, 2, 3, 4, 6, 8, 12 }) do across[#across + 1] = { text = tostring(n), value = n } end
	rows.Add(L["In a row"], across, DB, "across", Redraw)
	local sizes = {}
	for _, n in ipairs({ 0.8, 0.9, 1, 1.1, 1.25, 1.5 }) do sizes[#sizes + 1] = { text = ("%d %%"):format(n * 100 + 0.5), value = n } end
	rows.Add(L["Size"], sizes, DB, "size", function() K:ResizeSupplies() end)
	rows.Add(L["Fades out"], O.WHEN, DB, "fade")
	rows.Add(L["Still visible"], O.VISIBLE, DB, "alpha")
	rows.Add(L["Fade after"], O.After(), DB, "delay")
	page.drops = rows.drops
	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, rows.y - 8)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["Every character has a bar of its own. /kui move shifts it. A right click uses bandages on yourself."])
	page.Refresh = rows.Refresh
end)
