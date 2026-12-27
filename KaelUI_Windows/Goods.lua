-- What a vendor has, what it costs, and buying it.
local _, M = ...
local K = KaelUI
local L = K.L
local UI = K.UI

local DEAR = 1500000 -- (from this price on the game asks first; so do we)

function M.Picture(texture, count) return ("|T%s:14:14:0:0:64:64:5:59:5:59|t %d"):format(tostring(texture), count) end

-- What it costs besides money: pictures with numbers.
local function Extra(index)
	local parts = {}
	if GetMerchantItemCostInfo(index) > 0 then
		for i = 1, MAX_ITEM_COST do
			local texture, value = GetMerchantItemCostItem(index, i)
			if texture then parts[#parts + 1] = M.Picture(texture, value) end
		end
	end
	return table.concat(parts, "  ")
end

local function Ware(index)
	local info = C_MerchantFrame.GetItemInfo(index)
	if not info then return end
	local name, texture, left = info.name, info.texture, info.numAvailable
	if info.currencyID then name, texture, left = CurrencyContainerUtil.GetCurrencyContainerInfo(info.currencyID, left, name, texture, nil) end
	local link = GetMerchantItemLink(index)
	return { index = index, name = name or "", texture = texture, left = left, link = link, count = info.stackCount, price = info.price,
		quality = link and C_Item.GetItemQualityByID(link),
		extra = info.hasExtendedCost and Extra(index) or "",
		usable = info.isPurchasable and info.isUsable,
		can = CanAffordMerchantItem(index) ~= false,
		ask = info.hasExtendedCost or info.price >= DEAR or not C_MerchantFrame.IsMerchantItemRefundable(index) }
end

local function Sold(index)
	local name, texture, price, count, left, usable = GetBuybackItemInfo(index)
	if not name then return end
	local link = GetBuybackItemLink(index)
	return { index = index, back = true, name = name, texture = texture, left = -1, link = link, count = count, price = price,
		quality = link and C_Item.GetItemQualityByID(link), extra = "", usable = usable, can = price <= GetMoney() }
end

-- page: "buy" or "back" (what was sold last comes first).
function M.Goods(page)
	local list = {}
	if page == "back" then
		for i = GetNumBuybackItems(), 1, -1 do list[#list + 1] = Sold(i) end
	else
		for i = 1, GetMerchantNumItems() do list[#list + 1] = Ware(i) end
	end
	return list
end

-- Money and the rest, for `times` lots of it. short: gold and silver are enough.
function M.Cost(ware, times, short)
	local price = ware.price * (times or 1)
	if short and price >= 10000 then price = price - price % 100 end
	local coins = (price > 0 or ware.extra == "") and UI.Coins(price) or ""
	local extra = ware.extra
	if times and times > 1 then extra = extra:gsub("|t (%d+)", function(n) return "|t " .. n * times end) end
	return coins .. (coins ~= "" and extra ~= "" and "  " or "") .. extra
end

-- How many lots of it go in one purchase: as many as make a stack, as there are, and as the money allows.
function M.Most(ware)
	local lot = math.max(1, ware.count)
	local most = math.floor((GetMerchantItemMaxStack(ware.index) or lot) / lot)
	if ware.left > 0 then most = math.min(most, ware.left) end
	if ware.price > 0 then most = math.min(most, math.floor(GetMoney() / ware.price)) end
	if ware.extra ~= "" then
		for i = 1, MAX_ITEM_COST do
			local texture, value, link, currency = GetMerchantItemCostItem(ware.index, i)
			if texture and link and not currency and value > 0 then
				most = math.min(most, math.floor(C_Item.GetItemCount(link, false, false, true) / value))
			end
		end
	end
	return math.max(1, most)
end

function M.Buy(ware, times)
	if ware.back then return BuybackItem(ware.index) end
	if times and times > 1 then BuyMerchantItem(ware.index, times * math.max(1, ware.count)) else BuyMerchantItem(ware.index) end
end

-- A thing dropped on the window is sold, as on the game's; not one that could still be given back for what it cost.
function M.SellHeld()
	if not CursorHasItem() then return end
	local place = C_Cursor.GetCursorItem()
	if place and place:IsBagAndSlot() then
		local bag, slot = place:GetBagAndSlot()
		if C_Container.GetContainerItemPurchaseInfo(bag, slot, false) then
			return K:Print(L["That can still be given back for its full price. Right-click it in the bags."])
		end
	end
	PickupMerchantItem(0)
end
