-- Our windows: a look for each, or the game's own window.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Windows") then return end

O.AddTab("windows", L["Windows"], function(page)
	local choose = O.Rows(page, -44, 35)
	local function Row(label, key, choices) choose.Add(label, choices, function() return K:GetDB("Windows") end, key, function() K:RedrawWindows() if K.SkinChanged then K:SkinChanged() end end) end
	local function Looks(card, side, haze)
		return { { text = card, value = "card" }, { text = side, value = "side" }, { text = haze, value = "haze" }, { text = L["The game's"], value = "game" } }
	end
	choose.Head(L["For all windows"])
	Row(L["Side panel at"], "edge", { { text = L["Left edge"], value = "left" }, { text = L["Right edge"], value = "right" } })
	local scales = {}
	for _, n in ipairs({ 80, 90, 100, 115 }) do scales[#scales + 1] = { text = n .. " %", value = n / 100 } end
	Row(L["Size of the windows"], "scale", scales)
	choose.Head(L["Buying and selling"])
	Row(L["Vendor"], "vendor", Looks(L["Card"], L["Side panel"], L["Haze"]))
	Row(L["Auction house"], "market", { { text = L["List with buying beside"], value = "card" }, { text = L["The game's"], value = "game" } })
	Row(L["Auto full scan"], "marketScan", { { text = L["At every visit"], value = true }, { text = L["No"], value = false } })
	Row(L["Space bar at auctions"], "marketSpace", { { text = L["Posts and goes on"], value = true }, { text = L["No"], value = false } })
	if CraftmansHelper then Row("Craftman's Helper", "writs", { { text = L["Joined with KaelUI"], value = true }, { text = L["No"], value = false } }) end
	Row(L["Trainer"], "trainer", { { text = L["Card"], value = "card" }, { text = L["The game's"], value = "game" } })
	Row(L["Professions"], "crafts", { { text = L["List with the recipe beside"], value = "card" }, { text = L["The game's"], value = "game" } })
	choose.Head(L["Loot and quests"])
	Row(L["Loot"], "loot", Looks(L["List at the mouse"], L["Pictures at the mouse"], L["Lines at the edge"]))
	Row(L["Rolling for loot"], "rolls", Looks(L["Card"], L["Side panel"], L["Haze"]))
	Row(L["Quests and talk"], "talk", Looks(L["Card"], L["Side panel"], L["Subtitles"]))
	Row(L["Space bar in quests"], "space", { { text = L["Goes on"], value = true }, { text = L["Jumps"], value = false } })
	Row(L["Map and quest log"], "map", { { text = L["Map with the quests beside"], value = "list" }, { text = L["Large map, quests on it"], value = "cover" }, { text = L["Quest book with a map"], value = "book" }, { text = L["The game's"], value = "game" } })
	Row(L["Flight points on the map"], "flights", { { text = L["All, the known ones green"], value = "all" }, { text = L["The game's"], value = "game" } })
	choose.Head(L["My character"])
	Row(L["Character"], "character", Looks(L["Card"], L["Side panel"], L["Haze"]))
	Row(L["Spells, talents"], "spells", { { text = L["Card"], value = "card" }, { text = L["Side panel"], value = "side" }, { text = L["Pictures with words beside"], value = "tiles" }, { text = L["The game's"], value = "game" } })
	Row(L["Collection"], "mounts", Looks(L["Card"], L["Side panel"], L["Haze"]))
	if K:GetModule("Map") then
		choose.Add(L["Symbols at the map"], { { text = L["When the mouse is there"], value = true }, { text = L["Always"], value = false } }, function() return K:GetDB("Map") end, "fold", function() K:RedrawMountButton() end)
		choose.Add(L["Mount button at the map"], { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }, function() return K:GetDB("Map") end, "mounts", function() K:RedrawMountButton() end)
		choose.Add(L["Pet button at the map"], { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }, function() return K:GetDB("Map") end, "pets", function() K:RedrawMountButton() end)
		choose.Add(L["Toy button at the map"], { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }, function() return K:GetDB("Map") end, "toys", function() K:RedrawMountButton() end)
		choose.Add(L["Layer button at the map"], { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }, function() return K:GetDB("Map") end, "layer", function() K:RedrawMountButton() end)
	end
	Row(L["Transmogrify"], "mog", Looks(L["Card"], L["Side panel"], L["Haze"]))
	Row(L["Legacy (achievements)"], "legacy", Looks(L["Card"], L["Side panel"], L["Haze"]))
	Row(L["Macros"], "macros", Looks(L["Card"], L["Side panel"], L["Haze"]))
	choose.Head(L["Other people"])
	Row(L["Friends and guild"], "people", { { text = L["List with words beside"], value = "profile" }, { text = L["One wide list"], value = "tabs" }, { text = L["Side panel, all in one"], value = "side" }, { text = L["The game's"], value = "game" } })
	Row(L["Group finder"], "groups", Looks(L["Card"], L["Side panel"], L["Haze"]))
	Row(L["Group at the edge"], "party", { { text = L["Card"], value = "card" }, { text = L["Haze"], value = "haze" }, { text = L["The game's"], value = "game" } })
	Row(L["Ready check"], "ready", { { text = L["Card with all names"], value = "card" }, { text = L["Haze with all names"], value = "haze" }, { text = L["Numbers, and who is not ready"], value = "short" }, { text = L["The game's"], value = "game" } })
	Row(L["Other players"], "inspect", Looks(L["Card"], L["Side panel"], L["Haze"]))
	Row(L["Guild bank"], "vault", Looks(L["Card"], L["Side panel"], L["Haze"]))
	Row(L["Calendar"], "calendar", Looks(L["Card"], L["Side panel"], L["Haze"]))
	page.drops = choose.drops

	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - 8)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["Drag the windows by their top edge to move them. Rolling, the lines of the loot and the subtitles are moved with /kui move."])
	page.back = UI.Button(page, L["Back to their places"], function() K:ResetWindows() end)
	page.back:SetWidth(O.INNER / 2 - 4)
	page.back:SetPoint("TOPLEFT", page, "TOPLEFT", 0, choose.y - 58)
	page.example = UI.Button(page, L["Example: ready check"], function() K:ShowReadyExample() end)
	page.example:SetWidth(O.INNER / 2 - 4)
	page.example:SetPoint("TOPLEFT", page.back, "TOPRIGHT", 8, 0)
	page.Refresh = choose.Refresh
end)
