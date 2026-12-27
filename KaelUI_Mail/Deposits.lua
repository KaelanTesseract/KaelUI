-- Deposits of the auction house: each is remembered when something goes up. A sale brings it back; what ran out or was taken
-- back has lost it, and that goes into the ledger. Posting is heard at the game's own commands, whoever gives them.
local _, M = ...
local K = KaelUI

local OLDEST = 45 * 86400
local posting, canceling

-- { { id, who, n = name, count, m = the deposit, ends }, ... }, oldest first
local function Open()
	local shared = K:GetShared("Mail")
	shared.deposits = shared.deposits or {}
	return shared.deposits
end

local function Hours(duration)
	local words = ({ AUCTION_DURATION_ONE, AUCTION_DURATION_TWO, AUCTION_DURATION_THREE })[duration]
	return tonumber(words and words:match("%d+")) or 48
end

local function Posting(place, duration, count, goods)
	posting = nil
	if not place or not place:IsValid() then return end
	local money = goods and C_AuctionHouse.CalculateCommodityDeposit(C_Item.GetItemID(place), duration, count) or not goods and C_AuctionHouse.CalculateItemDeposit(place, duration, count) or 0
	local name = C_Item.GetItemName(place)
	if name and money > 0 then posting = { who = UnitGUID("player"), n = name, count = count, m = money, ends = time() + Hours(duration) * 3600 } end
end

local function Drop(own)
	local open = Open()
	for i, other in ipairs(open) do if other == own then return table.remove(open, i) end end
end

local function Split(text) -- ("Runecloth (20)")
	local name, count = text:match("^(.+) %((%d+)%)$")
	return name or text, tonumber(count) or 1
end

local function Find(name, fits)
	local who = UnitGUID("player")
	for _, own in ipairs(Open()) do if own.who == who and own.n == name and fits(own) then return own end end
end

-- Something was sold, maybe only a part of it: so much of the deposit is back.
function M.DepositBack(item, deposit)
	local name, count = Split(item)
	local own = Find(name, function(own) return own.count >= count and own.m >= deposit end)
	if not own then return end
	own.count, own.m = own.count - count, own.m - deposit
	if own.count <= 0 then Drop(own) end
end

-- What the letter "Auction expired" tells: the ledger's line for it, or nil if nothing is known of the deposit.
local expired
function M.DepositLost(subject)
	expired = expired or "^" .. AUCTION_EXPIRED_MAIL_SUBJECT:gsub("[%(%)%.%-%+%[%]%?%*%^%$]", "%%%0"):gsub("%%s", "(.+)") .. "$"
	local item = subject and subject:match(expired)
	if not item then return end
	local name, count = Split(item)
	local now = time()
	local function Over(own) return own.ends <= now + 60 end
	local own = Find(name, function(own) return Over(own) and own.count == count end) or Find(name, Over)
	if own then return { "lost", item, -own.m, done = function() Drop(own) end } end
end

function M.StartDeposits()
	hooksecurefunc(C_AuctionHouse, "PostItem", function(place, duration, count) K.Safe(Posting, place, duration, count) end)
	hooksecurefunc(C_AuctionHouse, "ConfirmPostItem", function(place, duration, count) K.Safe(Posting, place, duration, count) end)
	hooksecurefunc(C_AuctionHouse, "PostCommodity", function(place, duration, count) K.Safe(Posting, place, duration, count, true) end)
	hooksecurefunc(C_AuctionHouse, "ConfirmPostCommodity", function(place, duration, count) K.Safe(Posting, place, duration, count, true) end)
	hooksecurefunc(C_AuctionHouse, "CancelAuction", function(id) K.Safe(function() canceling = { id = id, cost = C_AuctionHouse.GetCancelCost(id) or 0 } end) end)
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "AUCTION_HOUSE_AUCTION_CREATED", "AUCTION_CANCELED", "AUCTION_HOUSE_CLOSED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, id)
		if event == "AUCTION_HOUSE_CLOSED" then
			posting, canceling = nil, nil
		elseif event == "AUCTION_HOUSE_AUCTION_CREATED" then
			local own = posting
			posting = nil
			if own then
				own.id = id
				table.insert(Open(), own)
			end
		elseif canceling then
			local was = canceling
			canceling = nil
			if id ~= was.id then return end -- (0: it didn't work)
			for _, own in ipairs(Open()) do
				if own.id == was.id then
					Drop(own)
					return K.Safe(M.WriteBook, { { "lost", own.count > 1 and ("%s (%d)"):format(own.n, own.count) or own.n, -own.m - was.cost } })
				end
			end
		end
	end)
	local open, now = Open(), time()
	for i = #open, 1, -1 do if open[i].ends < now - OLDEST then table.remove(open, i) end end
end
