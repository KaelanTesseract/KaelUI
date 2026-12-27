-- The collection for the preview: stable-card, -haze, -side, -pets, -toys, -looks, -sets
return function(G, K, M, look)
	dofile("tests/lib/mounts.lua")(G)
	local h = G.herd
	h.mounts = { { name = "Schwarzer Wolf", have = true, favorite = true, usable = true }, { name = "Brauner Kodo", have = true, usable = true }, { name = "Grauer Kodo", have = true, usable = true, active = true }, { name = "Smaragdraptor", have = true, new = true },
		{ name = "Türkiser Raptor", source = "Händler: Zjolnir|nZone: Durotar|nKosten: 80 Gold" }, { name = "Waldwolf", have = true, favorite = true }, { name = "Rotes Skelettpferd" }, { name = "Frostwolfheuler" } }
	h.pets = { a = { name = "Getigerte Katze", species = 1, usable = true, active = true }, b = { name = "Waldfrosch", species = 2, usable = true, alias = "Hüpfer", favorite = true }, c = { name = "Eule", species = 3, usable = true } }
	h.lost = { [9] = "Winziger Welpling" }
	h.toys = { [21] = { name = "Flugdrachen", have = true, usable = true, favorite = true }, [22] = { name = "Kugel der Täuschung", have = true, usable = true, cool = 600 }, [23] = { name = "Trommel" } }
	TRANSMOG_SOURCE_1, TRANSMOG_SOURCE_2, TRANSMOG_SOURCE_3 = "Boss", "Quest", "Händler"
	local names = { "Helm der Macht", "Kapuze des Sehers", "Roter Piratenhut", "Kettenhaube", "Krone der Erde", "Ledermütze" }
	for i, name in ipairs(names) do h.looks[100 + i] = { kind = 1, order = 10 - i, favorite = i == 1, new = i == 2, items = { { id = 1000 + i, name = name, type = i % 3 + 1 }, { id = 1100 + i, name = "Alter Helm", type = 2 } } } end
	h.sets = { { id = 9, name = "Schlachtrüstung der Macht", label = "Geschmolzener Kern", pieces = { [1001] = true, [1002] = true, [1003] = false, [1004] = true, [1005] = false, [1006] = false, [1101] = true, [1102] = false } }, { id = 8, name = "Der Elemente", label = "Dungeonset", pieces = { [1103] = true } }, { id = 7, name = "Der fünf Donner", pieces = { [1104] = false } } }
	K:GetDB("Windows").mounts = ({ haze = "haze", side = "side" })[look] or "card"
	SetCollectionsJournalShown(true)
	if look == "pickpets" or look == "picktoys" then
		CollectionsJournal:Hide()
		if look == "picktoys" then K:PickToy() else K:PickPet() end
		M.pick:ClearAllPoints()
		M.pick:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		return
	end
	if look == "pick" then
		CollectionsJournal:Hide()
		for i, name in ipairs({ "Schneller Braunwolf", "Schneller Grauwolf", "Weißer Kodo", "Violetter Raptor", "Elfenbeinraptor", "Schneller Holzwolf", "Schwarzer Kriegswolf", "Großer Kodo", "Teufelsross", "Todesstreitross" }) do h.mounts[20 + i] = { name = name, have = true, usable = i ~= 3 } end
		K:PickMount()
		M.pick:ClearAllPoints()
		M.pick:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		return
	end
	local page = ({ pets = 2, toys = 3, looks = 4, sets = 5 })[look]
	if page then M.mounts.pages[page]:Click() end
	for _ = 1, 5 do G.tick() end
	if look == "looks" then for _, row in ipairs(M.mounts.rows) do if row.own and row.name:GetText() == "Roter Piratenhut" then row:Click() break end end end
	assert(#G.errors == 0, G.errors[1])
end
