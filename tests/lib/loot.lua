-- A vendor, loot and rolls like the game's. Load bags.lua first.
return function(G)
	dofile(debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "ready.lua")(G) -- (every window suite needs it)
	dofile(debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "party.lua")(G)
	local H, W = G.H, G.W
	MAX_ITEM_COST, LE_LOOT_FILTER_ALL, LE_LOOT_FILTER_CLASS = 3, 1, 2
	Enum.LootSlotType = { None = 0, Item = 1, Money = 2, Currency = 3 }
	Enum.EncounterLootDropRollState = { NeedMainSpec = 0, NeedOffSpec = 1, Transmog = 2, Greed = 3, NoRoll = 4, Pass = 5 }
	local function note(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	local function call(name) return function(...) note(name, ...) end end
	G.tip = G.tip or {}
	local tip = GameTooltip or W.CreateFrame("GameTooltip", "GameTooltip", UIParent)
	GameTooltip = tip
	for _, name in ipairs({ "SetMerchantItem", "SetBuybackItem", "SetLootItem", "SetLootCurrency", "SetLootRollItem" }) do
		tip[name] = function(_, i) assert(i, name .. " without a number") G.tip[#G.tip + 1] = name .. " " .. i end
	end
	tip.SetOwner = tip.SetOwner or function() end
	GameTooltip_ShowCompareItem = function(t) assert(t == tip) end
	local function quality(id) return G.things[id][2] end
	C_Item.GetItemQualityByID = function(link) for id, t in pairs(G.things) do if t[1] == link then return t[2] end end end
	C_Item.GetItemCount = function() return 7 end
	-- ---- the vendor: G.wares = { { id, price, count, left, usable, cost = { {texture, value} } } } ----
	G.wares, G.sold, G.filter, G.repairing = {}, {}, 2, false
	local merchant = W.CreateFrame("Frame", "MerchantFrame", UIParent)
	merchant:Hide()
	C_MerchantFrame.GetItemInfo = function(i)
		local w = assert(G.wares[i], "no such ware")
		return { name = G.things[w[1]][1], texture = 1000 + w[1], price = w[2], stackCount = w[3] or 1, numAvailable = w[4] or -1, isPurchasable = true,
			isUsable = w[5] ~= false, hasExtendedCost = w.cost ~= nil, isQuestStartItem = false }
	end
	C_MerchantFrame.IsMerchantItemRefundable = function(i) return not G.wares[i].final end
	C_MerchantFrame.GetMerchantCurrencies = function() return G.currencies or {} end
	C_CurrencyInfo = { GetCurrencyInfo = function(id) return { iconFileID = 300 + id, quantity = 12 } end }
	CurrencyContainerUtil = { GetCurrencyContainerInfo = function(id, count, name, texture, q) return "Marke " .. id, texture, count, q end }
	function GetMerchantNumItems() return #G.wares end
	function GetMerchantItemLink(i) return G.things[G.wares[i][1]][1] end
	function GetMerchantItemMaxStack(i) return C_Item.GetItemMaxStackSizeByID(G.wares[i][1]) end
	function GetMerchantItemCostInfo(i) return G.wares[i].cost and #G.wares[i].cost or 0 end
	function GetMerchantItemCostItem(i, n) local c = G.wares[i].cost[n] if c then return c[1], c[2], "Marke", nil end end
	function CanAffordMerchantItem(i) if G.wares[i][2] > G.money then return false end return true end
	BuyMerchantItem, BuybackItem, PickupMerchantItem = call("buy"), call("buyback"), call("drop")
	function GetMerchantFilter() return G.filter end
	function SetMerchantFilter(f) G.filter = f end
	function GetNumBuybackItems() return #G.sold end
	function GetBuybackItemInfo(i) local s = G.sold[i] if s then return G.things[s[1]][1], 1000 + s[1], s[2], s[3] or 1, 0, true, false end end
	function GetBuybackItemLink(i) return G.things[G.sold[i][1]][1] end
	function CanGuildBankRepair() return G.guildPays == true end
	function InRepairMode() return G.repairing end
	function ShowRepairCursor() G.repairing = true end
	function HideRepairCursor() G.repairing = false end
	C_Cursor = { GetCursorItem = function() return { IsBagAndSlot = function() return true end, GetBagAndSlot = function() return 0, 1 end } end }
	C_Container.GetContainerItemPurchaseInfo = function() return G.refundable and {} or nil end
	C_PlayerInteractionManager = { ClearInteraction = function(kind)
		if kind == Enum.PlayerInteractionType.Merchant then note("leave") merchant:Hide() end
	end }
	-- ---- loot: G.lying = { [slot] = { id, count } | { money = "12 Silber" } } ----
	local frame = W.CreateFrame("Frame", "LootFrame", UIParent)
	frame:Hide()
	local looting = false
	function GetNumLootItems() return G.lying and #G.lying or 0 end
	function GetLootSlotType(i) local l = G.lying[i] return l and (l.money and 2 or 1) or 0 end
	function GetLootSlotInfo(i)
		local l = G.lying[i]
		if not l or l.taken then return end
		if l.money then return 133, l.money, 0, nil, 0, false, false, nil, nil, true end
		return 1000 + l[1], G.things[l[1]][1], l[2] or 1, nil, quality(l[1]), l.locked or false, G.things[l[1]][3] == 12, nil, nil, false
	end
	function GetLootSlotLink(i) return G.things[G.lying[i][1]][1] end
	function G.loot(lying, auto)
		G.lying, looting = lying, true
		frame:Show()
		W.fireEvent("LOOT_OPENED", auto or false, false)
	end
	function LootSlot(i)
		assert(looting, "loot from nothing")
		note("loot", i)
		if G.lying[i].stuck then return end
		G.lying[i].taken = true
		W.fireEvent("LOOT_SLOT_CLEARED", i)
		for _, l in ipairs(G.lying) do if not l.taken then return end end
		CloseLoot()
	end
	function CloseLoot()
		if not looting then return end
		looting = false
		frame:Hide()
		W.fireEvent("LOOT_CLOSED")
	end
	function GetCursorPosition() return 500, 400 end
	-- ---- rolls: G.rolling = { [id] = { thing, need, greed, transmog } } ----
	G.rolling = {}
	W.CreateFrame("Frame", "GroupLootContainer", UIParent)
	for i = 1, 4 do W.CreateFrame("Frame", "GroupLootFrame" .. i, UIParent) end -- (only anchored to the container, not in it)
	function GetActiveLootRollIDs() local ids = {} for id in pairs(G.rolling) do ids[#ids + 1] = id end table.sort(ids) return ids end
	function GetLootRollItemInfo(id)
		local r = G.rolling[id]
		if not r then return end
		return 1000 + r[1], G.things[r[1]][1], 1, quality(r[1]), false, r[2], r[3], false, 0, 0, 0, nil, r[4] or false
	end
	function GetLootRollItemLink(id) return G.rolling[id] and (G.rolling[id].link or G.things[G.rolling[id][1]][1]) end
	function GetLootRollTimeLeft() return 30000 end
	RollOnLoot = call("roll")
	C_Loot = { GetLootRollDuration = function() return 60000 end }
	LOOT_ROLL_YOU_WON_NO_SPAM_NEED = "|HlootHistory:%d|h[Loot]|h: You (Need - %d, Main-Spec) Won: %s"
	LOOT_ROLL_WON_NO_SPAM_GREED = "|HlootHistory:%1$d|h[Loot]|h: %2$s gets %4$s (\"Greed\" - %3$d)" -- (numbered, as in Russian)
	LOOT_ROLL_ROLLED_NEED = "|HlootHistory:%d|h[Loot]|h: Need Roll - %d for %s by %s"
	LOOT_ROLL_ALL_PASSED = "|HlootHistory:%d|h[Loot]|h: Everyone passed on: %s"
	LOOT_ROLL_YOU_WON = "|HlootHistory:%d|h[Loot]|h: You won: %s"
	LOOT_ROLL_WON = "|HlootHistory:%d|h[Loot]|h: %s won: %s"
	C_LootHistory = { GetSortedInfoForDrop = function() return G.drop end }
	function G.roll(id, thing, need, greed, transmog)
		G.rolling[id] = { thing, need, greed, transmog, link = G.links }
		W.fireEvent("START_LOOT_ROLL", id, 60000)
	end
end
