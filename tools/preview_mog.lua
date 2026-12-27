-- For tools/preview.lua: mog-card, -haze, -sets, -times, -name (the models themselves are the game's: grey figures here)
return function(G, K, M, look)
	local mog = G.mog
	for i, name in ipairs({ "Raid night", "Fishing", "Ghost Wolf", "Winter Veil" }) do mog.outfits[i + 2] = { outfitID = i + 2, name = name, icon = 1002 + i } end
	for i = 1, 34 do mog.looks[1][4 + i] = { 1100 + i, 11000 + i, "Helmet " .. i, 2 } end
	for i = 1, 9 do mog.sets[2 + i] = { setID = 10 + i, name = "Dungeon set " .. i, collected = i < 3, favorite = i == 2, uiOrder = i } end
	function GetMoney() return 1234567 end
	K:GetDB("Windows").mog = look == "haze" and "haze" or "card"
	G.openMog()
	local window = M.mog
	if look == "card" or look == "haze" then window.looks[4]:GetScript("OnClick")(window.looks[4], "LeftButton") end
	if look == "sets" or look == "times" then window.tabs[look]:Click() end
	if look == "name" then window.outfits[2]:GetScript("OnClick")(window.outfits[2], "RightButton") end
	G.tick()
	local function Fill(icon, i) icon:SetColorTexture(0.25 + i % 5 * 0.1, 0.3 + i % 3 * 0.1, 0.5 - i % 4 * 0.08, 1) icon.texture = nil end
	for _, pool in ipairs({ window.outfits, window.slots, window.icons }) do for i, one in ipairs(pool) do Fill(one.icon, i) end end
	local function Body(model, width, height)
		local body = model:CreateTexture(nil, "ARTWORK")
		body:SetColorTexture(0.45, 0.47, 0.5, 0.35)
		body:SetSize(width, height)
		body:SetPoint("CENTER", model, "CENTER", 0, 0)
	end
	Body(window.figure, 110, 380)
	for _, card in ipairs(window.looks) do Body(card.model, 44, 60) end
	for _, card in ipairs(window.sets) do Body(card.model, 46, 150) end
	assert(#G.errors == 0, G.errors[1])
end
