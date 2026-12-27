-- For tools/preview.lua: bags-chars, bags-find
return function(G, K, M, look)
	local saved = dofile("tests/lib/stock.lua")(G)
	for key, own in pairs(saved) do if key ~= "addons" then KaelUIDB[key] = own end end
	for i, name in ipairs({ "Donnerhuf", "Mondblatt", "Tarisa" }) do KaelUIDB.Stock.chars["Player-1-" .. i] = { name = name, class = "PRIEST", time = G.now - 9000, bags = {} } end
	local items = KaelUIDB.Stock.chars["Player-1-B"].bags[1].items
	for i, id in ipairs({ 3, 7, 2, 6 }) do local t = G.things[id] items[7 + i] = { id = id, count = i, quality = t[2], icon = 1000 + id, name = t[1], link = "item:" .. id } end
	M.SaveStock()
	M.slotsOpen = false
	ToggleAllBags()
	M.ToggleOther()
	if look == "find" then
		M.other.owners[1]:Click()
		M.other.search:SetText("e")
		M.other.search:SetText("ei")
		M.other.search:GetScript("OnTextChanged")(M.other.search)
	end
	assert(#G.errors == 0, G.errors[1])
end
