-- Bags: shelf or side panel, what is shown together, sizes.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Bags") then return end

O.AddTab("bags", L["Bags"], function(page)
	local choose = O.Rows(page, -44)
	local function Row(label, key, choices) choose.Add(label, choices, function() return K:GetDB("Bags") end, key, function() K:RedrawBags() end) end
	choose.Head(L["The window"])
	Row(L["Look"], "look", { { text = L["Shelf"], value = "shelf" }, { text = L["Side panel"], value = "side" } })
	choose.Head(L["What is in it"])
	Row(L["Same stacks"], "together", { { text = L["As one, with the total"], value = true }, { text = L["Each by itself"], value = false } })
	Row(L["Order"], "view", { { text = L["By kind"], value = "groups" }, { text = L["By bag"], value = "bags" }, { text = L["All together"], value = "all" } })
	local columns, sizes, minutes = {}, {}, { { text = L["Never"], value = 0 } }
	for _, n in ipairs({ 6, 8, 10, 12, 14 }) do columns[#columns + 1] = { text = tostring(n), value = n } end
	for _, n in ipairs({ 26, 30, 36, 42 }) do sizes[#sizes + 1] = { text = L["%d pixels"]:format(n), value = n } end
	for _, n in ipairs({ 5, 15, 30, 60 }) do minutes[#minutes + 1] = { text = L["%d minutes"]:format(n), value = n } end
	local scales = {}
	for _, n in ipairs({ 0.7, 0.85, 1, 1.15 }) do scales[#scales + 1] = { text = ("%d %%"):format(n * 100 + 0.5), value = n } end
	Row(L["Size of the window"], "scale", scales)
	Row(L["Slots in a row"], "columns", columns)
	Row(L["Size of the slots"], "size", sizes)
	Row(L["New things glow"], "fresh", minutes)
	Row(L["Show BoE"], "binds", { { text = L["Show"], value = true }, { text = L["Hide"], value = false } })
	Row(L["Disenchant button"], "dust", { { text = L["Click: one thing"], value = "one" }, { text = L["Click: the list"], value = "list" }, { text = L["Hide"], value = "off" } })
	Row(L["Bank window"], "bank", { { text = "KaelUI", value = true }, { text = L["The game's"], value = false } })
	page.drops = choose.drops

	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - 8)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["Drag the shelf by its top edge to move it."])
	page.back = UI.Button(page, L["Back to its place"], function() K:ResetBags() end)
	page.back:SetWidth(O.INNER)
	page.back:SetPoint("TOPLEFT", page, "TOPLEFT", 0, choose.y - 36)
	page.Refresh = choose.Refresh
end)
