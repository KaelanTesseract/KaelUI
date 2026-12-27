-- The trade window in our look: the game's pictures gone, its buttons and money field still its own.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local function run(closed)
	local G = dofile(lib .. "world.lua")
	local H, W = G.H, G.W
	local check = closed and assert or G.check -- (only the last run is counted: the first stops at once)
	hooksecurefunc = function(object, method, after)
		if type(object) == "string" then object, method, after = _G, object, method end
		local before = assert(object[method])
		object[method] = function(...) before(...) after(...) end
	end
	function CreateFont() return { SetFont = function() end, SetTextColor = function() end } end
	C_AddOns = C_AddOns or {}
	C_AddOns.IsAddOnLoaded = function() return false end
	dofile(lib .. "trade.lua")(G)
	for _, coin in ipairs({ "Gold", "Silver", "Copper" }) do _G["TradePlayerInputMoneyFrame" .. coin].forbidden = closed end
	local K = G.load()
	local M = {}
	H.loadModule("KaelUI_Skins", M)
	G.start()
	G.tick()
	G.trade.mine[1] = { "Copper Ore", 134, 20, 1 }
	G.trade.theirs[2] = { "Blue Sword", 135, 1, 3 }
	G.openTrade()
	G.tick()
	check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
	check(TradeFrame.leftBorderBar.alpha == 0 and TradeFrame.NineSlice.alpha == 0 and TradeFrame.RecipientOverlay.alpha == 0 and TradeRecipientItemsInset.alpha == 0, "the game's grounds are gone")
	local b = TradeRecipientItem2ItemButton
	check(b.Normal.alpha == 0 and b.IconBorder.alpha == 0 and b.icon.alpha ~= 0 and b.icon:IsShown(), "of a slot only the item's picture stays")
	check(TradeFrameTradeButton.WarningIcon.alpha ~= 0, "the warning about a changed offer stays")
	check(TradePlayerItem7.flask.alpha == 0.45 and TradePlayerItem7.SlotTexture.alpha == 0, "the flask of the last row stays, pale")
	local states = {}
	for _, t in ipairs({ TradeFrame:GetRegions() }) do if t.text == K.L["Agrees"] then states[#states + 1] = t end end
	local function agreed() local n = 0 for _, t in ipairs(states) do if t:IsShown() then n = n + 1 end end return n end
	check(#states == 2 and agreed() == 0, "nobody has agreed yet")
	TradeFrame_SetAcceptState(0, 1)
	check(agreed() == 1, "the other side agrees")
	TradeFrame_SetAcceptState(1, 1)
	check(agreed() == 2, "both")
	TradeFrame_SetAcceptState(0, 0)
	check(agreed() == 0, "an offer changed: neither")
	TradeFrame_SetAcceptState(1, 0)
	TradeFrame:Hide()
	G.openTrade()
	check(agreed() == 0, "the next trade starts anew")
	TradeFrameTradeButton:Click()
	check(G.trade.clicked == "TradeFrameTradeButton", "the button is the game's")
	local gold = TradePlayerInputMoneyFrameGold
	check(gold.texture.alpha ~= 0 and (gold.left.alpha == 0) == not closed, closed and "a closed money field is left alone" or "the money field in our look")
	check((W.blockedMessages or 0) == 0 and #G.errors == 0, "nothing blocked: " .. tostring(G.errors[1]))
	return G
end
run(true)
run(false).finish()
