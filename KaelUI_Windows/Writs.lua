-- The addon Craftman's Helper (by Emsw0rth) with ours: its lists as a page of our auction house, our prices for its sums, its searches in
-- our window, and the name of its next stop at our arrow. It stays an addon of its own: everything here only talks to it while it runs.
local _, M = ...
local K = KaelUI

local DAY = 86400
local EDGE = 4 -- (between our window's edge and its lists)

local theirs, holder -- the addon once it was found fit; the frame its lists are drawn into

local function Has(own, ...)
	if type(own) ~= "table" then return false end
	for i = 1, select("#", ...) do if type(own[(select(i, ...))]) ~= "function" then return false end end
	return true
end

function M.WritsReady() return theirs ~= nil and M.DB().writs end

local function Ours() return M.WritsReady() and M.market:IsShown() end

-- ---- the page in the auction house ------------------------------------------------------------------------------------------------------------
-- Its lists move into whichever frame is showing: ours, or its own tab in the game's window.
function M.PlaceWrits(show, x, y, width, height)
	if not holder then return end
	if not show then return holder:Hide() end
	local before = holder:IsShown() and holder.wide == width and holder.high == height -- (the game rounds the sizes it tells)
	holder.wide, holder.high = width, height
	holder:ClearAllPoints()
	holder:SetPoint("TOPLEFT", M.market, "TOPLEFT", x + EDGE, -y)
	holder:SetSize(width - 2 * EDGE, height)
	holder:Show()
	if before and theirs.AuctionTab.holder == holder then return end
	theirs.AuctionTab:Use(holder)
	theirs.AuctionTab:Build()
end

-- Back to the game's window: its own tab may be the open one there.
function M.LeaveWrits()
	if not holder then return end
	holder:Hide()
	local tab = theirs.AuctionTab
	if tab.tabHolder and tab.tabHolder:IsVisible() and tab.holder ~= tab.tabHolder then
		tab:Use(tab.tabHolder)
		tab:Build()
	end
end

local function Pages(own)
	local tab = own.AuctionTab
	holder = CreateFrame("Frame", nil, M.market)
	holder:Hide()
	-- What it would search in the game's window (which is out of sight) is searched in ours.
	local ShowItem, SearchText = tab.ShowInBuyScreen, tab.SearchText
	function tab.ShowInBuyScreen(self, item, ...)
		if not Ours() then return ShowItem(self, item, ...) end
		local name = C_Item.GetItemNameByID(item)
		if name then return M.SearchFor(name) end
		C_Item.RequestLoadItemDataByID(item) -- (never seen yet: the name comes a moment later)
		C_Timer.After(0.5, function() K.Safe(function()
			name = C_Item.GetItemNameByID(item)
			if name and Ours() then M.SearchFor(name) end
		end) end)
	end
	function tab.SearchText(self, text, ...)
		if not Ours() then return SearchText(self, text, ...) end
		if not text or text == "" then return false end
		M.SearchFor(text)
		return true
	end
	-- Opened from its own window ("Search at the Auction House").
	hooksecurefunc(tab, "Open", function() K.Safe(function() if Ours() then M.MarketTab("writs") end end) end)
end

-- ---- prices -------------------------------------------------------------------------------------------------------------------------------------
-- It keeps the prices of its own searches and lets the newest one count. Ours join there, with their age.
local function Sums(own)
	local scan = own.AHScan
	local Price, HasData = scan.Price, scan.HasData
	function scan.Price(item)
		local price, age = Price(item)
		if not M.DB().writs then return price, age end
		local seen, when = M.SeenPrice(item)
		if not seen or not when then return price, age end
		local days = math.max(0, time() - when) / DAY
		if not price or days < (age or 1) then return seen, days end
		return price, age
	end
	function scan.HasData() return HasData() or M.DB().writs and M.LastScan() ~= nil or false end

	-- One search at a time: ours waits while it asks, and goes on when it is done.
	hooksecurefunc(scan, "Start", function() if Ours() then M.BreakScan() end end)
	hooksecurefunc(own.AuctionTab, "OnProgress", function(_, _, _, _, finished) K.Safe(function()
		if finished and Ours() then M.OwedScan() end
	end) end)
	hooksecurefunc(M, "FavoritesAfterScan", function() K.Safe(function() -- (all prices are new)
		if not M.WritsReady() then return end
		if own.AuctionTab:Showing() and not scan:IsRunning() then own.AuctionTab:Build() end
		own.UI:Redraw()
	end) end)
end

-- ---- the arrow ----------------------------------------------------------------------------------------------------------------------------------
-- Its route sets the game's mark on the map, which our arrow follows; so the arrow can say whom it leads to.
local function Way(own)
	if not Has(own.Nav, "Add", "Arrow") then return end
	local function Name(point)
		if K.NameMark and type(point) == "table" and point.map and point.x and point.y then K:NameMark(point.map, point.x / 100, point.y / 100, point.title) end
	end
	hooksecurefunc(own.Nav, "Add", function(_, _, point, arrow) if arrow then K.Safe(Name, point) end end)
	hooksecurefunc(own.Nav, "Arrow", function(_, handle) K.Safe(Name, handle and handle.point) end)
end

function M.OpenWrits() if theirs then theirs.UI:Toggle() end end

function M.StartWrits()
	local own = CraftmansHelper
	if not Has(own) or not Has(own.UI, "Toggle", "Redraw") or not Has(own.AHScan, "Price", "HasData", "Start", "IsRunning")
		or not Has(own.AuctionTab, "Use", "Build", "Open", "Showing", "ShowInBuyScreen", "SearchText", "OnProgress") then return end
	theirs = own
	Pages(own)
	Sums(own)
	Way(own)
end
