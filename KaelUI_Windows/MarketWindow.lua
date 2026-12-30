-- The auction house in a window of ours: buying, selling and one's own auctions; the list on the left, the chosen thing on the right.
-- The game's window opens as ever but unseen, and ours follows it.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, ABOUT, BODY, FOOT, ROW, TOP = M.PAD, 1180, 370, 540, 48, 28, 132
local HEAD = 74 -- (where the page without a list of ours begins)
local SIDE, KIND = 184, 25 -- (the kinds of things on the left: how wide, how high a line)
local OFFERS, RECENT = 9, 15 -- (so many offers at once; so many searches remembered)
local TABS = { { "buy", "Buy" }, { "wish", "Favorites" }, { "sell", "Sell" }, { "mine", "My auctions" }, { "writs", "Writs" } } -- (the last one comes from another addon: Writs.lua)
local QUALITIES = { { 6, 0 }, { 7, 1 }, { 8, 2 }, { 9, 3 }, { 10, 4 }, { 11, 5 } } -- (the game's filter, the quality)
local LEFT = { [0] = "Under 30 minutes", [1] = "30 minutes to 2 hours", [2] = "2 to 12 hours", [3] = "Over 12 hours" }

local window, about, menu
local tab = "buy"
local function Buying() return tab == "buy" or tab == "wish" end
local ask = { filters = {}, path = {} } -- words, low, high, filters, path = the kind chosen, under which others; category = the last of it
local found, wishes, things, items, rows, room = nil, {}, {}, {}, {}, 0
local by, down = nil, false -- what the list is sorted by
local chosen = {} -- [tab] = the thing
local offers, goods, picked, from = {}, false, nil, 0 -- of the chosen thing; goods: they stack; picked: the single piece; from: the first one shown
local sure, sureOf -- what was asked for once: the button wants a second click; and which auction at which price it was about
local function Asked(what, of) return sure == what and sureOf == of end
local function Deal(id, price) return ("%s for %s"):format(tostring(id), tostring(price)) end
local after = {} -- what stands below the thing being posted: that comes next
local typed = false -- the price was typed, so it is not suggested anew
local flipped, busy = false, false
local since, held, stops = 0, false, false -- when the thing was chosen; posted with the key and not answered yet; after it, no starting over
local bound = false -- the space bar posts

local function Money(copper) return UI.Coins(math.floor(copper + 0.5)) end
local function Chosen() return chosen[tab] end

-- "1g 20s 5c", also "1,5" (gold); in the letters of the player's language too.
local function Copper(text)
	text = text:lower():gsub(",", ".")
	local gold, silver, copper = text:match("([%d%.]+)%s*g"), text:match("([%d%.]+)%s*s"), text:match("([%d%.]+)%s*[ck]")
	if not gold and not silver and not copper then gold = text:match("^%s*([%d%.]+)%s*$") end
	local all = (tonumber(gold) or 0) * 10000 + (tonumber(silver) or 0) * 100 + (tonumber(copper) or 0)
	return all > 0 and math.floor(all + 0.5) or nil
end
M.CopperOf = Copper

local function Typed(copper) -- (a price as one would type it)
	local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local words = {}
	if gold > 0 then words[1] = gold .. L["g"] end
	if silver > 0 then words[#words + 1] = silver .. L["s"] end
	if rest > 0 or #words == 0 then words[#words + 1] = rest .. L["c"] end
	return table.concat(words, " ")
end

-- Count and price stand further left where the last column holds words instead of a percentage.
local function Shift() return tab == "buy" and 0 or tab == "wish" and 150 or 80 end

local function ShareWord(share) return ("%d %%"):format(share * 100 + 0.5), share <= 0.9 and "rep" or share >= 1.2 and "warn" or "muted" end

local function Count(field) return math.max(1, math.floor(tonumber(field:GetText()) or 1)) end

local function Search()
	local db = M.DB()
	local words = window.search:GetText()
	ask.words = words
	ask.low, ask.high = tonumber(window.low:GetText()), tonumber(window.high:GetText())
	if words ~= "" then
		local list = { words }
		for _, own in ipairs(db.marketRecent or {}) do if own ~= words and #list < RECENT then list[#list + 1] = own end end
		db.marketRecent = list
	end
	found, chosen.buy, by = {}, nil, nil
	busy = true
	window.search:ClearFocus()
	window.pane.To(0)
	M.SearchMarket(ask)
	M.DrawMarket()
end

local function Choose(entry)
	sure, typed, picked, from = nil, false, nil, 0
	since, held = time(), false
	M.DropDeal()
	M.DropPost()
	M.HushMarket()
	chosen[tab] = entry
	about.count:SetText(tab == "sell" and tostring(math.min(entry.count, math.max(1, M.SellCount(entry)))) or tostring(tab == "wish" and M.WantOf(entry.id) or 1))
	about.bid:SetText("")
	about.count:ClearFocus()
	about.price:ClearFocus()
	if tab ~= "mine" then M.AskOffers(entry.key) end
	M.DrawMarket()
end

local function PinThing(entry)
	M.Pin(entry.id)
	things = M.SellThings()
	for _, own in ipairs(things) do if chosen.sell and own.id == chosen.sell.id then chosen.sell = own end end
	M.DrawMarket()
end

-- ---- the list ----------------------------------------------------------------------------------------------------------------------------
local function Hover(row, on)
	local entry = row.entry
	UI.Paint(row.back, "ink", entry and Chosen() and (entry == Chosen() or entry.id == Chosen().id and entry.auction == Chosen().auction) and 0.12 or on and 0.06 or 0)
end

local function Row(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.pane.sheet)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(20, 20)
	row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = UI.Text(row, "body")
	row.name:SetWordWrap(false)
	row.count = UI.Text(row, "note", "muted")
	row.price = UI.Text(row, "note", "ink")
	row.share = UI.Text(row, "note")
	row.share:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row:SetScript("OnEnter", function()
		Hover(row, true)
		local entry = row.entry
		if not entry then return end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		if entry.link then GameTooltip:SetHyperlink(entry.link) else GameTooltip:SetItemKey(entry.item, entry.key.itemLevel or 0, entry.key.itemSuffix or 0) end
		local vendor = tab == "sell" and M.VendorMore(entry)
		if vendor then GameTooltip:AddLine(L["A vendor pays more: %s each."]:format(Money(vendor)), Style.Color("warn")) end
		if Buying() then GameTooltip:AddLine(M.IsFavorite(entry.key) and L["Right click: take it off the favorites"] or L["Right click: to the favorites"], Style.Color("muted")) end
		if tab == "sell" then GameTooltip:AddLine(entry.pinned and L["Right click: no longer keep it on top"] or L["Right click: keep it on top"], Style.Color("muted")) end
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		Hover(row, false)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function(_, button)
		if row.words then
			if button == "RightButton" then
				local list = M.DB().marketRecent
				for i, own in ipairs(list) do if own == row.words then table.remove(list, i) break end end
				return M.DrawMarket()
			end
			window.search:SetText(row.words)
			return Search()
		end
		local entry = row.entry
		if not entry then return end
		if IsModifiedClick("CHATLINK") then
			local link = entry.link or select(2, C_Item.GetItemInfo(entry.item))
			if link then ChatFrameUtil.InsertLink(link) end
			return
		end
		if button == "RightButton" and Buying() then return M.SetFavorite(entry.key, not M.IsFavorite(entry.key)) end
		if button == "RightButton" and tab == "sell" then return PinThing(entry) end
		Choose(entry)
	end)
	rows[i] = row
	return row
end

local function Status(entry)
	if entry.sold then return L["sold"], "rep" end
	if entry.isBid then return entry.leads and L["highest bid"] or L["outbid"], entry.leads and "rep" or "bad" end
	if entry.under then return L["undercut"], "bad" end
	return entry.checked and L["cheapest"] or "", "rep"
end

local function Paint()
	local at, n, width = window.pane:GetVerticalScroll(), 0, window.pane:GetWidth()
	for _, item in ipairs(items) do
		if item.y + ROW > at and item.y < at + room then
			n = n + 1
			local row, entry = Row(n), item.entry
			row.entry, row.words = entry, item.words
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window.pane.sheet, "TOPLEFT", 0, -item.y)
			row:SetSize(width, ROW - 2)
			row.icon:SetShown(entry ~= nil)
			for _, part in ipairs({ row.count, row.price, row.share }) do part:SetText("") end
			Style.Font(row.name, item.title and "note" or "body")
			row.name:SetPoint("LEFT", row, "LEFT", entry and 34 or 6, 0)
			row.name:SetWidth(width - (entry and 290 + Shift() or 20))
			row.count:SetPoint("RIGHT", row, "RIGHT", -206 - Shift(), 0)
			row.price:SetPoint("RIGHT", row, "RIGHT", -92 - Shift(), 0)
			if entry then
				row.icon:SetTexture(entry.icon)
				row.name:SetText(tab == "wish" and entry.want > 1 and ("%s  x%d"):format(entry.name, entry.want) or entry.name)
				M.NameColor(row.name, entry.quality)
				row.count:SetText(entry.count and entry.count > 0 and entry.count or "")
				row.price:SetText(entry.price and entry.price > 0 and Money(entry.price) or "")
				local word, color = "", "muted"
				if tab == "mine" then word, color = Status(entry) elseif tab == "sell" and M.VendorMore(entry) then word, color = L["Vendor more"], "warn"
				elseif tab == "wish" and entry.count == 0 then word = L["none there"]
				elseif tab == "wish" and M.PartsCheaper(entry) then word, color = L["cheaper to make"] .. ": -" .. Money(M.PartsCheaper(entry)), "rep"
				elseif entry.share then word, color = ShareWord(entry.share) end
				row.share:SetText(word)
				row.share:SetTextColor(Style.Color(color))
			else
				row.name:SetText(item.words or item.title)
				row.name:SetTextColor(Style.Color(item.title and "muted" or "ink"))
			end
			row:Show()
			Hover(row, row:IsMouseOver() and true or false)
		end
	end
	for i = n + 1, #rows do
		rows[i].entry, rows[i].words = nil, nil
		rows[i]:Hide()
	end
	if tab == "buy" and M.browsing == "buy" and found and #found > 0 and at + room > #items * ROW - 200 then M.MoreFound() end
end

local function Sorted(list)
	if not by then return list end
	local copy = {}
	for i, entry in ipairs(list) do
		copy[i], entry.at = entry, i
	end
	table.sort(copy, function(a, b)
		local x, y = a[by], b[by]
		if x == y then return a.at < b.at end
		if x == nil or y == nil then return y == nil end
		if down then return x > y end
		return x < y
	end)
	return copy
end

local function Fill()
	items = {}
	local function Add(own)
		own.y = #items * ROW
		items[#items + 1] = own
	end
	local function Part(title, list)
		if #list == 0 then return end
		Add({ title = title })
		for _, entry in ipairs(Sorted(list)) do Add({ entry = entry }) end
	end
	if tab == "buy" then
		if found then for _, entry in ipairs(Sorted(found)) do Add({ entry = entry }) end
		elseif M.DB().marketRecent and #M.DB().marketRecent > 0 then
			Add({ title = L["Searched before (right click takes one away)"] })
			for _, words in ipairs(M.DB().marketRecent) do Add({ words = words }) end
		end
	elseif tab == "wish" then for _, entry in ipairs(Sorted(wishes)) do Add({ entry = entry }) end
	elseif tab == "sell" then
		local kinds, pinned = {}, {}
		for _, entry in ipairs(things) do
			kinds[entry.kind] = kinds[entry.kind] or {}
			table.insert(entry.pinned and pinned or kinds[entry.kind], entry)
		end
		Part(L["Kept on top"], pinned)
		for i = 1, M.KindCount do if kinds[i] then Part(M.KindName(i), kinds[i]) end end
	else
		local sold, running, bids = M.OwnAuctions()
		Part(L["Sold: the gold is on its way by mail"], sold)
		Part(L["Up for sale"], running)
		Part(L["Your bids"], bids)
		local own = chosen.mine
		chosen.mine = nil
		for _, item in ipairs(items) do if own and item.entry and item.entry.auction == own.auction then chosen.mine = item.entry end end
	end
	return #items * ROW
end

-- ---- the chosen thing ----------------------------------------------------------------------------------------------------------------------
local function Offer(i)
	local row = about.offers[i]
	if row then return row end
	row = CreateFrame("Button", nil, about)
	row:SetHeight(24)
	row:SetPoint("TOPLEFT", about, "TOPLEFT", 10, -84 - i * 25)
	row:SetPoint("RIGHT", about, "RIGHT", -10, 0)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.price = UI.Text(row, "note", "ink")
	row.price:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.count = UI.Text(row, "note", "muted")
	row.count:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetColorTexture(1, 1, 1, 1)
	row.bar:SetHeight(4)
	row.bar:SetPoint("LEFT", row, "LEFT", 150, 0)
	UI.OnStyle(function() UI.Paint(row.bar, "ink", 0.35) end)
	row:SetScript("OnEnter", function()
		if not row.offer or not row.offer.link then return end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink(row.offer.link)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row:SetScript("OnClick", function()
		if tab == "sell" then
			if row.offer.price then
				typed = true
				about.price:SetText(Typed(row.offer.price))
			end
		elseif goods then -- (all up to this price)
			local n = 0
			for _, own in ipairs(offers) do if own.price <= row.offer.price then n = n + own.count - own.mine end end
			about.count:SetText(tostring(math.max(1, n)))
		else picked = row.offer.id end
		sure = nil
		M.DropDeal()
		M.DrawMarket()
	end)
	about.offers[i] = row
	return row
end

local function Picked()
	for _, own in ipairs(offers) do if own.id == picked then return own end end
	return offers[1]
end

local function DrawOffers()
	local most = 1
	for _, own in ipairs(offers) do most = math.max(most, own.count) end
	from = math.max(0, math.min(from, #offers - OFFERS))
	local shown = tab == "sell" and 5 or OFFERS - (tab == "wish" and M.PartsRoom() or 0)
	local got, need = 0, Count(about.count)
	for i = 1, from do if goods and offers[i] then got = got + offers[i].count - offers[i].mine end end
	for i = 1, shown do
		local own = offers[from + i]
		if own then
			local row = Offer(i)
			row.offer = own
			row:SetPoint("TOPLEFT", about, "TOPLEFT", 10, (tab == "sell" and -272 or -84) - i * 25)
			local lit = Buying() and (goods and got < need or not goods and own == Picked())
			got = got + own.count - own.mine
			UI.Paint(row.back, "ink", lit and 0.12 or 0)
			row.price:SetText(own.price and Money(own.price) or L["bid only: %s"]:format(Money(own.bid or 0)))
			row.bar:SetShown(goods)
			row.bar:SetWidth(math.max(2, 110 * own.count / most))
			local words = goods and own.count or L[LEFT[own.left] or ""] or ""
			row.count:SetText(own.mine > 0 and (goods and own.mine < own.count and L["%d, %d of them yours"]:format(own.count, own.mine) or L["yours"]) or words)
			row:Show()
		elseif about.offers[i] then about.offers[i]:Hide() end
	end
	for i = shown + 1, #about.offers do about.offers[i]:Hide() end
end

local function Pair(i, name, value, color, y)
	local pair = about.pairs[i]
	pair[1]:SetText(name)
	pair[2]:SetText(value)
	pair[2]:SetTextColor(Style.Color(color or "soft"))
	pair[1]:SetPoint("BOTTOMLEFT", about, "BOTTOMLEFT", 14, y)
	pair[2]:SetPoint("BOTTOMRIGHT", about, "BOTTOMRIGHT", -14, y)
	pair[1]:Show()
	pair[2]:Show()
end

-- A favorite's materials; a click on one looks at its offers, as many as are needed.
local function LookAt(part, of, count)
	sure, picked, from = nil, nil, 0
	M.DropDeal()
	if not of then return Choose(part) end
	if not chosen.wish.of then M.Want(chosen.wish.id, Count(about.count)) end
	local entry = M.Thing(C_AuctionHouse.MakeItemKey(part), { price = M.SeenPrice(part), want = count, of = of })
	Choose(entry)
	about.count:SetText(tostring(count))
	M.DrawMarket()
end

local function DrawBuy(entry)
	M.DrawParts(about, tab == "wish" and entry or nil, Count(about.count), LookAt)
	about.title:SetText(#offers == 0 and (busy and L["Searching..."] or L["Nothing of it is up for sale."]) or goods and L["Price each"] or L["Price"])
	about.titleRight:SetText(#offers > 0 and (goods and L["on offer"] or L["time left"]) or "")
	DrawOffers()
	about.favorite:Show()
	about.favorite.Set(L["Favorite"], M.IsFavorite(entry.key))
	local usual = entry.usual
	about.info:SetText(entry.share and L["%d %% of the usual price"]:format(entry.share * 100 + 0.5) or usual and L["No usual price yet: seen on one day only."] or L["No usual price yet."])
	about.info:SetTextColor(Style.Color(entry.share and select(2, ShareWord(entry.share)) or "muted"))
	if #offers == 0 then return end
	about.go:Show()
	if goods then
		for _, part in ipairs({ about.count, about.less, about.more }) do part:Show() end
		local count = Count(about.count)
		local cost, got = M.CostOf(offers, count)
		local asks = M.DealAsks()
		Pair(1, got == 1 and L["1 piece costs"] or L["%d pieces cost"]:format(got), Money(asks and asks.total or cost), "ink", 50)
		about.go.Word(asks and L["Buy for %s"]:format(Money(asks.total)) or sure == "buy" and L["Dear! Buy it anyway"] or L["Buy"])
		about.go.SetUsable(got > 0 and got == count)
	else
		local own = Picked()
		local mine = own.mine > 0
		about.go.Word(own.price and (Asked("buy", Deal(own.id, own.price)) and L["Again: buy for %s"] or L["Buy for %s"]):format(Money(own.price)) or L["No buyout"])
		about.go.SetUsable(own.price ~= nil and not mine)
		if own.bid and own.bid > 0 and not mine and own.bid ~= own.price then
			about.bid:Show()
			about.bidGo:Show()
			if about.bid:GetText() == "" and not about.bid:HasFocus() then about.bid:SetText(Typed(own.bid)) end
			about.bidGo.Word(own.leads and L["You lead"] or Asked("bid", own.id) and L["Click again"] or L["Bid"])
			about.bidGo.SetUsable(not own.leads)
		end
	end
end

local function SellPrice() return Copper(about.price:GetText()) end

local function DrawSell(entry)
	local count, duration = Count(about.count), M.DB().marketTime
	local most = M.SellCount(entry)
	about.info:SetText(L["%d to sell"]:format(most))
	about.info:SetTextColor(Style.Color("muted"))
	local price, why = M.SuggestPrice(entry)
	if not typed and not about.price:HasFocus() then about.price:SetText(price and Typed(price) or "") end
	for _, part in ipairs({ about.count, about.less, about.more, about.all, about.price, about.go, about.priceName, about.countName, about.hoursName, about.why, about.pin }) do part:Show() end
	about.pin.Set(L["On top"], entry.pinned == true)
	about.hint:SetShown(M.DB().marketSpace)
	about.why:SetText(typed and L["Your own price."] or why)
	for i, chip in ipairs(about.hours) do
		chip.Set(chip.words, i == duration)
		chip:Show()
	end
	about.title:SetText(#offers == 0 and L["Nobody else sells it right now."] or L["The others ask (click takes the price)"])
	about.titleRight:SetText("")
	DrawOffers()
	local own = SellPrice()
	if own then
		local free = math.min(count, math.max(1, most))
		Pair(1, L["You get when it sells"], Money(M.Earned(own, free)), "rep", 72)
		Pair(2, L["Deposit"], Money(M.DepositFor(entry, free, duration)), "soft", 50)
	end
	about.go.Word(sure == "post" and L["Post it anyway"] or L["Post"])
	about.go.SetUsable(own ~= nil and most > 0)
end

local function DrawMine(entry)
	local word, color = Status(entry)
	about.info:SetText(word)
	about.info:SetTextColor(Style.Color(color))
	about.title:SetText("")
	about.titleRight:SetText("")
	for i = 1, #about.offers do about.offers[i]:Hide() end
	local y = about:GetHeight() - 104 -- (right under its name)
	if entry.price then Pair(1, entry.isBid and L["Highest bid"] or entry.commodity and L["Price each"] or L["Price"], Money(entry.price), "ink", y) end
	Pair(2, L["Time left"], entry.left and M.Span(entry.left) or L[LEFT[entry.band] or ""] or "", "soft", y - 24)
	if entry.under then Pair(3, L["Undercut by"], Money(entry.under), "bad", y - 48)
	elseif entry.bidder then Pair(3, L["A bid stands from"], entry.bidder, "soft", y - 48) end
	if entry.sold then return end
	about.go:Show()
	if entry.isBid then
		about.go.Word(entry.buyout and (Asked("buy", Deal(entry.auction, entry.buyout)) and L["Again: buy for %s"] or L["Buy for %s"]):format(Money(entry.buyout)) or L["No buyout"])
		about.go.SetUsable(entry.buyout ~= nil)
		if not entry.leads and entry.least then
			about.bid:Show()
			about.bidGo:Show()
			if about.bid:GetText() == "" and not about.bid:HasFocus() then about.bid:SetText(Typed(entry.least)) end
			about.bidGo.Word(Asked("bid", entry.auction) and L["Click again"] or L["Bid"])
			about.bidGo.SetUsable(true)
		end
		return
	end
	about.go.Word(sure == "back" and L["Really? The deposit is lost"] or L["Take it back"])
	about.go.SetUsable(true)
end

local function DrawAbout()
	local entry = Chosen()
	for _, part in ipairs(about.parts) do part:Hide() end
	about.empty:SetShown(entry == nil)
	M.DrawParts(about, nil)
	about.tile:SetShown(entry ~= nil)
	for _, part in ipairs({ about.name, about.info, about.title, about.titleRight }) do part:SetShown(entry ~= nil) end
	local said, bad = M.MarketSaid()
	about.note:SetText(said or "")
	about.note:SetTextColor(Style.Color(bad and "warn" or "soft"))
	if not entry then
		about.empty:SetText(tab == "wish" and L["Choose a favorite to buy it."] or tab == "buy" and L["Choose something from the list to see its prices."] or tab == "sell" and L["Choose what you want to sell."] or L["Choose an auction to see more or take it back."])
		for _, row in ipairs(about.offers) do row:Hide() end
		return
	end
	if tab == "mine" then offers = {} else offers, goods = M.Offers(entry.key) end
	about.tile.Set(entry.icon)
	about.name:SetText(entry.name)
	M.NameColor(about.name, entry.quality)
	if Buying() then DrawBuy(entry) elseif tab == "sell" then DrawSell(entry) else DrawMine(entry) end
	if about.go:IsShown() then about.go:SetPoint("BOTTOMRIGHT", about, "BOTTOMRIGHT", -14, 12) end
end

-- ---- what the buttons do --------------------------------------------------------------------------------------------------------------------
local function Twice(what, of) -- (true on the second click, if it is still about the same)
	if Asked(what, of) then
		sure = nil
		return true
	end
	sure, sureOf = what, of
	M.DrawMarket()
end

local function Go(byKey)
	local entry = Chosen()
	if not entry then return end
	if Buying() and goods then
		local count = Count(about.count)
		local cost, got = M.CostOf(offers, count)
		if got < count or got == 0 then return end
		if not M.DealAsks() and entry.usual and entry.share and cost / got > entry.usual * 1.5 and not Twice("buy") then return end
		M.BuyGoods(entry.item, count, cost)
	elseif Buying() then
		local own = Picked()
		if own and own.price and Twice("buy", Deal(own.id, own.price)) then M.BidOn(own, own.price) end
	elseif tab == "sell" then
		local price = SellPrice()
		if not price then return end
		price = M.Rounded(price)
		local doubt, than = M.SellDoubt(entry, price)
		if doubt and sure ~= "post" and not M.PostAsks() then
			Twice("post")
			about.note:SetText(doubt:format(Money(than)))
			about.note:SetTextColor(Style.Color("warn"))
			return
		end
		sure, after = nil, {}
		local passed = false
		for _, item in ipairs(items) do
			if item.entry == entry then passed = true
			elseif passed and item.entry and (item.entry.pinned or not entry.pinned) then after[#after + 1] = item.entry.id end
		end
		stops = entry.pinned or byKey == true
		local bid = not entry.commodity and Copper(about.bid:GetText()) or nil
		M.PostThing(entry, math.min(Count(about.count), M.SellCount(entry)), price, M.DB().marketTime, bid)
	elseif entry.isBid then
		if entry.buyout and Twice("buy", Deal(entry.auction, entry.buyout)) then M.BidOn({ id = entry.auction, price = entry.buyout }, entry.buyout) end
	elseif Twice("back") then M.TakeBack(entry) end
	M.DrawMarket()
end

-- The space bar: posts what is chosen, but only at a price made from what the others ask right now, and once for each thing.
local function PostKey()
	local entry = Chosen()
	if tab ~= "sell" or not entry then return end
	local _, wrong = M.MarketSaid()
	if held and not wrong then return end
	local seen = M.OthersOf(entry.key)
	if not typed and not (seen and seen.when >= since) then return M.SayMarket(L["The prices are still on their way."]) end
	if not SellPrice() then return M.SayMarket(L["Type a price first."], true) end
	if M.SellCount(entry) == 0 then return end
	M.HushMarket()
	Go(true)
	_, wrong = M.MarketSaid()
	held = not wrong and not sure
end

-- Ours only while something is chosen for sale, and never in combat: then it belongs to the game.
function M.MarketSpace(on)
	on = on and M.DB().marketSpace and window:IsShown() and tab == "sell" and Chosen() ~= nil or false
	if on == bound or InCombatLockdown() then return end
	bound = on
	if on then SetOverrideBindingClick(window.space, true, "SPACE", "KaelUIMarketPost") else ClearOverrideBindings(window.space) end
end

local function Bid()
	local entry, amount = Chosen(), Copper(about.bid:GetText())
	if not entry or not amount then return end
	local own = Buying() and Picked() or { id = entry.auction, bid = entry.least }
	if not own then return end
	if own.bid and amount < own.bid then
		about.note:SetText(L["Bid at least %s."]:format(Money(own.bid)))
		return
	end
	if Twice("bid", own.id) then M.BidOn(own, amount) end
	M.DrawMarket()
end

-- The next one that was undercut comes back; one for each click, as the game wants it.
local function BackNext()
	local _, running = M.OwnAuctions()
	for _, entry in ipairs(running) do if entry.under and not entry.bidder then return M.TakeBack(entry) end end
end

-- After posting: on to the next thing, if nothing of this one is left.
function M.ThingPosted()
	C_Timer.After(0.3, function() K.Safe(function()
		if not window:IsShown() or tab ~= "sell" then return end
		local old = chosen.sell
		things = M.SellThings()
		local left = {}
		for _, entry in ipairs(things) do left[entry.id] = entry end
		if old and left[old.id] then return Choose(left[old.id]) end
		local nextOne = not stops and things[1] or nil
		for _, id in ipairs(after) do
			if left[id] then
				nextOne = left[id]
				break
			end
		end
		if nextOne then return Choose(nextOne) end
		chosen.sell = nil
		if #things > 0 then M.SayMarket(L["That was the last one."]) end
		M.DrawMarket()
	end) end)
end

-- ---- filters -----------------------------------------------------------------------------------------------------------------------------------
local kinds = {} -- the lines of the tree on the left

local function KindLine(i)
	local line = kinds[i]
	if line then return line end
	line = CreateFrame("Button", nil, window.tree.sheet)
	line:SetSize(SIDE - 6, KIND - 2)
	line:SetPoint("TOPLEFT", window.tree.sheet, "TOPLEFT", 0, -(i - 1) * KIND)
	line.back = UI.Shape(line, "BACKGROUND", "button")
	line.back:SetAllPoints(line)
	line.name = UI.Text(line, "note")
	line.name:SetWordWrap(false)
	local function Draw()
		UI.Paint(line.back, "ink", line.on and 0.12 or line.hover and 0.06 or 0)
		line.name:SetTextColor(Style.Color((line.on or line.open or line.hover) and "ink" or "muted"))
	end
	line.Draw = Draw
	line:SetScript("OnEnter", function() line.hover = true Draw() end)
	line:SetScript("OnLeave", function() line.hover = false Draw() end)
	line:SetScript("OnClick", function()
		local path = {}
		for depth = 1, line.depth - 1 do path[depth] = ask.path[depth] end
		if not line.on then path[line.depth] = line.kind end -- (once more on the same: back to the one above)
		ask.path = path
		ask.category = path[#path]
		Search()
	end)
	kinds[i] = line
	return line
end

-- The game's kinds of things; the chosen one shows what is in it.
local function DrawTree(height)
	local n = 0
	local function Line(name, kind, depth, on, open)
		n = n + 1
		local line = KindLine(n)
		line.kind, line.depth, line.on, line.open = kind, depth, on, open
		line.name:SetText(name)
		line.name:SetPoint("LEFT", line, "LEFT", 8 + (depth - 1) * 12, 0)
		line.name:SetWidth(SIDE - 18 - (depth - 1) * 12)
		line:Show()
		line.Draw()
	end
	local function Level(list, depth)
		for _, kind in ipairs(list or {}) do
			if kind.filters then -- (the token has none: it isn't sold here)
				local open = ask.path[depth] == kind
				Line(kind.name, kind, depth, open and #ask.path == depth, open)
				if open then Level(kind.subCategories, depth + 1) end
			end
		end
	end
	Line(L["All kinds"], nil, 1, #ask.path == 0)
	Level(AuctionCategories, 1)
	for i = n + 1, #kinds do kinds[i]:Hide() end
	window.tree.Place(PAD, TOP - 24, SIDE - 6, height + 24, n * KIND)
end

local function CreateFilters()
	window.search = UI.Field(window, L["Search"], nil, Search)
	window.search:SetSize(170, 26)
	window.search:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -72)
	window.go = UI.SmallButton(window, L["Search"], Search, true)
	window.go:SetPoint("LEFT", window.search, "RIGHT", 6, 0)
	window.low, window.high = UI.Field(window, L["Lvl"], nil, Search), UI.Field(window, L["to"], nil, Search)
	for _, field in ipairs({ window.low, window.high }) do
		field:SetSize(42, 26)
		field:SetMaxLetters(2)
	end
	window.low:SetPoint("LEFT", window.go, "RIGHT", 6, 0)
	window.high:SetPoint("LEFT", window.low, "RIGHT", 4, 0)
	window.filter = UI.Chip(window, "", function(chip)
		local list = { { text = L["Usable by me"], value = 2, on = ask.filters[2] }, { text = L["Exactly this name"], value = 5, on = ask.filters[5] }, { text = L["Upgrades only"], value = 4, on = ask.filters[4] } }
		for _, own in ipairs(QUALITIES) do list[#list + 1] = { text = _G["ITEM_QUALITY" .. own[2] .. "_DESC"], value = own[1], on = ask.filters[own[1]] } end
		list[#list + 1] = { text = L["No filter"], value = 0 }
		menu.Choose(chip, list, function(which)
			if which == 0 then ask.filters = {} else ask.filters[which] = not ask.filters[which] or nil end
			Search()
		end)
	end)
	window.renew = UI.SmallButton(window, L["Update prices"], function()
		M.AskFavorites()
		if chosen.wish then M.AskOffers(chosen.wish.key) end
	end)
	window.renew:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -72)
	window.hint = UI.Text(window, "note", "muted")
	window.hint:SetPoint("LEFT", window.renew, "RIGHT", 10, 0)
	window.hint:SetText(L["Click one, then buy it on the right. It remembers how many you want."])
	window.titles = {}
	for i, own in ipairs({ { "name", 6 }, { "count", -206 }, { "price", -92 }, { "share", -8 } }) do
		local title = CreateFrame("Button", nil, window)
		title:SetSize(60, 20)
		title.key = own[1]
		title.text = UI.Text(title, "note", "muted")
		local right = PAD + ABOUT + 14
		if i == 1 then
			title.text:SetPoint("LEFT", title, "LEFT", own[2], 0)
		else
			title.x = -right + own[2]
			title.text:SetPoint("RIGHT", title, "RIGHT", 0, 0)
		end
		title:SetScript("OnClick", function()
			if by == title.key then down = not down else by, down = title.key, title.key == "count" end
			M.DrawMarket()
		end)
		window.titles[i] = title
	end
end

local function DrawTop()
	local x = PAD - 7
	for i, own in ipairs(TABS) do
		local chip = window.tabs[i]
		chip:SetShown(own[1] ~= "writs" or M.WritsReady())
		chip.Set(L[own[2]], own[1] == tab)
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -40)
		x = x + chip:GetWidth() + 4
	end
	window.gold:SetText(UI.Coins(GetMoney()))
	local buy = tab == "buy"
	for _, part in ipairs({ window.search, window.go, window.low, window.high, window.tree, window.filter }) do part:SetShown(buy) end
	window.filter.Set(L["Filter"], next(ask.filters) ~= nil)
	window.filter:SetPoint("LEFT", window.high, "RIGHT", 6, 0)
	for _, part in ipairs({ window.renew, window.hint }) do part:SetShown(tab == "wish" and #wishes > 0) end
	window.titles[1]:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + (buy and SIDE + 10 or 0), -108)
	local names = { L["Item"], L["Count"], tab == "mine" and L["Price"] or L["Price each"], tab == "mine" and L["Status"] or L["of usual"] }
	for i, title in ipairs(window.titles) do
		title.text:SetText(names[i])
		if title.x then title:SetPoint("TOPRIGHT", window, "TOPRIGHT", title.x - (title.key ~= "share" and Shift() or 0), -108) end
	end
	window.check:SetShown(tab == "mine")
	window.back:SetShown(tab == "mine")
	window.sum:SetShown(tab == "mine")
	window.read:SetShown(tab ~= "mine")
	window.since:SetShown(tab ~= "mine")
	if tab == "mine" then
		local _, running = M.OwnAuctions()
		local under, sum = 0, 0
		for _, entry in ipairs(running) do
			if entry.under then under = under + 1 end
			sum = sum + (entry.price or 0) * (entry.commodity and entry.count or 1)
		end
		local left = M.ChecksLeft()
		window.check.Word(left > 0 and L["%d to go"]:format(left) or L["Compare prices"])
		window.back.Word(L["Take back undercut (%d)"]:format(under))
		window.back.SetUsable(under > 0)
		window.sum:SetText(#running > 0 and L["%d up, worth %s"]:format(#running, UI.Coins(sum)) or "")
	else
		local count, last = M.Scanned(), M.LastScan()
		window.read.Word(count and L["Stop"] or L["Full Scan"])
		window.since:SetText(count and L["%d things read"]:format(count) or last and L["last %s ago"]:format(M.Span(time() - last)) or L["never done yet"])
	end
end

-- ---- all of it --------------------------------------------------------------------------------------------------------------------------------
function M.DrawMarket()
	if not window or not window:IsShown() then return end
	if tab == "wish" then
		if chosen.wish and not chosen.wish.of then M.Want(chosen.wish.id, Count(about.count)) end
		wishes = M.Favorites()
	end
	if tab == "writs" and not M.WritsReady() then tab = "buy" end
	DrawTop()
	local whole = window.Lay(WIDTH, TOP + BODY + FOOT)
	room = whole - TOP - FOOT
	local theirs = tab == "writs"
	about:SetShown(not theirs)
	window.pane:SetShown(not theirs)
	for _, title in ipairs(window.titles) do title:SetShown(not theirs) end
	M.PlaceWrits(theirs, PAD, HEAD, WIDTH - 2 * PAD, whole - HEAD - FOOT)
	if theirs then
		window.none:Hide()
		return M.MarketSpace(false)
	end
	local side = tab == "buy" and SIDE + 10 or 0
	local width = WIDTH - 2 * PAD - ABOUT - 14 - side
	if side > 0 then DrawTree(room) end
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + side + 6, -TOP - 10)
	window.pane.Place(PAD + side, TOP, width, room, Fill())
	Paint()
	window.none:SetShown(#items == 0)
	window.none:SetText(tab == "wish" and L["No favorites yet. Right click a thing under \"Buy\" to put it here."] or tab == "sell" and L["Nothing in your bags can be sold here."] or tab == "mine" and L["You have nothing up for sale and no bids."]
		or found and (busy and L["Searching..."] or L["Nothing found."]) or L["Type a name, or choose a kind."])
	DrawAbout()
	M.MarketSpace(true)
end

-- Something changed; many answers come at once, so it is drawn a moment later.
local due = false
function M.MarketChanged(answer)
	if answer then busy = false end
	if due or not window or not window:IsShown() then return end
	due = true
	C_Timer.After(0.1, function()
		due = false
		K.Safe(function()
			if not window:IsShown() then return end
			if tab == "buy" and found and M.browsing == "buy" then
				found = M.Found()
				for _, entry in ipairs(found) do if chosen.buy and entry.id == chosen.buy.id then chosen.buy = entry end end
			elseif tab == "wish" and chosen.wish then
				local id, of = chosen.wish.id, chosen.wish.of
				if of then
					chosen.wish = M.Thing(chosen.wish.key, { price = M.SeenPrice(chosen.wish.item), want = chosen.wish.want, of = of })
					return M.DrawMarket()
				end
				chosen.wish = nil
				for _, entry in ipairs(M.Favorites()) do if entry.id == id then chosen.wish = entry end end
			elseif tab == "sell" then
				things = M.SellThings()
				local old = chosen.sell
				for _, entry in ipairs(things) do if old and entry.id == old.id then chosen.sell = entry end end
			end
			M.DrawMarket()
		end)
	end)
end

function M.MarketTab(key)
	tab, sure, by, typed = key, nil, nil, false
	M.DropDeal()
	M.DropPost()
	M.HushMarket()
	menu:Hide()
	window.pane.To(0)
	about.bid:SetText("")
	if key == "sell" or key == "mine" then M.OwedScan() end -- (the search's answers aren't needed there)
	if key == "sell" then
		things = M.SellThings()
		if chosen.sell then return Choose(chosen.sell) end
	elseif key == "mine" then M.AskOwned()
	else
		if key == "wish" then M.AskFavorites() end
		if chosen[key] then return Choose(chosen[key]) end
	end
	M.DrawMarket()
end

-- A right click in the bags, or a thing linked while the window is open.
local function SellFromBag(_, place)
	if not window:IsShown() or not place:IsValid() then return end
	local key = C_AuctionHouse.GetItemKeyFromItem(place)
	if tab ~= "sell" then M.MarketTab("sell") end
	for _, entry in ipairs(things) do if entry.id == M.KeyName(key) then return Choose(entry) end end
end

-- Words looked for from elsewhere.
function M.SearchFor(words)
	if tab ~= "buy" then M.MarketTab("buy") end
	window.search:SetText(words)
	Search()
end

local function FromLink(link)
	if not window:IsShown() or not link or issecretvalue(link) or not IsModifiedClick("CHATLINK") or ChatFrameUtil.GetActiveWindow() then return end
	local name = C_Item.GetItemInfo(link)
	if tab == "wish" then -- (what stacks goes straight to the list; of the rest there are several kinds to choose from)
		local key = C_AuctionHouse.MakeItemKey((C_Item.GetItemInfoInstant(link)))
		local info = C_AuctionHouse.GetItemKeyInfo(key, false)
		if info and info.isCommodity then return M.SetFavorite(key, true) end
	end
	if not name then return end
	M.SearchFor(name)
end

-- ---- following the game's window ---------------------------------------------------------------------------------------------------------------
function M.FollowMarket()
	local game = AuctionHouseFrame
	if not game then return end
	if not game:IsShown() then flipped, window.closed = false, false end
	local ours = M.DB().market ~= "game" and not flipped
	if not ours then M.StopScan() end -- (the game's window would take its pages for what was searched there)
	UI.Unseen(game, ours)
	window:SetShown(ours and game:IsShown() and not window.closed or false)
	if game:IsShown() and not ours then M.LeaveWrits() end
	M.DrawMarket()
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(AuctionHouseFrame)
end

local function Opened()
	flipped, window.closed, busy = false, false, false
	found, chosen, tab = nil, {}, "buy"
	M.LoadRecipeData()
	K.Safe(M.FollowMarket)
	if window:IsShown() then
		M.AskOwned()
		M.AutoScan()
		M.DrawMarket()
	end
end

-- ---- made once ------------------------------------------------------------------------------------------------------------------------------------
local function CreateAbout()
	about = CreateFrame("Frame", nil, window)
	about:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -72)
	about:SetSize(ABOUT, TOP + BODY + FOOT - 72 - 12)
	about:EnableMouseWheel(true)
	about:SetScript("OnMouseWheel", function(_, delta)
		from = math.max(0, from - delta * 3)
		local entry = Chosen()
		if entry and not goods and Buying() and from + OFFERS >= #offers then M.MoreOffers(entry.key) end
		M.DrawMarket()
	end)
	local back = UI.Shape(about, "BACKGROUND", "button")
	back:SetAllPoints(about)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.05) end)
	about.offers, about.pairs, about.hours, about.parts = {}, {}, {}, {}
	about.tile = UI.Tile(about, 44, function()
		local entry = Chosen()
		if entry.link then GameTooltip:SetHyperlink(entry.link) else GameTooltip:SetItemKey(entry.item, entry.key.itemLevel or 0, entry.key.itemSuffix or 0) end
	end, function() end)
	about.tile:SetPoint("TOPLEFT", about, "TOPLEFT", 14, -14)
	about.name = UI.Text(about, "title")
	about.name:SetPoint("TOPLEFT", about, "TOPLEFT", 68, -14)
	about.name:SetPoint("RIGHT", about, "RIGHT", -12, 0)
	about.name:SetWordWrap(false)
	about.info = UI.Text(about, "note", "muted")
	about.info:SetPoint("TOPLEFT", about, "TOPLEFT", 68, -39)
	about.title = UI.Text(about, "note", "muted")
	about.titleRight = UI.Text(about, "note", "muted")
	about.empty = UI.Text(about, "body", "muted")
	about.empty:SetPoint("TOPLEFT", about, "TOPLEFT", 14, -16)
	about.empty:SetPoint("RIGHT", about, "RIGHT", -14, 0)
	about.empty:SetJustifyH("LEFT")
	about.note = UI.Text(about, "note")
	about.note:SetPoint("BOTTOMLEFT", about, "BOTTOMLEFT", 14, 104)
	about.note:SetPoint("RIGHT", about, "RIGHT", -14, 0)
	about.note:SetJustifyH("LEFT")
	local function Part(part)
		about.parts[#about.parts + 1] = part
		return part
	end
	for i = 1, 3 do about.pairs[i] = { Part(UI.Text(about, "note", "muted")), Part(UI.Text(about, "note")) } end
	about.favorite = Part(UI.Chip(about, "", function()
		local entry = Chosen()
		M.SetFavorite(entry.key, not M.IsFavorite(entry.key))
	end))
	about.favorite:SetPoint("TOPRIGHT", about, "TOPRIGHT", -8, -34)
	about.pin = Part(UI.Chip(about, "", function() PinThing(Chosen()) end))
	about.pin:SetPoint("TOPRIGHT", about, "TOPRIGHT", -8, -34)
	about.hint = Part(UI.Text(about, "note", "muted"))
	about.hint:SetPoint("BOTTOMLEFT", about, "BOTTOMLEFT", 14, 18)
	about.hint:SetText(L["Space bar: %s"]:format(L["Post"]))
	local function Changed()
		sure = nil
		M.DropPost()
		M.DropDeal()
		M.DrawMarket()
	end
	local function Step(step) return function()
		local entry = Chosen()
		local _, _, all = M.CostOf(offers, 1)
		local most = tab == "sell" and M.SellCount(entry) or goods and all or 1
		about.count:SetText(tostring(math.max(1, math.min(most, Count(about.count) + step))))
		Changed()
	end end
	about.less = Part(UI.SmallButton(about, "-", Step(-1)))
	about.count = Part(UI.Field(about, "", nil, Changed))
	about.count:SetSize(58, 26)
	about.count:SetMaxLetters(5)
	about.more = Part(UI.SmallButton(about, "+", Step(1)))
	about.all = Part(UI.SmallButton(about, L["All"], function() Step(100000)() end))
	about.count:SetPoint("LEFT", about.less, "RIGHT", 4, 0)
	about.more:SetPoint("LEFT", about.count, "RIGHT", 4, 0)
	about.all:SetPoint("LEFT", about.more, "RIGHT", 4, 0)
	about.count:HookScript("OnTextChanged", function(_, byHand) if byHand then K.Safe(Changed) end end)
	about.countName, about.priceName, about.hoursName = Part(UI.Text(about, "note", "muted")), Part(UI.Text(about, "note", "muted")), Part(UI.Text(about, "note", "muted"))
	about.countName:SetText(L["Count"])
	about.priceName:SetText(L["Price each"])
	about.hoursName:SetText(L["Duration"])
	for i, text in ipairs({ about.countName, about.priceName, about.hoursName }) do text:SetPoint("TOPLEFT", about, "TOPLEFT", 14, -78 - (i - 1) * 34) end
	about.price = Part(UI.Field(about, L["like 1g 20s"], nil, Changed))
	about.price:SetSize(150, 26)
	about.price:SetPoint("TOPLEFT", about, "TOPLEFT", 120, -106)
	about.price:HookScript("OnTextChanged", function(_, byHand)
		if not byHand then return end
		typed = about.price:GetText() ~= ""
		K.Safe(Changed)
	end)
	for i, words in ipairs({ AUCTION_DURATION_ONE, AUCTION_DURATION_TWO, AUCTION_DURATION_THREE }) do -- (they differ from game to game: "8 Hours")
		local chip = Part(UI.Chip(about, "", function()
			M.DB().marketTime = i
			Changed()
		end))
		chip:SetPoint("TOPLEFT", about, "TOPLEFT", 116 + (i - 1) * 62, -141)
		chip.words = L["%d h"]:format(tonumber(words:match("%d+")))
		about.hours[i] = chip
	end
	about.why = Part(UI.Text(about, "note", "muted"))
	about.why:SetPoint("TOPLEFT", about, "TOPLEFT", 14, -178)
	about.go = Part(UI.SmallButton(about, L["Buy"], function() Go() end, true))
	about.bid = Part(UI.Field(about, L["Your bid"], nil, Bid))
	about.bid:SetSize(110, 26)
	about.bid:SetPoint("BOTTOMLEFT", about, "BOTTOMLEFT", 14, 12)
	about.bidGo = Part(UI.SmallButton(about, L["Bid"], Bid))
	about.bidGo:SetPoint("LEFT", about.bid, "RIGHT", 4, 0)
	window.about = about
end

-- Buying and selling have the count in different places.
local function PlaceParts()
	about.less:ClearAllPoints()
	about.title:ClearAllPoints()
	about.titleRight:ClearAllPoints()
	if tab == "sell" then
		about.less:SetPoint("TOPLEFT", about, "TOPLEFT", 120, -72)
		about.title:SetPoint("TOPLEFT", about, "TOPLEFT", 18, -274)
	else
		about.less:SetPoint("BOTTOMLEFT", about, "BOTTOMLEFT", 14, 12)
		about.title:SetPoint("TOPLEFT", about, "TOPLEFT", 18, -84)
	end
	about.titleRight:SetPoint("TOPRIGHT", about, "TOPRIGHT", -18, -84)
end

local function CreateMarket()
	window = M.Window("market", function() return "card" end, function() M.DrawMarket() end, Close)
	M.market = window
	window.name:SetText(L["Auction house"])
	window.tabs, window.rows = {}, rows
	for i, own in ipairs(TABS) do window.tabs[i] = UI.Chip(window, "", function() M.MarketTab(own[1]) end) end
	window.gold = UI.Text(window, "note", "ink")
	window.gold:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -44)
	menu = M.Picker(window)
	window.menu = menu
	window.pane = M.Pane(window, function() Paint() end)
	window.tree, window.kinds = M.Pane(window, function() end), kinds
	CreateFilters()
	window.none = UI.Text(window, "body", "muted")
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowMarket()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.read = UI.SmallButton(window, L["Full Scan"], function()
		if not M.Scanned() then -- (what was found before is replaced by all there is)
			found, chosen.buy, busy = nil, nil, false
		end
		M.FullScan()
		M.DrawMarket()
	end)
	window.read:SetPoint("LEFT", window.game, "RIGHT", 6, 0)
	window.since = UI.Text(window, "note", "muted")
	window.since:SetPoint("LEFT", window.read, "RIGHT", 10, 0)
	window.check = UI.SmallButton(window, L["Compare prices"], function() M.CheckOwned() end)
	window.check:SetPoint("LEFT", window.game, "RIGHT", 6, 0)
	window.back = UI.SmallButton(window, "", BackNext)
	window.back:SetPoint("LEFT", window.check, "RIGHT", 6, 0)
	window.sum = UI.Text(window, "note", "muted")
	window.sum:SetPoint("LEFT", window.back, "RIGHT", 10, 0)
	CreateAbout()
	window.space = CreateFrame("Button", "KaelUIMarketPost", window)
	window.space:SetScript("OnClick", function() K.Safe(PostKey) end)
	hooksecurefunc(M, "DrawMarket", PlaceParts)
	window:HookScript("OnHide", function()
		menu:Hide()
		GameTooltip:Hide()
		M.DropDeal()
		M.DropPost()
		M.MarketSpace(false)
	end)
end

-- What it costs, on every thing's tooltip.
local function OnTooltip(tooltip, data)
	if not M.DB().marketTips or tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
	local item = data and data.id
	if not item or issecretvalue(item) then return end
	local price, when = M.SeenPrice(item)
	if not price then return end
	local usual, days = M.UsualOf(item)
	local r, g, b = Style.Color("muted")
	local r2, g2, b2 = Style.Color("ink")
	local old = time() - when
	local _, count = K.VendorPrice(data)
	tooltip:AddDoubleLine(old > 86400 and L["Auction house, for 1 (%s ago)"]:format(M.Span(old)) or L["Auction house, for 1"], Money(price), r, g, b, r2, g2, b2)
	if count and count > 1 then tooltip:AddDoubleLine(L["Auction house, for all %d"]:format(count), Money(price * count), r, g, b, r2, g2, b2) end
	if usual and days > 1 then tooltip:AddDoubleLine(L["Usual, for 1 (%d days)"]:format(days), Money(usual), r, g, b, r2, g2, b2) end
	local dust = M.DustOf(item)
	if dust then tooltip:AddDoubleLine(L["Disenchanted, for 1"], Money(dust), r, g, b, r2, g2, b2) end
end

function M.StartMarket()
	CreateMarket()
	M.StartMarketEvents()
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(...) K.Safe(OnTooltip, ...) end)
	hooksecurefunc("HandleModifiedItemClick", function(link) K.Safe(FromLink, link) end)
	local known = false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not AuctionHouseFrame then return end
		known = true
		AuctionHouseFrame:HookScript("OnShow", function() K.Safe(Opened) end)
		AuctionHouseFrame:HookScript("OnHide", function() K.Safe(M.FollowMarket) end)
		hooksecurefunc(AuctionHouseFrame, "SetPostItem", function(...) K.Safe(SellFromBag, ...) end)
		if AuctionHouseFrame:IsShown() then K.Safe(Opened) end
	end
	Know()
	local watch = CreateFrame("Frame")
	watch:RegisterEvent("ADDON_LOADED")
	watch:RegisterEvent("PLAYER_REGEN_ENABLED")
	watch:RegisterEvent("PLAYER_REGEN_DISABLED")
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		M.MarketSpace(event == "PLAYER_REGEN_ENABLED")
		if event == "PLAYER_REGEN_DISABLED" then return end
		if not window.closed then return end
		window.closed = false
		K.Safe(Close)
	end)
end
