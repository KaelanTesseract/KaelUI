-- The auction house: searching, buying, posting, taking back and the full scan. The windows are in MarketWindow.lua.
-- The game answers one question at a time; what has to wait does so here. Money moves only after a click.
local _, M = ...
local K = KaelUI
local L = K.L

local CUT = 0.95
local LOST, TRIES = 12, 4 -- (seconds after which an answer of the full scan counts as lost; how often it is asked again)
local NAME_FIRST = { { sortOrder = 0, reverseSort = false }, { sortOrder = 1, reverseSort = false } } -- (by price, then name)
M.NAME_FIRST = NAME_FIRST
local BUYOUT_FIRST = { { sortOrder = 4, reverseSort = false }, { sortOrder = 3, reverseSort = false } }

local waiting -- the search that waits for its turn
local checks = {} -- the item keys whose prices are still to be asked for; or what else can wait, as a function
local others = {} -- [key's name] = { the cheapest of the others, when }
local deal, post -- what is being bought; what the game wants confirmed before it goes up
local owed -- the scan of this visit was broken off by a search: it is made up for later
local scan, AskScan -- a full scan: { best = { [item] = price }, count, asked = when, wants = the next page }; asks for that page
local said, bad -- the last word about buying and posting

local function Say(text, wrong)
	said, bad = text, wrong
	M.MarketChanged()
end
function M.MarketSaid() return said, bad end
function M.HushMarket() said = nil end
M.SayMarket = Say

local function KeyName(key) return key.itemID .. ":" .. (key.itemLevel or 0) .. ":" .. (key.itemSuffix or 0) end
M.KeyName = KeyName

local function Ready()
	if C_AuctionHouse.IsThrottledMessageSystemReady() then return true end
	Say(L["The auction house is busy. Click again in a moment."], true)
end

-- ---- asking -------------------------------------------------------------------------------------------------------------------------------
local function Next()
	if not C_AuctionHouse.IsThrottledMessageSystemReady() then return end
	if waiting then
		local own = waiting
		waiting = nil
		return own()
	end
	if scan and scan.wants then return AskScan() end
	local key = table.remove(checks, 1)
	if type(key) == "function" then key() elseif key then C_AuctionHouse.SendSearchQuery(key, BUYOUT_FIRST, true) end
end

local function Ask(fn)
	waiting = fn
	Next()
end

function M.Queue(fn) -- (after what already waits)
	table.insert(checks, 1, fn)
	Next()
end

-- Somebody else asks now: a scan would lose its pages.
function M.BreakScan()
	owed = owed or scan and scan.auto
	M.StopScan()
end

-- M.browsing: whose answer the game's search holds, "buy", "favorites" or "game" (its own favourites).
-- ask: words, low, high, filters = { [number] = true }, category.
function M.SearchMarket(ask)
	M.BreakScan()
	said = nil
	local filters = {}
	for filter in pairs(ask.filters) do filters[#filters + 1] = filter end
	table.sort(filters)
	Ask(function()
		M.browsing = "buy"
		C_AuctionHouse.SendBrowseQuery({ searchString = ask.words or "", sorts = NAME_FIRST, minLevel = ask.low, maxLevel = ask.high, filters = filters, itemClassFilters = ask.category and ask.category.filters })
	end)
end

function M.AskOffers(key)
	Ask(function() C_AuctionHouse.SendSearchQuery(key, BUYOUT_FIRST, true) end)
end

function M.AskOwned()
	Ask(function()
		C_AuctionHouse.QueryOwnedAuctions(NAME_FIRST)
		table.insert(checks, 1, function() C_AuctionHouse.QueryBids(NAME_FIRST, {}) end)
	end)
end

function M.MoreFound()
	if not C_AuctionHouse.HasFullBrowseResults() and C_AuctionHouse.IsThrottledMessageSystemReady() then C_AuctionHouse.RequestMoreBrowseResults() end
end

-- ---- answers ---------------------------------------------------------------------------------------------------------------------------------
local function Thing(key, entry)
	local info = C_AuctionHouse.GetItemKeyInfo(key, false)
	entry.key, entry.item, entry.id = key, key.itemID, KeyName(key)
	entry.name, entry.icon, entry.quality = info and info.itemName or "...", info and info.iconFileID, info and info.quality
	entry.commodity = info and info.isCommodity
	return entry
end

local function Share(entry) -- (how it compares with the usual price)
	local usual, days = M.UsualOf(entry.item)
	entry.usual, entry.share = usual, usual and days > 1 and entry.price and entry.price > 0 and entry.price / usual or nil
	return entry
end

function M.Thing(key, entry) return Share(Thing(key, entry)) end

function M.Found()
	local list = {}
	for _, own in ipairs(C_AuctionHouse.GetBrowseResults()) do
		list[#list + 1] = Share(Thing(own.itemKey, { count = own.totalQuantity, price = own.minPrice, mine = own.containsOwnerItem }))
	end
	return list
end

-- What is on offer of one thing: { price, count, mine }, for single pieces also { id, bid, left, link, level }.
function M.Offers(key)
	local list, info = {}, C_AuctionHouse.GetItemKeyInfo(key, false)
	if info and info.isCommodity then
		local at = {}
		for i = 1, C_AuctionHouse.GetNumCommoditySearchResults(key.itemID) do
			local own = C_AuctionHouse.GetCommoditySearchResultInfo(key.itemID, i)
			local same = own and at[own.unitPrice]
			if same then
				same.count, same.mine = same.count + own.quantity, same.mine + own.numOwnerItems
			elseif own then
				same = { price = own.unitPrice, count = own.quantity, mine = own.numOwnerItems }
				at[own.unitPrice], list[#list + 1] = same, same
			end
		end
		table.sort(list, function(a, b) return a.price < b.price end) -- (the game's own order isn't always by price)
		return list, true
	end
	for i = 1, C_AuctionHouse.GetNumItemSearchResults(key) do
		local own = C_AuctionHouse.GetItemSearchResultInfo(key, i)
		if own then
			list[#list + 1] = { id = own.auctionID, price = own.buyoutAmount, bid = own.minBid, now = own.bidAmount, count = own.quantity, mine = own.containsOwnerItem and own.quantity or 0,
				left = own.timeLeft, link = own.itemLink, leads = own.bidder == UnitGUID("player") }
		end
	end
	return list, false
end

function M.MoreOffers(key)
	if not C_AuctionHouse.HasFullItemSearchResults(key) and C_AuctionHouse.IsThrottledMessageSystemReady() then C_AuctionHouse.RequestMoreItemSearchResults(key) end
end

-- What so many cost, the cheapest first and without one's own; and how many there are.
function M.CostOf(offers, count)
	local cost, got, all = 0, 0, 0
	for _, own in ipairs(offers) do
		local free = own.count - own.mine
		local take = math.min(free, count - got)
		cost, got, all = cost + take * own.price, got + take, all + free
	end
	return cost, got, all
end

local function Learn(key)
	local best, mine
	for _, own in ipairs((M.Offers(key))) do
		if own.price then
			if own.count > own.mine then best = math.min(best or own.price, own.price) end
			if own.mine > 0 then mine = math.min(mine or own.price, own.price) end
		end
	end
	others[KeyName(key)] = { price = best, mine = mine, when = time() }
	if best and (key.itemSuffix or 0) == 0 then M.KeepPrice(key.itemID, best) end
end

function M.OthersOf(key) return others[KeyName(key)] end

-- ---- buying ------------------------------------------------------------------------------------------------------------------------------------
-- total: what the button said. The game names its price; only if that is no higher the sale goes through at once.
function M.BuyGoods(item, count, total)
	if deal and deal.item == item and deal.count == count and deal.asks then
		deal.asks = nil
		return C_AuctionHouse.ConfirmCommoditiesPurchase(item, count)
	end
	if GetMoney() < total then return Say(L["You don't have enough gold."], true) end
	if not Ready() then return end
	deal = { item = item, count = count, total = total }
	C_AuctionHouse.StartCommoditiesPurchase(item, count)
	Say(L["Buying..."])
end

function M.DealAsks() return deal and deal.asks and deal or nil end

function M.DropDeal()
	if deal then C_AuctionHouse.CancelCommoditiesPurchase() end
	deal = nil
end

function M.BidOn(offer, amount)
	if GetMoney() < amount then return Say(L["You don't have enough gold."], true) end
	if not Ready() then return end
	C_AuctionHouse.PlaceBid(offer.id, amount)
	Say(offer.price == amount and L["Buying..."] or L["Bidding..."])
end

-- ---- selling --------------------------------------------------------------------------------------------------------------------------------------
-- The kinds of things in their order, as in the bags; by the game's item classes. What fits nowhere is "Miscellaneous".
local KINDS = { { "Consumables", 0 }, { "Quest", 12 }, { "Weapons", 2 }, { "Armor", 4 }, { "Ammunition", 6, 11 }, { "Reagents", 5 }, { "Trade goods", 3, 7, 8 }, { "Recipes", 9 }, { "Bags", 1 }, { "Miscellaneous" } }
local kindOf = {}
for i, kind in ipairs(KINDS) do for n = 2, #kind do kindOf[kind[n]] = i end end
M.KindCount = #KINDS
function M.KindOf(item) return kindOf[(select(6, C_Item.GetItemInfoInstant(item)))] or #KINDS end
function M.KindName(i) return L[KINDS[i][1]] end

function M.Pin(id)
	local pins = K:GetShared("Pins") -- (for all characters)
	pins[id] = not pins[id] or nil
end

function M.SellThings()
	local list, by, pins = {}, {}, K:GetShared("Pins")
	for bag = 0, NUM_BAG_SLOTS + 1 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local place = info and ItemLocation:CreateFromBagAndSlot(bag, slot)
			if place and C_AuctionHouse.IsSellItemValid(place, false) then
				local key = C_AuctionHouse.GetItemKeyFromItem(place)
				local name = KeyName(key)
				local own = by[name]
				if own then own.count = own.count + info.stackCount
				else
					local seen = M.OthersOf(key)
					own = Thing(key, { count = info.stackCount, place = place, price = seen and seen.price or (M.SeenPrice(key.itemID)) })
					own.name, own.icon, own.quality = info.itemName or own.name, info.iconFileID, info.quality
					own.commodity = C_AuctionHouse.GetItemCommodityStatus(place) == Enum.ItemCommodityStatus.Commodity
					own.kind, own.pinned = M.KindOf(key.itemID), pins[name]
					by[name], list[#list + 1] = own, Share(own)
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.kind ~= b.kind then return a.kind < b.kind end
		if a.name == b.name then return a.id < b.id end
		return a.name < b.name
	end)
	return list
end

function M.Rounded(price)
	if C_AuctionHouse.SupportsCopperValues() then return math.max(1, math.floor(price)) end
	return math.max(100, math.ceil(price / 100) * 100)
end

-- A price to begin with, and why it is that one.
function M.SuggestPrice(thing)
	local seen = M.OthersOf(thing.key)
	local least = C_AuctionHouse.SupportsCopperValues() and 1 or 100
	if seen and seen.mine and (not seen.price or seen.mine <= seen.price) then return seen.mine, L["Yours is the cheapest: the same price."] end
	if seen and seen.price then return math.max(least, seen.price - least), L["Just under the cheapest."] end
	if thing.usual then return M.Rounded(thing.usual), L["Nobody else sells it: the usual price."] end
	local vendor = select(11, C_Item.GetItemInfo(thing.item)) or 0
	return vendor > 0 and M.Rounded(vendor * 1.5) or nil, L["No price known yet."]
end

function M.DepositFor(thing, count, duration)
	if thing.commodity then return C_AuctionHouse.CalculateCommodityDeposit(thing.item, duration, count) or 0 end
	return C_AuctionHouse.CalculateItemDeposit(thing.place, duration, count) or 0
end

-- (Something else may lie in its place by now.)
local function Lies(thing, place) return place:IsValid() and KeyName(C_AuctionHouse.GetItemKeyFromItem(place)) == thing.id end
function M.SellCount(thing) return Lies(thing, thing.place) and C_AuctionHouse.GetAvailablePostCount(thing.place) or 0 end
function M.Earned(price, count) return price * count * CUT end

-- What a vendor pays for one, if that is more than the auction house leaves of its price; or nil.
function M.VendorMore(thing, price)
	price = price or thing.price
	local vendor = select(11, C_Item.GetItemInfo(thing.item)) or 0
	return price and price > 0 and price * CUT < vendor and vendor or nil
end

-- Why it should be looked at once more, or nil.
function M.SellDoubt(thing, price)
	local vendor = M.VendorMore(thing, price)
	if vendor then return L["A vendor pays more: %s each."], vendor end
	local seen = M.OthersOf(thing.key)
	local least = seen and seen.price or thing.usual
	if least and price < least / 2 then return L["That is less than half of what others ask: %s."], least end
end

function M.PostThing(thing, count, price, duration, bid)
	if post then -- (the game asked to look again)
		local own = post
		post = nil
		if own.id ~= thing.id or not Lies(thing, own.place) then return Say(L["It moved in your bags. Click it again."], true) end
		if own.commodity then return C_AuctionHouse.ConfirmPostCommodity(own.place, own.duration, own.count, own.price) end
		return C_AuctionHouse.ConfirmPostItem(own.place, own.duration, own.count, own.bid, own.price)
	end
	if not Lies(thing, thing.place) then return Say(L["It moved in your bags. Click it again."], true) end
	if GetMoney() < M.DepositFor(thing, count, duration) then return Say(L["You don't have enough gold for the deposit."], true) end
	if not Ready() then return end
	local asks
	if thing.commodity then asks = C_AuctionHouse.PostCommodity(thing.place, duration, count, price)
	else asks = C_AuctionHouse.PostItem(thing.place, duration, count, bid, price) end
	if asks then
		post = { id = thing.id, place = thing.place, commodity = thing.commodity, duration = duration, count = count, bid = bid, price = price }
		return Say(L["The game wants you to look at the price again. Click once more to post it."], true)
	end
	Say(L["Posting..."])
end
function M.PostAsks() return post ~= nil end
function M.DropPost() post = nil end

-- ---- one's own -------------------------------------------------------------------------------------------------------------------------------------
function M.OwnAuctions()
	local sold, running, bids = {}, {}, {}
	for _, own in ipairs(C_AuctionHouse.GetOwnedAuctions()) do
		local entry = Thing(own.itemKey, { auction = own.auctionID, count = own.quantity, price = own.buyoutAmount or own.bidAmount, bid = own.bidAmount, bidder = own.bidder, left = own.timeLeftSeconds, link = own.itemLink })
		if own.status == 1 then
			entry.sold = true
			sold[#sold + 1] = entry
		else
			local seen = others[entry.id]
			entry.checked = seen ~= nil
			entry.under = seen and seen.price and entry.price and seen.price < entry.price and entry.price - seen.price or nil
			running[#running + 1] = entry
		end
	end
	for _, own in ipairs(C_AuctionHouse.GetBids()) do
		bids[#bids + 1] = Thing(own.itemKey, { auction = own.auctionID, count = 1, price = own.bidAmount or own.minBid, buyout = own.buyoutAmount, least = own.minBid, band = own.timeLeft, link = own.itemLink, isBid = true,
			leads = own.bidder == UnitGUID("player") })
	end
	return sold, running, bids
end

function M.CheckOwned()
	checks = {}
	local had = {}
	local _, running = M.OwnAuctions()
	for _, own in ipairs(running) do
		if not had[own.id] then had[own.id], checks[#checks + 1] = true, own.key end
	end
	Next()
end
function M.ChecksLeft() return #checks end

function M.TakeBack(entry)
	if not C_AuctionHouse.CanCancelAuction(entry.auction) then return Say(L["This one can't be taken back."], true) end
	if GetMoney() < C_AuctionHouse.GetCancelCost(entry.auction) then return Say(L["You don't have enough gold."], true) end
	if not Ready() then return end
	C_AuctionHouse.CancelAuction(entry.auction)
	Say(L["Taking it back..."])
end

-- ---- the full scan ---------------------------------------------------------------------------------------------------------------------------------------
-- A search for nothing in particular finds everything; the game hands it over page by page, the next one when asked.
local function AskPage()
	if not scan then return end
	scan.wants = false
	scan.asked = GetTime()
	if scan.first then C_AuctionHouse.RequestMoreBrowseResults()
	else C_AuctionHouse.SendBrowseQuery({ searchString = "", sorts = NAME_FIRST, filters = {} }) end
end
AskScan = AskPage

function M.StopScan(words)
	if not scan then return end
	scan = nil
	Say(words or L["Full scan stopped."], words ~= nil)
end

-- An answer can get lost: then ask again, and give up after some tries.
local function Watch(own)
	C_Timer.After(5, function() K.Safe(function()
		if scan ~= own then return end
		if GetTime() - (own.asked or own.since) > LOST then
			own.tries = own.tries + 1
			if own.tries > TRIES then return M.StopScan(L["The auction house doesn't answer. Try the full scan again later."]) end
			own.asked, own.since, own.wants = nil, GetTime(), true
			Next()
		end
		Watch(own)
	end) end)
end

function M.FullScan()
	if scan then return M.StopScan() end
	scan = { best = {}, count = 0, tries = 0, since = GetTime(), wants = true }
	Say(L["Full scan running..."])
	Next()
	Watch(scan)
end

-- The one of each visit.
function M.AutoScan()
	if scan or not M.DB().marketScan then return end
	owed, M.browsing = false, nil
	M.FullScan()
	scan.auto = true
end
function M.OwedScan() if owed then M.AutoScan() end end

local function ScanPage(results)
	if not scan or not scan.asked then return end
	for _, own in ipairs(results) do
		local item, price = own.itemKey.itemID, own.minPrice
		if (own.itemKey.itemSuffix or 0) == 0 and price and price > 0 then scan.best[item] = math.min(scan.best[item] or price, price) end
	end
	scan.first, scan.count, scan.tries, scan.asked, scan.since = true, scan.count + #results, 0, nil, GetTime()
	if not C_AuctionHouse.HasFullBrowseResults() then
		scan.wants = true
		M.MarketChanged()
		return Next()
	end
	local n = 0
	for item, price in pairs(scan.best) do
		M.KeepPrice(item, price)
		n = n + 1
	end
	scan, owed = nil, false
	K:GetShared("Prices").scanned = time()
	Say(L["Full scan done: %d prices."]:format(n))
	M.FavoritesAfterScan()
end

function M.Scanned() return scan and scan.count end
function M.LastScan() return K:GetShared("Prices").scanned end

-- ---- what the game says -----------------------------------------------------------------------------------------------------------------------------------
local ERRORS = { [0] = "You don't have enough gold.", [1] = "Someone bid more.", [3] = "That is your own auction.", [4] = "Somebody was faster: it is gone.", [7] = "The auction house is busy. Click again in a moment.",
	[8] = "The auction house can't be reached right now.", [11] = "The bid is too low.", [12] = "There are not that many left.", [24] = "You have as many favorites as the game allows.", [25] = "Somebody was faster: it is gone." }

local SAYS = {
	COMMODITY_PRICE_UPDATED = function(_, total)
		if not deal then return end
		if total <= deal.total then return C_AuctionHouse.ConfirmCommoditiesPurchase(deal.item, deal.count) end
		deal.total, deal.asks = total, true
		Say(L["The price went up. Click again to buy at the new one."], true)
	end,
	COMMODITY_PRICE_UNAVAILABLE = function()
		deal = nil
		Say(L["There are not that many left."], true)
	end,
	COMMODITY_PURCHASE_SUCCEEDED = function()
		local own = deal
		deal = nil
		Say(L["Bought. It is in your mailbox."])
		if own then M.AskOffers(C_AuctionHouse.MakeItemKey(own.item)) end
	end,
	COMMODITY_PURCHASE_FAILED = function()
		deal = nil
		Say(L["That didn't work. Look at the prices again."], true)
	end,
	AUCTION_HOUSE_PURCHASE_COMPLETED = function() Say(L["Bought. It is in your mailbox."]) end,
	BID_ADDED = function() Say(L["Your bid stands."]) end,
	AUCTION_HOUSE_AUCTION_CREATED = function()
		Say(L["It is up for sale."])
		M.ThingPosted()
	end,
	AUCTION_CANCELED = function(id)
		Say(id == 0 and L["That didn't work. Look at the prices again."] or L["Taken back. It is in your mailbox."], id == 0)
		M.AskOwned()
	end,
	AUCTION_HOUSE_SHOW_ERROR = function(which)
		deal, post = nil, nil
		Say(ERRORS[which] and L[ERRORS[which]] or L["The game says no to that."], true)
	end,
	AUCTION_HOUSE_THROTTLED_SYSTEM_READY = function() Next() end,
	COMMODITY_SEARCH_RESULTS_UPDATED = function(item)
		Learn(C_AuctionHouse.MakeItemKey(item))
		M.MarketChanged(true)
	end,
	ITEM_SEARCH_RESULTS_UPDATED = function(key)
		Learn(key)
		M.MarketChanged(true)
	end,
	AUCTION_HOUSE_BROWSE_RESULTS_UPDATED = function()
		if scan then return ScanPage(C_AuctionHouse.GetBrowseResults()) end
		if not M.PlanPricesFound() then M.FavoritesFound() end
		M.MarketChanged(true)
	end,
	AUCTION_HOUSE_BROWSE_RESULTS_ADDED = function(results)
		if scan then return ScanPage(results) end
		if not M.PlanPricesFound() then M.FavoritesFound() end
		M.MarketChanged(true)
	end,
	AUCTION_HOUSE_BROWSE_FAILURE = function()
		M.ForgetPlanPrices()
		if not scan then Say(L["The search didn't work. Try again."], true) end
	end,
	AUCTION_HOUSE_CLOSED = function()
		waiting, checks, deal, post, scan, said, owed = nil, {}, nil, nil, nil, nil, false
		M.ForgetFavoritePrices()
		M.ForgetPlanPrices()
	end,
}
for _, event in ipairs({ "ITEM_KEY_ITEM_INFO_RECEIVED", "ITEM_SEARCH_RESULTS_ADDED", "COMMODITY_SEARCH_RESULTS_ADDED", "OWNED_AUCTIONS_UPDATED",
	"BIDS_UPDATED", "AUCTION_HOUSE_FAVORITES_UPDATED", "BAG_UPDATE_DELAYED", "PLAYER_MONEY" }) do
	SAYS[event] = function() M.MarketChanged(true) end
end

function M.StartMarketEvents()
	local watch = CreateFrame("Frame")
	for event in pairs(SAYS) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, ...) K.Safe(SAYS[event], ...) end)
end
