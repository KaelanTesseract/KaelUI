-- The guild bank for the preview: vault-card, -haze, -side, -kinds, -log
return function(G, K, M, look)
	dofile("tests/lib/vault.lua")(G)
	local v = G.vault
	v.money, v.limit, v.mayTake = 48123400, 500000, true
	local items, names = {}, { { "Großer Heiltrank", 0 }, { "Manatrank", 0 }, { "Runenstoff", 7 }, { "Schwarzer Lotus", 7 }, { "Arkanitbarren", 7 }, { "Hammer der Erde", 2 }, { "Schild der Ahnen", 4 }, { "Rezept: Fläschchen", 9 } }
	for i = 1, 61 do local n = names[i * 5 % 8 + 1] items[i] = { i, n[2] == 7 and 20 or n[2] == 0 and 5 or 1, n[2] == 2 and 4 or n[2] == 4 and 3 or n[2] == 9 and 2 or 1, n[1], n[2] } end
	v.tabs = { { name = "Tränke und Mats", see = true, put = true, left = 5, items = items, log = {
		{ "deposit", "Kael", "|cffffffff[Runenstoff]|r", 20, nil, nil, 0, 0, 2, 3 }, { "withdraw", "Sian'tsu", "|cffa335ee[Hammer der Erde]|r", 1, nil, nil, 0, 0, 0, 5 }, { "move", "Mirelle", "|cffffffff[Manatrank]|r", 5, 1, 2, 0, 0, 0, 0 } } },
		{ name = "Ausrüstung", see = true, put = true, left = 0, items = {} }, { name = "Rezepte", see = true, put = false, left = -1, items = {} } }
	local db = K:GetDB("Windows")
	db.vault, db.vaultKinds = ({ haze = "haze", side = "side" })[look] or "card", look == "kinds"
	G.openVault()
	if look == "log" then M.vault.pages[2]:Click() end
	for _ = 1, 3 do G.tick() end
	assert(#G.errors == 0, G.errors[1])
end
