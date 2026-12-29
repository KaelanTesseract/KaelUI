-- What things cost: remembered from what the auction house and the vendors show anyway (nothing is searched for).
local _, M = ...
local K = KaelUI

local CUT = 0.95 -- (what the auction house leaves of a sale)
local DAY, DAYS = 86400, 14
local auctions, vendors -- [item] = { copper, when, days = { [day] = the cheapest of it } }, for this realm; [item] = copper

local function Tables()
	if not auctions then
		local shared = K:GetShared("Prices")
		local realm = GetRealmName()
		shared.auctions = shared.auctions or {}
		shared.auctions[realm] = shared.auctions[realm] or {}
		shared.vendors = shared.vendors or {}
		auctions, vendors = shared.auctions[realm], shared.vendors
	end
	return auctions, vendors
end

local function Keep(item, price)
	if not price or price <= 0 then return end
	local own = Tables()[item] or {}
	Tables()[item] = own
	own[1], own[2] = price, time()
	local days, today = own.days or {}, math.floor(time() / DAY)
	own.days = days
	days[today] = math.min(days[today] or price, price)
	for day in pairs(days) do if day <= today - DAYS then days[day] = nil end end
end
M.KeepPrice = Keep

-- What it usually costs: the middle of the cheapest of each day; and how many days that is.
function M.UsualOf(item)
	local own = Tables()[item]
	if not own or not own.days then return end
	local list = {}
	for _, price in pairs(own.days) do list[#list + 1] = price end
	table.sort(list)
	local n = #list
	if n == 0 then return end
	return n % 2 == 1 and list[(n + 1) / 2] or (list[n / 2] + list[n / 2 + 1]) / 2, n
end

-- What disenchanting it brings, on average (known only with the free data addon, see Missing.lua).
function M.DustOf(item)
	local own = M.RecipeData("DisenchantItems", item)
	local parts = own and M.RecipeData("DisenchantProfiles", own[1])
	if not parts then return end
	local worth = 0
	for _, part in ipairs(parts) do
		local price = M.PriceOf(part[1])
		if not price then return end
		worth = worth + part[2] * (part[3] + part[4]) / 2 * price
	end
	return worth
end

local function Found(results)
	local best = {} -- (one thing may come several times, once for each item level)
	for _, own in ipairs(results or {}) do
		local item, price = own.itemKey.itemID, own.minPrice
		if (own.itemKey.itemSuffix or 0) == 0 and price and price > 0 then best[item] = math.min(best[item] or price, price) end
	end
	for item, price in pairs(best) do Keep(item, price) end
end

local function Merchant()
	local _, known = Tables()
	for i = 1, GetMerchantNumItems() do
		local own, link = C_MerchantFrame.GetItemInfo(i), GetMerchantItemLink(i)
		local item = link and C_Item.GetItemInfoInstant(link)
		if item and own and own.price > 0 and not own.hasExtendedCost and own.numAvailable == -1 then known[item] = own.price / math.max(1, own.stackCount) end
	end
end

-- What one costs to get, and when an auction showed it (nil: a vendor always has it).
function M.PriceOf(item)
	local seen, known = Tables()
	if known[item] then return known[item] end
	if seen[item] then return seen[item][1], seen[item][2] end
end

function M.SeenPrice(item)
	local seen = Tables()[item]
	if seen then return seen[1], seen[2] end
end

-- The same for the other modules (the fishing guide).
function K:AuctionPrice(item) return M.SeenPrice(item) end

function M.SaleOf(item, count)
	local seen = Tables()[item]
	if seen then return seen[1] * count * CUT, seen[2] end
end

function M.StartPrices()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "COMMODITY_SEARCH_RESULTS_UPDATED", "MERCHANT_SHOW" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, own) K.Safe(function()
		if event == "MERCHANT_SHOW" then return Merchant() end
		if event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then return Found(C_AuctionHouse.GetBrowseResults()) end
		if event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then return Found(own) end
		local first = C_AuctionHouse.GetNumCommoditySearchResults(own) > 0 and C_AuctionHouse.GetCommoditySearchResultInfo(own, 1)
		if first then Keep(own, first.unitPrice) end
	end) end)
end
