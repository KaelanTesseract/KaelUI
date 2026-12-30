-- The favourites of the auction house: a list of our own for all characters, with how many one wants of each. The game keeps one too,
-- but it can only be searched, not read: what is in it is taken over once for each character, and both are kept alike from then on.
local _, M = ...
local K = KaelUI
local L = K.L

local MOST = 100 -- (the game answers for so many at once)
local prices, asked = {}, false -- [key's name] = { price, count, when }; asked: there was an answer for the whole list

local function Shared()
	local db = K:GetShared("MarketFavorites")
	db.list, db.taken = db.list or {}, db.taken or {}
	return db
end

local function Find(id)
	for i, own in ipairs(Shared().list) do if own.id == id then return own, i end end
end

local function Taken() return Shared().taken[UnitGUID("player")] == true end
function M.IsFavorite(key) return Find(M.KeyName(key)) ~= nil or not Taken() and C_AuctionHouse.IsFavoriteItem(key) end

local function Add(key)
	local list = Shared().list
	if #list >= MOST then return M.SayMarket(L["The list is full: %d favorites."]:format(MOST), true) end
	list[#list + 1] = { id = M.KeyName(key), item = key.itemID, level = key.itemLevel or 0, suffix = key.itemSuffix or 0, want = 1 }
	return true
end

function M.SetFavorite(key, on)
	local own, i = Find(M.KeyName(key))
	if on and not own then
		if not Add(key) then return end
	elseif not on and own then table.remove(Shared().list, i) end
	if C_AuctionHouse.IsFavoriteItem(key) ~= on and not (on and C_AuctionHouse.HasMaxFavorites()) then C_AuctionHouse.SetFavoriteItem(key, on) end
	M.MarketChanged()
end

function M.WantOf(id) local own = Find(id) return own and own.want or 1 end
function M.Want(id, count)
	local own = Find(id)
	if own then own.want = count end
end

-- The list, as the window shows it; count 0: nothing of it is on offer.
function M.Favorites()
	local list = {}
	for i, own in ipairs(Shared().list) do
		local key = C_AuctionHouse.MakeItemKey(own.item, own.level, own.suffix)
		local now, seen = prices[own.id], M.OthersOf(key)
		local price, count = now and now.price, now and now.count
		if seen and seen.price and seen.when >= (now and now.when or 0) then price = seen.price end
		if not price and own.level == 0 and own.suffix == 0 then price = M.SeenPrice(own.item) end
		if asked and not now then count = 0 end
		list[i] = M.Thing(key, { price = price, count = count, want = own.want })
	end
	table.sort(list, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
	return list
end

-- What they cost now. The first time the game's own list comes before it. (A full scan is not broken off for it, they are asked for after it.)
local later = false
function M.AskFavorites()
	later = M.Scanned() ~= nil
	if later then return end
	local game = not Taken()
	local keys = {}
	for i, own in ipairs(Shared().list) do keys[i] = C_AuctionHouse.MakeItemKey(own.item, own.level, own.suffix) end
	for _, item in ipairs(M.PartsToAsk(Shared().list, 100 - #keys)) do keys[#keys + 1] = C_AuctionHouse.MakeItemKey(item) end
	if not game and #keys == 0 then return end
	M.Queue(function()
		M.browsing = game and "game" or "favorites"
		if game then C_AuctionHouse.SearchForFavorites(M.NAME_FIRST) else C_AuctionHouse.SearchForItemKeys(keys, M.NAME_FIRST) end
	end)
end

-- An answer of the search. False: it was for the other list.
function M.FavoritesFound()
	if M.browsing ~= "game" and M.browsing ~= "favorites" then return false end
	local list = C_AuctionHouse.GetBrowseResults()
	if not C_AuctionHouse.HasFullBrowseResults() then M.Queue(function() C_AuctionHouse.RequestMoreBrowseResults() end) end
	if M.browsing == "game" then
		for _, own in ipairs(list) do if not Find(M.KeyName(own.itemKey)) then Add(own.itemKey) end end
		if not C_AuctionHouse.HasFullBrowseResults() then return true end
		M.browsing = nil
		Shared().taken[UnitGUID("player")] = true
		M.AskFavorites()
		return true
	end
	prices, asked = {}, true
	for _, own in ipairs(list) do
		prices[M.KeyName(own.itemKey)] = { price = own.minPrice and own.minPrice > 0 and own.minPrice or nil, count = own.totalQuantity, when = time() }
	end
	return true
end

function M.FavoritesAfterScan() if later then M.AskFavorites() end end

function M.ForgetFavoritePrices() later, prices, asked, M.browsing = false, {}, false, nil end
