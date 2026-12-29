-- Professions for the preview: craft-<list|profit|enchant>.
return function(G, K, M, page)
	G.jobs = { { "Alchemie", 1, 274, 300, 171, spells = { { 21, "Alchemie", 6, true } } }, { "Verzauberkunst", 3, 212, 225, 333, spells = { { 31, "V", 7, true }, { 32, "Entzaubern", 8 } } },
		{ "Kochkunst", 3, 150, 225, 185, spells = { { 41, "K", 7, true }, { 42, "Lagerfeuer", 9 } } }, { "Erste Hilfe", 3, 180, 225, 129, spells = { { 51, "E", 7, true } } } }
	G.categories = { "Tränke", "Elixiere", "Transmutation" }
	local things = { { 501, "Großer Manatrank" }, { 502, "Großer Heiltrank" }, { 503, "Trank der freien Aktion" }, { 504, "Elixier des Mungos", 2 }, { 505, "Elixier der Riesen" }, { 506, "Arkanitbarren", 2 },
		{ 507, "Unverwundbarkeitstrank", 2 }, { 508, "Elixier der Weisen" }, { 601, "Sonnengras" }, { 602, "Khadgars Schnurrbart" }, { 603, "Kristallphiole" }, { 604, "Thoriumbarren" }, { 605, "Arkankristall", 2 } }
	for _, t in ipairs(things) do G.goods2[t[1]] = { t[2], t[3] or 1 } end
	local function craft(id, name, hard, kind, count, item, needs, more)
		local own = { id = id, name = name, hard = hard, category = kind, count = count, item = item, needs = needs }
		for k, v in pairs(more or {}) do own[k] = v end
		G.crafts[#G.crafts + 1] = own
	end
	local herbs = { { 601, 2 }, { 602, 1 }, { 603, 1 } }
	craft(1, "Großer Manatrank", 1, 1, 4, 501, herbs, { text = "Stellt 900 bis 1500 Mana wieder her." })
	craft(2, "Großer Heiltrank", 1, 1, 7, 502, herbs)
	craft(3, "Trank der freien Aktion", 2, 1, 0, 503, herbs)
	craft(4, "Elixier des Mungos", 0, 2, 2, 504, herbs, { favorite = true })
	craft(5, "Elixier der Riesen", 2, 2, 3, 505, herbs)
	craft(6, "Transmutieren: Arkanit", 0, 3, 1, 506, { { 604, 1 }, { 605, 1 } }, { wait = 70000 })
	craft(7, "Begrenzter Unverwundbarkeitstrank", 1, 1, 0, 507, herbs)
	craft(8, "Elixier der Weisen", 3, 2, 12, 508, herbs)
	G.have = { [601] = 9, [602] = 4, [603] = 11, [604] = 3, [605] = 1 }
	if page == "enchant" then
		G.crafts = {}
		craft(1, "Brust - Große Werte", 0, 1, 5, nil, { { 601, 4 }, { 605, 1 } }, { enchant = true, text = "Verzaubert ein Brustteil dauerhaft, sodass alle Werte um 4 erhöht werden.", tool = { "Runenverzierte Arkanitrute", true } })
		G.categories = { "Brust" }
		G.openLine = 333
	else G.openLine = 171 end
	local prices = {}
	for id, price in pairs({ [501] = 14500, [502] = 9800, [503] = 21000, [504] = 48000, [505] = 7600, [506] = 390000, [507] = 65000, [601] = 2400, [602] = 3100, [604] = 5200, [605] = 280000 }) do
		prices[#prices + 1] = { itemKey = { itemID = id }, minPrice = price }
	end
	G.auctions = prices
	G.W.fireEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
	KaelUIDB.Prices.vendors[603] = 380
	G.openCrafts()
	G.tick()
	local window = M.crafts
	if page == "plan" then -- (PLAN=line:skill, PLAN_NAMES=a file with the names; the prices are made up)
		local names = dofile(os.getenv("PLAN_NAMES"))
		local line, rank = (os.getenv("PLAN") or "197:112"):match("(%d+):(%d+)")
		G.jobs = { { ({ ["197"] = "Tailoring", ["164"] = "Blacksmithing", ["333"] = "Enchanting" })[line] or "Alchemy", 1, tonumber(rank), 150, tonumber(line), spells = {} }, { "Cooking", 3, 150, 225, 185, spells = {} } }
		C_Item.GetItemNameByID = function(id) return names.items[id] end
		C_Spell.GetSpellName = function(id) return names.spells[id] end
		C_Item.GetItemCount = function(id) return (id * 7) % 5 == 0 and 24 or 0 end
		C_Map.GetMapInfo = function(map) return { name = ({ [1453] = "Stormwind City", [1454] = "Orgrimmar", [1455] = "Ironforge" })[map] or "Stranglethorn Vale" } end
		C_Map.GetBestMapForUnit = C_Map.GetBestMapForUnit or function() return 1454 end
		C_Item.GetItemIconByID = function(id) return id end
		math.randomseed(5)
		local data, had = M.PlanData(), {}
		for _, r in ipairs(data.recipes[tonumber(line)]) do
			for j = 1, #r[5], 2 do
				local item = r[5][j]
				if not had[item] and not data.sold[item] and item % 11 ~= 0 then had[item] = true M.KeepPrice(item, math.random(80, 500) + r[2] * 6) end
			end
			local own = data.goods[r[6]]
			if own and own[5] == 0 and not had[r[6]] and r[6] % 3 > 0 then M.KeepPrice(r[6], own[1] * 2 + 100) end
		end
		for id = 10938, 11178 do if not had[id] and names.items[id] then M.KeepPrice(id, 900 + id % 7 * 300) end end
		window:Hide()
		W = G.W
		W.fireEvent("AUCTION_HOUSE_SHOW")
		M.TogglePlan(tonumber(line))
		for _ = 1, 20 do G.tick() end
		if M.plan.goals[#M.plan.goals] then M.plan.goals[math.min(3, #M.plan.goals)]:Click() end
		for _ = 1, 20 do G.tick() end
		GameTooltip:Hide()
		assert(#G.errors == 0, G.errors[1])
		return
	end
	if page == "profit" then window.chips.profit:Click() end
	for _, row in ipairs(window.rows) do
		if row.recipe and row.recipe.id == 1 then row:Click("LeftButton") end
	end
	if page == "missing" then
		G.goods2[509] = { "Fläschchen der obersten Macht", 2 }
		G.recipeData = { Recipes = { [70] = { 171, { 265, 280, 290, 300 }, { 601, 2, 603, 1 }, { 508, 1 }, 900 }, [71] = { 171, { 250, 265, 280, 295 }, { 601, 3, 602, 1 }, { 505, 1 }, false }, [72] = { 171, { 300, 315, 322, 330 }, { 601, 10 }, { 509, 1 }, 901 }, [74] = { 171, { 285, 300, 310, 320 }, { 602, 3 }, { 501, 1 }, false } },
			RecipeNames = { [70] = "Elixier der Dämonentötung", [71] = "Großer Arkanschutztrank", [72] = "Fläschchen der obersten Macht", [74] = "Trank der Reinigung" }, RecipeMeta = {}, Trainers = { [71] = { { 5, 9000, 250 } }, [74] = { { 5, 13500, 285 } } },
			Npcs = { [5] = { "Whuut", "H", { "Orgrimmar", 1454, 56, 33 } }, [7] = { "Schattenschmied", false, { "Teufelswald", 1448, 38, 59 } }, [8] = { "Nina Lichthauch", false, { "Brennende Steppe", 1428, 65, 24 } } },
			Drops = { [900] = { { 7, 1.5 } }, [901] = { { 7, 0.4 } } }, Sellers = { [900] = { 8 } }, PolestarSources = { [900] = { { "w", 50, 60 } } } }
		window.chips.missing:Click()
		for _, row in ipairs(window.rows) do if row.recipe and row.recipe.id == 70 then row:Click("LeftButton") end end
	end
	GameTooltip:Hide()
	assert(#G.errors == 0, G.errors[1])
	if os.getenv("MOST") then
		getmetatable(UIParent:CreateFontString()).__index.GetStringHeight = function(own) -- (about: how the words will wrap)
			local _, letters = (own.text or ""):gsub("[^\128-\191]", "")
			return letters == 0 and 0 or math.ceil(letters / ((own.width or 400) / (own.font[2] * 0.4))) * own.font[2] * 1.2
		end
		G.jobs[#G.jobs + 1] = { "Kürschnerei", 2, 289, 300, 393, spells = {} }
		G.jobs[#G.jobs + 1] = { "Angeln", 3, 210, 225, 356, spells = {} }
		C_Item.GetItemNameByID = function(id) return ({ [12709] = "Pip's Skinner", [273054] = "Cartilage Shapers" })[id] or "Item " .. id end
		C_Spell.GetSpellName = function() return "Enchant Gloves - Advanced Skinning" end
		GetInventoryItemID = function() end
		C_Item.GetItemCount = function() return 0 end
		GetInventoryItemLink = function(_, slot) return slot == 10 and "|Hitem:1:8210:|h[x]|h" or nil end
		M.crafts.most:Click()
		for _, chip in ipairs(M.mostPanel.chips) do if chip.line == tonumber(os.getenv("MOST")) then chip:Click() end end
	end
end
