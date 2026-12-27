-- Buys at vendors what one wants to carry: a list for each character, { { id, count }, ... }.
local _, Q = ...
local K = KaelUI
local L = K.L

function K:RestockList()
	local all, guid = K:GetShared("Restock"), UnitGUID("player")
	all[guid] = type(all[guid]) == "table" and all[guid] or {}
	return all[guid]
end

local function Want(id)
	for _, own in ipairs(K:RestockList()) do if own.id == id then return own.count end end
end

-- What really arrived: with full bags the game sells nothing.
local function Report(id, name, had, missing, price)
	local got = C_Item.GetItemCount(id) - had
	if got > 0 then K:Print(L["Restocked: %d of %s for %s."]:format(got, name, K.UI.Coins(math.floor(got * price + 0.5)))) end
	if got < missing then K:Print(L["Not all of %s could be bought."]:format(name)) end
end

local function Buy()
	local money, done = GetMoney(), {}
	for i = 1, GetMerchantNumItems() do
		local id = GetMerchantItemID(i)
		local want = id and not done[id] and Want(id)
		local had = want and C_Item.GetItemCount(id)
		local missing = want and want - had or 0
		local ware = missing > 0 and C_MerchantFrame.GetItemInfo(i)
		if ware and ware.isPurchasable and not ware.hasExtendedCost then
			done[id] = true
			local bundle = math.max(1, ware.stackCount)
			local bundles = math.ceil(missing / bundle)
			if ware.numAvailable >= 0 then bundles = math.min(bundles, ware.numAvailable) end
			if ware.price > 0 then bundles = math.min(bundles, math.floor(money / ware.price)) end
			local left, most = bundles * bundle, math.max(bundle, GetMerchantItemMaxStack(i))
			most = most - most % bundle
			while left > 0 do
				local now = math.min(left, most)
				BuyMerchantItem(i, now)
				left = left - now
			end
			money = money - bundles * ware.price
			C_Timer.After(2, function() K.Safe(Report, id, ware.name or "?", had, missing, ware.price / bundle) end)
		end
	end
end

-- (After selling and repairing, so that money is there.)
Q.On("MERCHANT_SHOW", "restock", function() C_Timer.After(0.5, function() K.Safe(function() if GetMerchantNumItems() > 0 then Buy() end end) end) end)
