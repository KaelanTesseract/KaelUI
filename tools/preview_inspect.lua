-- Another player for the preview.
return function(G, K, M, look)
	dofile("tests/lib/people.lua")(G)
	dofile("tests/lib/inspect.lua")(G)
	local names = { "Kopfputz der Ahnen", "Halskette der Flut", "Schultern des Sturms", "Hemd", "Brustplatte der Quellen", "Gürtel der Tiefe", "Beinschützer der Ahnen", "Stiefel des Nebels", "Armschienen der Flut", "Handschuhe der Heilung",
		"Ring der Gezeiten", "Siegel des Kreises", "Talisman der Ruhe", "Auge der Tiefe", "Umhang der Morgenröte", "Hammer der Erde", "Schild der Ahnen", "Totem der Flut" }
	local gear = {}
	for i, name in ipairs(names) do gear[i] = { name, i % 3 == 0 and 3 or 4, 58 + i % 9, charm = (i == 5 or i == 9 or i == 10 or i == 15) and i or nil } G.stats[name] = { ITEM_MOD_STAMINA_SHORT = 6 + i, ITEM_MOD_INTELLECT_SHORT = 4 + i } end
	gear[5].says, gear[9].says, gear[10].says, gear[15].says = "+4 alle Werte", "+24 Heilung", "+30 Heilung", "+70 Rüstung"
	G.stats[names[16]].ITEM_MOD_STRENGTH_SHORT = 0
	for slot, own in pairs(G.gear) do G.stats[own[1]] = { ITEM_MOD_STAMINA_SHORT = 11, ITEM_MOD_INTELLECT_SHORT = 9, ITEM_MOD_STRENGTH_SHORT = 4 } end
	G.other = { name = "Sian'tsu", class = "Schamane", file = "SHAMAN", level = 60, guild = "Nachtwache", members = 84, average = 62.7, gear = gear, honor = { 3, 1284, 0 } }
	K:GetDB("Windows").inspect = look
	G.openInspect()
	assert(#G.errors == 0, G.errors[1])
end
