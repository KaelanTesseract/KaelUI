-- The auction house for the preview: market-<buy|goods|sell|mine>.
return function(G, K, M, page)
	local list = { { 911, "Runenstoff", 1, true, 100, 184000, 1250 }, { 912, "Traumblatt", 1, true, 80, 9800, 420 }, { 913, "Sonnengras", 1, true, 60, 4100, 611 }, { 914, "Arkankristall", 2, true, 900, 312000, 14 },
		{ 915, "Klinge der Dämmerung", 3, false, 12000, 895000, 2 }, { 916, "Elixier des Mungos", 1, true, 200, 28500, 96 }, { 917, "Schweres Leder", 1, true, 30, 2100, 340 }, { 918, "Schwarzer Diamant", 2, true, 1000, 41000, 22 },
		{ 919, "Umhang des Schattens", 2, false, 4100, 64000, 3 }, { 920, "Großer Heiltrank", 1, true, 70, 6200, 188 } }
	list[1][6] = 1840
	local today = math.floor(time() / 86400)
	G.money = 3127450
	for bag in pairs(G.bags) do for slot = #G.bags[bag], 1, -1 do G.bags[bag][slot] = nil end end
	for i, own in ipairs(list) do
		G.market[own[1]] = { own[2], own[3], own[4], own[5], own[1] == 915 and 2 or own[4] and (own[1] == 916 or own[1] == 920) and 0 or own[4] and 7 or 4 }
		G.things[own[1]] = { own[2], own[3], 7, 0 }
		G.found[i] = { own[1], own[6], own[7] }
		G.offers[own[1]] = { { own[6], 12 }, { own[6] + 100, 40 }, { own[6] + 100, 20, 20 }, { own[6] + 300, 75 }, { own[6] + 400, 8 }, { own[6] + 800, 200 }, { own[6] + 1100, 31 } }
	end
	G.offers[915] = { { 895000, 1, 0, 71, 640000, "[Klinge]", 2 }, { 950000, 1, 0, 72, 700000, "[Klinge]", 3 } }
	for slot, own in ipairs({ { 911, 60 }, { 913, 43 }, { 915, 1 }, { 917, 80 }, { 920, 12 } }) do G.bags[0][slot] = { id = own[1], count = own[2] } end
	for i, own in ipairs(list) do M.KeepPrice(own[1], own[6]) end
	local prices = KaelUIDB.Prices.auctions[(next(KaelUIDB.Prices.auctions))]
	for i, own in ipairs(list) do
		local usual = own[6] * ({ 1.3, 1, 0.75, 1.1, 1.25, 1 })[i % 6 + 1]
		prices[own[1]].days = { [today] = usual, [today - 1] = usual, [today - 2] = usual }
	end
	G.market[917][4], G.market[920][4] = 2600, 7000 -- (a vendor pays more)
	G.openMarket()
	K:GetShared("Pins")["917:0:0"], K:GetShared("Pins")["920:0:0"] = true, true
	local window = M.market
	AuctionCategories = {}
	for i, name in ipairs({ "Waffen", "Rüstung", "Behälter", "Verbrauchsmaterial", "Handwerkswaren", "Projektile", "Rezepte", "Questgegenstände", "Verschiedenes" }) do AuctionCategories[i] = { name = name, filters = { { classID = i } } } end
	local function kinds(...) local t = {} for i, name in ipairs({ ... }) do t[i] = { name = name, filters = { {} } } end return t end
	AuctionCategories[2].subCategories = kinds("Platte", "Schwere Rüstung", "Leder", "Stoff", "Relikt", "Verschiedenes")
	AuctionCategories[2].subCategories[4].subCategories = kinds("Kopf", "Schultern", "Brust", "Taille", "Beine", "Füße")
	local function row(i) return window.rows[i] end
	if page == "buy" or page == "goods" then
		window.search:SetText("")
		G.press(window.go)
		G.answer()
		if page == "buy" then for _, name in ipairs({ "Rüstung", "Stoff" }) do for _, line in ipairs(window.kinds) do if line.name.text == name then G.press(line) G.answer() break end end end end
		G.press(row(page == "goods" and 1 or 5), "LeftButton")
		G.answer()
		if page == "goods" then window.about.count:SetText("50") M.DrawMarket() end
	elseif page == "wish" then
		window.search:SetText("")
		G.press(window.go)
		G.answer()
		for i = 1, 8 do G.press(row(i), "RightButton") end
		G.press(window.tabs[2])
		G.answer()
		G.tick()
		C_Item.GetItemNameByID = function(id) return ({ [901] = "Dreamfoil", [902] = "Mountain Silversage", [3371] = "Empty Vial" })[id] or "Item " .. id end
		C_Item.GetItemIconByID = function(id) return id end
		local item = M.Favorites()[3].item
		M.PlanData().made[item] = { 1, 1, 13463, 2, 13465, 1, 3371, 1 }
		M.KeepPrice(13463, 900)
		M.KeepPrice(13465, 1100)
		G.press(row(3), "LeftButton")
		G.answer()
		window.about.count:SetText("20")
		M.DrawMarket()
		G.tick()
	elseif page == "sell" then
		G.press(window.tabs[3])
		G.press(row(2), "LeftButton")
		G.answer()
	else
		local function key(id) return { itemID = id, itemLevel = 0, itemSuffix = 0 } end
		G.owned = { { auctionID = 1, itemKey = key(912), status = 1, quantity = 20, buyoutAmount = 9800 }, { auctionID = 2, itemKey = key(911), status = 0, quantity = 60, buyoutAmount = 1900, timeLeftSeconds = 71000 },
			{ auctionID = 3, itemKey = key(913), status = 0, quantity = 40, buyoutAmount = 4000, timeLeftSeconds = 9000 } }
		G.myBids = { { auctionID = 4, itemKey = key(919), minBid = 52000, bidAmount = 50000, buyoutAmount = 64000, timeLeft = 1, bidder = "x" } }
		G.press(window.tabs[4])
		G.answer()
		G.press(window.check)
		G.answer()
		G.answer()
		G.press(row(4), "LeftButton")
	end
	G.tick()
end
