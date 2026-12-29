-- The auction house for the tests. Answers come only when asked for: G.answer() lets the game speak.
return function(G)
	local W = G.W
	local function call(name, ...)
		local words = { name }
		for i = 1, select("#", ...) do
			local v = select(i, ...)
			words[#words + 1] = type(v) == "table" and (v.itemID or v.bag and v.bag .. "/" .. v.slot or "{}") or tostring(v)
		end
		G.calls[#G.calls + 1] = table.concat(words, " ")
	end
	-- G.market[id] = { name, quality, commodity, vendor's price, class }; G.offers[id] = { { price, count, mine, id, bid, link } }
	G.market, G.offers, G.found, G.owned, G.myBids, G.favorites = {}, {}, {}, {}, {}, {}
	G.ready, G.postAsks, G.quote, G.deposit = true, false, nil, 150
	local pending = {}
	local function say(...) pending[#pending + 1] = { ... } end
	function G.answer()
		while #pending > 0 do
			local list = pending
			pending = {}
			for _, own in ipairs(list) do W.fireEvent(unpack(own)) end
			if G.ready then W.fireEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY") end
		end
		G.tick()
	end
	for name, fn in pairs({ GetItemInfo = function(id) local t = G.market[id] return t[1], "[" .. t[1] .. "]", t[2], 1, 1, "", "", 20, "", 9000 + id, t[4] or 0 end,
		GetItemInfoInstant = function(id) return id, "", "", "", 9000 + id, G.market[id][5] or 7 end }) do
		local before = C_Item[name]
		C_Item[name] = function(id, ...) if G.market[id] then return fn(id) end if before then return before(id, ...) end end
	end
	Enum.ItemCommodityStatus = { Unknown = 0, Item = 1, Commodity = 2 }
	Enum.ItemClass = Enum.ItemClass or {}
	Enum.ItemClass.Weapon, Enum.ItemClass.Armor = 2, 4
	ItemLocation = ItemLocation or {}
	function ItemLocation:CreateFromBagAndSlot(bag, slot)
		return { bag = bag, slot = slot, IsValid = function() return G.bags[bag][slot] ~= nil end, IsBagAndSlot = function() return true end }
	end
	local function item(place) return G.bags[place.bag][place.slot].id end
	local function key(id) return { itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 } end
	local A = C_AuctionHouse
	A.IsThrottledMessageSystemReady = function() return G.ready end
	A.SupportsCopperValues = function() return G.coppers == true end
	A.MakeItemKey = key
	A.GetItemKeyInfo = function(k) local t = G.market[k.itemID] return t and { itemID = k.itemID, itemName = t[1], quality = t[2], iconFileID = 9000 + k.itemID, isCommodity = t[3] or false, isPet = false, isEquipment = not t[3] } end
	A.SendBrowseQuery = function(query)
		G.query = query
		call("browse", query.searchString, #query.filters)
		say("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
	end
	A.SearchForFavorites = function() call("favorites") say("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end
	A.SearchForItemKeys = function(keys, sorts) assert(#sorts > 0) call("keys", #keys) say("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end
	A.HasMaxFavorites = function() return false end
	A.GetBrowseResults = function()
		local list = {}
		for i, own in ipairs(G.found) do list[i] = { itemKey = key(own[1]), minPrice = own[2], totalQuantity = own[3], containsOwnerItem = false } end
		for _, own in ipairs(G.auctions or {}) do list[#list + 1] = own end
		return list
	end
	A.HasFullBrowseResults = function() return not G.moreFound end
	A.RequestMoreBrowseResults = function() call("more") end
	A.SendSearchQuery = function(k)
		call("offers", k)
		if G.market[k.itemID][3] then say("COMMODITY_SEARCH_RESULTS_UPDATED", k.itemID) else say("ITEM_SEARCH_RESULTS_UPDATED", k) end
	end
	local function offers(id) return G.offers[id] or {} end
	local plainInfo = A.GetCommoditySearchResultInfo -- (what crafts.lua has, for things without offers here)
	A.GetNumCommoditySearchResults = function(id) return G.market[id] and #offers(id) or 1 end
	A.GetCommoditySearchResultInfo = function(id, i)
		if not G.market[id] then return plainInfo(id, i) end
		local own = offers(id)[i]
		return own and { itemID = id, unitPrice = own[1], quantity = own[2], numOwnerItems = own[3] or 0, containsOwnerItem = (own[3] or 0) > 0, auctionID = i, owners = {} }
	end
	A.GetNumItemSearchResults = function(k) return #offers(k.itemID) end
	A.GetItemSearchResultInfo = function(k, i)
		local own = offers(k.itemID)[i]
		return own and { itemKey = k, buyoutAmount = own[1], quantity = own[2], containsOwnerItem = (own[3] or 0) > 0, auctionID = own[4], minBid = own[5], itemLink = own[6], timeLeft = own[7] or 2 }
	end
	A.HasFullItemSearchResults = function() return true end
	A.RequestMoreItemSearchResults = function() call("more offers") end
	A.IsFavoriteItem = function(k) return G.favorites[k.itemID] == true end
	A.SetFavoriteItem = function(k, on) G.favorites[k.itemID] = on or nil say("AUCTION_HOUSE_FAVORITES_UPDATED") end
	A.StartCommoditiesPurchase = function(id, count)
		assert(G.clicking, "needs a click")
		call("buy", id, count)
		local cost, left = 0, count
		for _, own in ipairs(offers(id)) do local n = math.min(left, own[2] - (own[3] or 0)) cost, left = cost + n * own[1], left - n end
		say("COMMODITY_PRICE_UPDATED", (G.quote or cost) / count, G.quote or cost)
	end
	A.ConfirmCommoditiesPurchase = function(id, count) call("confirm", id, count) say("COMMODITY_PURCHASE_SUCCEEDED") end
	A.CancelCommoditiesPurchase = function() call("drop") end
	A.PlaceBid = function(id, amount) assert(G.clicking, "needs a click") call("bid", id, amount) end
	A.IsSellItemValid = function(place, loud) assert(loud == false, "would show errors") return not G.market[item(place)].bound end
	A.GetItemKeyFromItem = function(place) return key(item(place)) end
	A.GetItemCommodityStatus = function(place) return G.market[item(place)][3] and 2 or 1 end
	A.GetAvailablePostCount = function(place) local n = 0 for _, bag in pairs(G.bags) do for _, own in ipairs(bag) do if own.id == item(place) then n = n + own.count end end end return n end
	A.CalculateCommodityDeposit = function(_, duration) return G.deposit * duration end
	A.CalculateItemDeposit = function(_, duration) return G.deposit * duration end
	local function put(name) return function(place, ...)
		assert(G.clicking, "needs a click")
		call(name, place, ...)
		if G.postAsks and not name:find("confirm") then return true end
		say("AUCTION_HOUSE_AUCTION_CREATED", 99)
		return false
	end end
	A.PostCommodity, A.PostItem, A.ConfirmPostCommodity, A.ConfirmPostItem = put("post goods"), put("post"), put("confirm goods"), put("confirm post")
	A.QueryOwnedAuctions = function() call("owned") say("OWNED_AUCTIONS_UPDATED") end
	A.QueryBids = function() call("bids") say("BIDS_UPDATED") end
	A.GetOwnedAuctions = function() return G.owned end
	A.GetBids = function() return G.myBids end
	A.CanCancelAuction = function() return true end
	A.GetCancelCost = function() return 0 end
	A.CancelAuction = function(id) assert(G.clicking, "needs a click") call("cancel", id) say("AUCTION_CANCELED", id) end
	A.CloseAuctionHouse = function() end
	AuctionCategories = { { name = "Waffen", filters = { { classID = 2 } }, subCategories = { { name = "Einhand", filters = { { classID = 2, subClassID = 7 } } } } }, { name = "Handwerkswaren", filters = { { classID = 7 } } }, { name = "Token" } }
	for i, word in pairs({ [0] = "Schlecht", "Gewöhnlich", "Außergewöhnlich", "Selten", "Episch", "Legendär" }) do _G["ITEM_QUALITY" .. i .. "_DESC"] = word end
	ChatFrameUtil = ChatFrameUtil or {}
	ChatFrameUtil.GetActiveWindow = function() return G.chatOpen end
	ChatFrameUtil.InsertLink = ChatFrameUtil.InsertLink or function(link) call("link", link) end
	ItemRefTooltip = ItemRefTooltip or W.CreateFrame("Frame", "ItemRefTooltip", UIParent)
	function GameTooltip:SetItemKey(id) G.tip = { "key " .. id } end
	G.tipCalls = {}
	AUCTION_DURATION_ONE, AUCTION_DURATION_TWO, AUCTION_DURATION_THREE = "2 Hours", "8 Hours", "24 Hours"
	Enum.TooltipDataType = Enum.TooltipDataType or { Item = 0, Spell = 1, Unit = 2 }
	TooltipDataProcessor = TooltipDataProcessor or { AddTooltipPostCall = function(kind, fn) G.tipCalls[kind] = fn end }
	local close = HideUIPanel
	function HideUIPanel(frame)
		if frame ~= AuctionHouseFrame then return close(frame) end
		assert(not G.combat, "closed in a fight")
		frame:Hide()
		W.fireEvent("AUCTION_HOUSE_CLOSED")
	end
	function G.openMarket()
		if not AuctionHouseFrame then
			AuctionHouseFrame = W.CreateFrame("Frame", "AuctionHouseFrame", UIParent)
			AuctionHouseFrame.SetPostItem = function() end
			AuctionHouseFrame:Hide()
			W.fireEvent("ADDON_LOADED", "Blizzard_AuctionHouseUI")
		end
		AuctionHouseFrame:Show()
		G.answer()
	end
	function G.press(button, ...) -- (a real click)
		G.clicking = true
		button:Click(...)
		G.clicking = false
	end
end
