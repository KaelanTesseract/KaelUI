-- The bar and the guide of KaelUI_Fishing, for tools/preview.lua.
return function(G, K)
	for _, name in ipairs({ "bags", "supplies", "fishing" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	local f, F = G.fish, {}
	local FISH = { [6361] = "Roher Regenbogenflossenthunfisch", [6358] = "Öliger Schwarzmaulfisch", [6303] = "Roher Glitschhautmakrele", [6522] = "Deviatfisch", [6289] = "Roher Langzahnmatschschnapper", [6308] = "Roher Stoppelfühlerwels" }
	local ZONES = { [1413] = "Brachland", [1442] = "Steinkrallengebirge", [1434] = "Schlingendorntal", [1440] = "Eschental", [1411] = "Durotar" }
	C_Item.GetItemNameByID = function(id) return FISH[id] or "Gegenstand " .. id end
	C_Item.GetItemIconByID = function() return "Interface\\AddOns\\KaelUI\\media\\ui\\map_fish" end
	C_Map.GetMapInfo = function(map) return { name = ZONES[map] or "Gebiet " .. map, mapType = 3, parentMapID = 0 } end
	function K:LeadTo() end
	f.skill, f.map, f.lure = { 128, 150, 25 }, 1413, 522
	f.bags[6365], f.bags[6530], f.bags[6529], f.bags[8957], f.bags[5476] = 1, 4, 12, 3, 5
	f.fed = 512
	f.bags[7973], f.loots[7973] = 6, true
	G.H.loadModule("KaelUI_Fishing", F)
	KaelUIDB.FishLog = { [1413] = { casts = 30, seen = 23, items = { [6361] = 12, [6358] = 8, [6522] = 3 } } }
	K:GetDB("Fishing").quiet = 1
	K:ToggleFishing()
	F.session.seen = 23
	f.channel, f.out = 7731, GetTime() - 11
	G.W.update(0.3)
	F.DrawBar()
	if os.getenv("SIGNS") then -- (the hooks on a bare map)
		local map, sheet = WorldMapFrame, WorldMapFrame.ScrollContainer.Child
		map:SetSize(600, 400)
		map:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
		sheet:SetSize(600, 400)
		sheet:SetPoint("CENTER", map, "CENTER", 0, 0)
		local paper = sheet:CreateTexture(nil, "BACKGROUND")
		paper:SetColorTexture(0.62, 0.52, 0.36, 1)
		paper:SetAllPoints(sheet)
		local spot = { seen = 4, items = { [6361] = 4 } }
		KaelUIDB.FishSpots = { [1413] = { [F.SpotKey(0.2, 0.3)] = spot, [F.SpotKey(0.26, 0.36)] = spot } }
		KaelUIDB.FishOthers = { a = { last = 1, maps = { [1413] = { [F.SpotKey(0.5, 0.5)] = spot, [F.SpotKey(0.7, 0.4)] = spot } } }, b = { last = 1, maps = { [1413] = { [F.SpotKey(0.5, 0.5)] = spot } } } }
		map:Show()
		G.W.update(0.3)
	end
	if os.getenv("GUIDE") then
		local prices = { [6361] = 1250, [6358] = 2380, [6522] = 9900, [3820] = 1800, [6359] = 3100 }
		function K:AuctionPrice(id) if prices[id] then return prices[id], time() - 7200 end end
		C_Item.GetItemInfo = function(id) return "thing", nil, 1, 1, 1, "", "", 1, "", 1, 8 end
		K:ToggleFishGuide()
		if os.getenv("DEAR") then F.guide.dear:Click() end
	end
end
