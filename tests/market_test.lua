local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
check("it starts without errors", #G.errors == 0, G.errors[1])
local window, L = M.market, K.L
local about = window.about
local function names() local t = {} for _, row in ipairs(window.rows) do if row:IsShown() then t[#t + 1] = row.name:GetText() end end return table.concat(t, ",") end
local function row(name) for _, own in ipairs(window.rows) do if own:IsShown() and own.name:GetText() == name then return own end end end
local function last(n) return G.calls[#G.calls - (n or 0)] end
local function count(what) local n = 0 for _, own in ipairs(G.calls) do if own:find(what, 1, true) then n = n + 1 end end return n end
local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local press = G.press
local function write(field, text) -- (as typed by hand)
	field:SetText(text)
	field:GetScript("OnTextChanged")(field, true)
end

G.market = { [901] = { "Runecloth", 1, true, 100 }, [902] = { "Peacebloom", 1, true, 5 }, [903] = { "Sword", 3, false, 5000, 2 }, [904] = { "Bound", 1, false, 0 } }
G.market[904].bound = true
for id, own in pairs(G.market) do G.things[id] = { own[1], own[2], 7, 0 } end
for bag in pairs(G.bags) do for slot = #G.bags[bag], 1, -1 do G.bags[bag][slot] = nil end end
G.bags[0][1], G.bags[0][2], G.bags[0][3], G.bags[1][1] = { id = 901, count = 20 }, { id = 903, count = 1 }, { id = 904, count = 1 }, { id = 901, count = 5 }
G.money = 1000000
G.found = { { 901, 1000, 60 }, { 903, 90000, 2 } }
G.offers[901] = { { 1000, 10 }, { 1000, 10, 4 }, { 1200, 30 } }
G.offers[903] = { { 90000, 1, 0, 71, 50000, "[Sword]" }, { nil, 1, 0, 72, 40000, "[Sword]" } }

check("closed at first", not window:IsShown())
G.openMarket()
check("opens with the auction house, whose own window is unseen", window:IsShown() and AuctionHouseFrame.alpha == 0)
check("own auctions and bids are asked for", count("owned") == 1 and count("bids") == 1)

-- Searching
window.search:SetText("rune")
window.low:SetText("10")
press(window.go)
check("the search goes out", last() == "browse rune 0" and G.query.minLevel == 10 and G.query.maxLevel == nil)
G.answer()
check("what was found is listed", names() == "Runecloth,Sword", names())
check("the price stands beside it", plain(row("Runecloth").price:GetText()) == "10s")
press(window.filter)
press(window.menu.chips[1])
check("only what I can use", last() == "browse rune 1" and G.query.filters[1] == 2)
G.answer()
local function kind(name) for _, own in ipairs(window.kinds) do if own:IsShown() and own.name:GetText() == name then return own end end end
check("the kinds stand on the left, without the token", kind("Waffen") and kind("Handwerkswaren") and not kind("Token") and not kind("Einhand"))
press(kind("Waffen"))
check("a kind of things", G.query.itemClassFilters[1].classID == 2)
G.answer()
check("a finer kind shows up", kind("Einhand") ~= nil)
press(kind("Einhand"))
check("and is asked for", G.query.itemClassFilters[1].subClassID == 7 and kind("Einhand").on and kind("Waffen").open)
G.answer()
press(kind("Einhand"))
check("once more: all of the kind above", G.query.itemClassFilters[1].subClassID == nil and kind("Waffen").on)
G.answer()
press(kind(L["All kinds"]))
check("and everything again", G.query.itemClassFilters == nil and not kind("Einhand"))
G.answer()
press(window.titles[3])
press(window.titles[3])
check("sorted by price, dear first", names() == "Sword,Runecloth", names())
G.ready = false
local before = #G.calls
press(window.go)
check("a busy game is not asked", #G.calls == before)
G.ready = true
W.fireEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
check("but as soon as it is ready", last() == "browse rune 1")
G.answer()

-- Buying goods
press(row("Runecloth"), "LeftButton")
check("its offers are asked for", last() == "offers 901")
G.answer()
check("same prices are one line, one's own are named", plain(about.offers[1].price:GetText()) == "10s" and about.offers[1].count:GetText() == L["%d, %d of them yours"]:format(20, 4), about.offers[1].count:GetText())
write(about.count, "20")
M.DrawMarket()
check("the cost leaves out one's own", plain(about.pairs[1][2]:GetText()) == "2g 8s", plain(about.pairs[1][2]:GetText()))
press(about.go)
check("buying starts with the click", last() == "buy 901 20")
G.answer()
check("at the same price it goes through", count("confirm 901 20") == 1)
check("and the prices are asked anew", last() == "offers 901")
check("it says so", M.MarketSaid() == L["Bought. It is in your mailbox."] or M.MarketSaid() == nil, M.MarketSaid())
G.quote = 30000
write(about.count, "20")
press(about.go)
G.answer()
check("a higher price is not paid unasked", count("confirm 901 20") == 1 and M.DealAsks() ~= nil)
check("the button names the new one", plain(about.go.label:GetText()):find("3g") ~= nil)
press(about.go)
check("a second click pays it", count("confirm 901 20") == 2)
G.answer()
G.quote = nil
write(about.count, "500")
M.DrawMarket()
before = #G.calls
press(about.go)
check("more than there is can't be bought", #G.calls == before)
write(about.count, "20")
G.money = 10
press(about.go)
check("nor without the gold", #G.calls == before and select(2, M.MarketSaid()))
G.money = 1000000
write(about.count, "1")
press(about.offers[2])
check("a click on a price takes all up to it", about.count:GetText() == "46", about.count:GetText())

-- Dear things want a second click
local shared = KaelUIDB.Prices.auctions
local realm = next(shared)
shared[realm][901].days = { [math.floor(time() / 86400) - 20] = 100, [math.floor(time() / 86400)] = 100, [math.floor(time() / 86400) - 1] = 100 }
G.found = { { 901, 1000, 60 }, { 903, 90000, 2 } }
W.fireEvent("AUCTION_HOUSE_FAVORITES_UPDATED")
G.tick()
write(about.count, "10")
before = count("buy 901")
press(about.go)
check("far above the usual price: ask first", count("buy 901") == before)
press(about.go)
check("then buy", count("buy 901") == before + 1)
G.answer()
check("old days are forgotten", shared[realm][901].days[math.floor(time() / 86400) - 20] == nil)

-- Single pieces
press(row("Sword"), "LeftButton")
G.answer()
press(about.go)
check("a piece is not bought at once", count("bid 71") == 0)
do -- the first one was sold meanwhile, a dearer one stands in its place
	local id = 903
	local first = table.remove(G.offers[id], 1)
	table.insert(G.offers[id], 1, { 990000, 1, 0, 79, 50000, "[Sword]" })
	M.DrawMarket()
	press(about.go)
	check("another one than asked about: asked again", count("bid 79") == 0)
	G.offers[id][1] = first
	M.DrawMarket()
	press(about.go)
	check("and once more for the first", count("bid 71") == 0)
end
press(about.go)
check("but with the second click", last() == "bid 71 90000", last())
press(about.offers[2])
check("the one without a buyout can only be bid on", plain(about.bid:GetText()) ~= "")
about.bid:SetText("4g 50s")
press(about.bidGo)
press(about.bidGo)
check("a bid", last() == "bid 72 45000", last())
about.bid:SetText("1g")
press(about.bidGo)
press(about.bidGo)
check("too low a bid stays here", last() == "bid 72 45000")
press(about.favorite)
check("favorites", G.favorites[903])
G.answer()
press(window.favorites)
check("and all of them at once", last() == "favorites")
G.answer()

-- Selling
G.offers[901] = { { 1000, 20 }, { 1200, 30 } }
press(window.tabs[2])
check("what can be sold, stacks together, nothing bound", names() == table.concat({ L["Weapons"], "Sword", L["Trade goods"], "Runecloth" }, ","), names())
G.market[901][4] = 951
M.DrawMarket()
check("a vendor pays more: said in the list", row("Runecloth").share:GetText() == L["Vendor more"], row("Runecloth").share:GetText())
G.market[901][4] = 950
M.DrawMarket()
check("just as much: not", row("Runecloth").share:GetText() ~= L["Vendor more"])
G.market[901][4] = nil
press(row("Runecloth"), "LeftButton")
check("all of it", about.count:GetText() == "25")
check("the times are the game's", about.hours[1].text:GetText() == "2 h" and about.hours[2].text:GetText() == "8 h" and about.hours[3].text:GetText() == "24 h", about.hours[1].text:GetText())
G.answer()
check("suggested: just under the cheapest", about.price:GetText() == "9" .. L["s"], about.price:GetText())
check("what comes in, less the cut", plain(about.pairs[1][2]:GetText()) == "2g 13s 75c", plain(about.pairs[1][2]:GetText()))
press(about.hours[1])
check("the time is kept", K:GetDB("Windows").marketTime == 1)
check("the deposit", plain(about.pairs[2][2]:GetText()) == "1s 50c")
press(about.go)
check("it goes up", last() == "post goods 0/1 1 25 900", last())
G.answer()
press(row("Runecloth"), "LeftButton")
G.answer()
write(about.price, "50c")
before = count("post goods")
press(about.go)
check("less than a vendor pays: ask first", count("post goods") == before and about.note:GetText() == L["That is less than half of what others ask: %s."]:format(K.UI.Coins(1000)) or about.note:GetText() == L["A vendor pays more: %s each."]:format(K.UI.Coins(100)), about.note:GetText())
check("whole silver only", M.Rounded(50) == 100 and M.Rounded(150) == 200)
G.postAsks = true
press(about.go)
check("the game may ask again", count("post goods") == before + 1 and count("confirm goods") == 0)
press(about.go)
check("and gets its answer", count("confirm goods") == 1)
G.postAsks = false
G.answer()
do -- something else lies in the place by now
	press(row("Runecloth"), "LeftButton")
	G.answer()
	local held = {}
	for bag = 0, 5 do for _, item in pairs(G.bags[bag] or {}) do if type(item) == "table" then held[item] = item.id item.id = 902 end end end
	before = count("post")
	write(about.price, "20s")
	press(about.go)
	press(about.go)
	check("never another thing", count("post") == before)
	for item, id in pairs(held) do item.id = id end
end
G.bags[0][1], G.bags[1][1] = { id = 902, count = 1 }, nil
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()
press(row("Sword"), "LeftButton")
G.answer()
press(about.go)
check("a piece of gear with its price", last():find("^post 0/2 1 1 nil 89900") ~= nil, last())
G.bags[0][2] = nil
G.answer()
G.tick()
check("then the one below it is next", about.name:GetText() == "Peacebloom", about.name:GetText())
press(window.tabs[1])
AuctionHouseFrame:SetPostItem(ItemLocation:CreateFromBagAndSlot(0, 1))
check("a right click in the bags opens selling", row("Peacebloom") ~= nil and about.name:GetText() == "Peacebloom")

-- Kept on top, and the space bar
local window_space = false
function SetOverrideBindingClick(owner, _, key, button) assert(not InCombatLockdown() and owner == window.space and key == "SPACE" and button == "KaelUIMarketPost") window_space = true end
function ClearOverrideBindings(owner) if owner == window.space then assert(not InCombatLockdown()) window_space = false end end
local function space() if window_space then press(window.space) end end
G.bags[0][1], G.bags[0][2], G.bags[1][1] = { id = 902, count = 1 }, { id = 903, count = 1 }, { id = 901, count = 5 }
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()
M.MarketSpace(false)
press(row("Runecloth"), "RightButton")
press(row("Peacebloom"), "RightButton")
check("kept on top", names():find(L["Kept on top"] .. ",Peacebloom,Runecloth,", 1, true) == 1, names())
press(row("Peacebloom"), "RightButton")
check("and no longer", names():find(L["Kept on top"] .. ",Runecloth,", 1, true) == 1, names())
press(row("Peacebloom"), "RightButton")
press(row("Peacebloom"), "LeftButton")
check("the space bar is ours now", window_space and about.hint:IsShown() and about.pin.on)
local function posts() return count("post") end
before = posts()
G.now = G.now + 60
press(row("Peacebloom"), "LeftButton")
space()
check("not before the prices are there", posts() == before and M.MarketSaid() == L["The prices are still on their way."])
G.answer()
write(about.price, "3g")
space()
space()
check("posted once, however often it is pressed", posts() == before + 1, posts() - before)
G.bags[0][1] = nil
G.answer()
G.tick()
check("the next one kept on top", about.name:GetText() == "Runecloth", about.name:GetText())
G.answer()
write(about.price, "3g")
space()
G.bags[1][1] = nil
G.answer()
G.tick()
check("after the last of them it stops", posts() == before + 2 and about.empty:IsShown() and M.MarketSaid() == L["That was the last one."] and not window_space, posts() - before)
press(row("Sword"), "LeftButton")
G.combat = false
W.fireEvent("PLAYER_REGEN_DISABLED")
check("in a fight it is the game's", not window_space)
W.fireEvent("PLAYER_REGEN_ENABLED")
check("and ours again after it", window_space)
press(window.tabs[1])
check("only while selling", not window_space)
press(window.tabs[2])
K:GetDB("Windows").marketSpace = false
M.DrawMarket()
check("it can be switched off", not window_space and not about.hint:IsShown())
K:GetDB("Windows").marketSpace = true
G.bags[0][2], G.bags[0][1] = nil, { id = 902, count = 1 }
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()

-- One's own
G.owned = { { auctionID = 11, itemKey = { itemID = 901, itemLevel = 0, itemSuffix = 0 }, status = 0, quantity = 5, buyoutAmount = 1500, timeLeftSeconds = 7200 },
	{ auctionID = 12, itemKey = { itemID = 903, itemLevel = 0, itemSuffix = 0 }, status = 1, quantity = 1, buyoutAmount = 90000 } }
G.myBids = { { auctionID = 13, itemKey = { itemID = 903, itemLevel = 0, itemSuffix = 0 }, timeLeft = 1, minBid = 60000, bidAmount = 55000, bidder = "someone" } }
press(window.tabs[3])
G.answer()
check("sold, running and bids", names() == table.concat({ L["Sold: the gold is on its way by mail"], "Sword", L["Up for sale"], "Runecloth", L["Your bids"], "Sword" }, ","), names())
press(window.check)
G.answer()
check("compared with the others", row("Runecloth").share:GetText() == L["undercut"], row("Runecloth").share:GetText())
press(window.back)
check("the undercut one comes back", last() == "cancel 11", last())
G.answer()
press(row("Runecloth"), "LeftButton")
before = count("cancel")
press(about.go)
check("one by hand: ask first", count("cancel") == before)
press(about.go)
check("then take it back", count("cancel") == before + 1)
G.answer()

-- All prices
press(window.tabs[1])
local function page(...) local t = {} for i, own in ipairs({ ... }) do t[i] = { itemKey = { itemID = own[1], itemLevel = own[3] or 0, itemSuffix = own[4] or 0 }, minPrice = own[2], totalQuantity = 1 } end return t end
G.found, G.auctions, G.moreFound = {}, page({ 902, 300 }, { 903, 100, 20, 55 }), true
press(window.read)
check("the full scan asks for everything", last() == "browse  0" and M.Scanned() == 0 and window.read.label.text == L["Stop"], last())
G.answer()
check("then for the next page", last() == "more" and M.Scanned() == 2, last())
W.fireEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", page({ 903, 70000, 20 }, { 903, 90000, 30 }))
check("and the next", count("more") >= 2 and M.Scanned() == 4)
G.moreFound = false
W.fireEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", page({ 902, 400 }))
G.tick()
check("done: the cheapest of each", not M.Scanned() and (M.SeenPrice(902)) == 300 and M.LastScan() ~= nil, tostring(M.SeenPrice(902)))
check("gear with a name's ending doesn't count", (M.SeenPrice(903)) == 70000, tostring(M.SeenPrice(903)))
press(window.read)
check("it may be done again at once", M.Scanned() == 0)
press(window.read)
check("and stopped", not M.Scanned())
press(window.read)
press(window.go)
check("a search of one's own comes first", not M.Scanned() and last():find("^browse"))
G.answer()
G.auctions = {}
function GameTooltip:AddDoubleLine(a, b) G.tip[#G.tip + 1] = a .. " " .. b end
G.tip = {}
local tip = G.tipCalls and G.tipCalls[Enum.TooltipDataType.Item]
if tip then
	tip(GameTooltip, { id = 902 })
	check("the price on tooltips", #G.tip == 1, #G.tip)
	G.tip, G.market[902][4] = {}, 300
	tip(GameTooltip, { id = 902, lines = { { type = Enum.TooltipDataLineType.SellPrice, price = 1500 } } })
	check("of a stack: for one and for all", #G.tip == 2 and G.tip[1]:find("^" .. L["Auction house, for 1"]) and G.tip[2]:find(L["Auction house, for all %d"]:format(5), 1, true), table.concat(G.tip, "|"))
	G.tip = { 1 }
	K:GetDB("Windows").marketTips = false
	tip(GameTooltip, { id = 902 })
	check("only if wanted", #G.tip == 1)
end
check("money as one types it", M.CopperOf("1g 20s 5c") == 12005 and M.CopperOf("1,5") == 15000 and M.CopperOf("80s") == 8000 and M.CopperOf("x") == nil)

-- Closing
G.combat = true
press(window.cross)
check("in a fight only ours closes", not window:IsShown() and AuctionHouseFrame:IsShown())
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check("the game's follows after it", not AuctionHouseFrame:IsShown())
G.openMarket()
press(window.game)
check("the game's own window", not window:IsShown() and AuctionHouseFrame.alpha == 1)
check("no errors", #G.errors == 0, G.errors[1])
G.finish()
