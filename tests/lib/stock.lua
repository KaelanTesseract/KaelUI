-- Two other characters and a guild bank, as they were written down on other days.
return function(G)
	local function thing(id, count) local t = G.things[id] return { id = id, count = count, quality = t[2], icon = 1000 + id, name = t[1], link = "item:" .. id } end
	return { addons = { chars = { ["Player-1-B"] = { name = "Bea Moonleaf", class = "DRUID" } } }, Gold = { ["Player-1-B"] = { money = 123456 } },
		Stock = { chars = {
			["Player-1-B"] = { name = "Bea", realm = "Realm", class = "DRUID", time = G.now - 7200, bags = { { id = 0, name = "Backpack", size = 16, plain = true, items = { thing(1, 4), thing(5, 12), [6] = thing(4, 1) } } }, worn = { { id = 1, name = "Worn", size = 19, items = { [1] = thing(7, 1) } } } },
			["Player-1-C"] = { name = "Cid", realm = "Realm", class = "MAGE", time = G.now - 86400 * 5, bags = { { id = 0, name = "Backpack", size = 16, plain = true, items = { thing(3, 1) } } } } },
			guilds = { ["Friends-Realm"] = { name = "Friends", time = G.now - 600, bags = { { id = 1, name = "Potions", size = 98, plain = true, items = { thing(1, 40), [3] = thing(1, 10) } } } } } },
		banks = { ["Player-1-B"] = { time = G.now - 3600 * 9, bags = { { id = 6, name = "Bank", size = 12, plain = true, items = { thing(1, 20), thing(2, 3) } } } } } }
end
