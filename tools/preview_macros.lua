-- For tools/preview.lua: macros-card, -haze, -icons
return function(G, K, M, look)
	G.general = { { "Beasts", 1, "" }, { "Heal", 1, "#showtooltip\n/cast [@mouseover,help,nodead][] Healing Wave" }, { "Mount", 1, "" }, { "Purge", 1, "" }, { "Shocks", 1, "" }, { "Trinkets", 1, "" } }
	function M.Book() local own = {} for i = 1, 70 do own[i] = { icon = i } end return { own } end
	K:GetDB("Windows").macros = look == "haze" and "haze" or "card"
	G.openMacros()
	M.macros.rows[2]:Click()
	if look == "icons" then M.macros.symbol:Click() end
	local function Fill(icon, i) icon:SetColorTexture(0.25 + i % 5 * 0.1, 0.3 + i % 3 * 0.1, 0.5 - i % 4 * 0.08, 1) icon.texture = nil end
	for i, row in ipairs(M.macros.rows) do Fill(row.icon, i) end
	for i, cell in ipairs(M.macros.cells) do Fill(cell.icon, i) end
	Fill(M.macros.symbol.icon, 2)
	assert(#G.errors == 0, G.errors[1])
end
