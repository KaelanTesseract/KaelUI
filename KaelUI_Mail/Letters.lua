-- The letters: what is in the box, which kind each is, and finding one again after the box has changed.
local _, M = ...
local K = KaelUI
local L = K.L
local UI = K.UI

M.filter, M.search = "all", nil

-- "Sale successful: %s" and its like, as patterns: letters from the auction house that carry no bill are known by them.
local subjects
local function Subjects()
	if subjects then return subjects end
	subjects = {}
	for _, name in ipairs({ "AUCTION_SOLD_MAIL_SUBJECT", "AUCTION_EXPIRED_MAIL_SUBJECT", "AUCTION_REMOVED_MAIL_SUBJECT", "AUCTION_WON_MAIL_SUBJECT", "AUCTION_OUTBID_MAIL_SUBJECT" }) do
		local text = _G[name]
		if type(text) == "string" then
			subjects[#subjects + 1] = "^" .. text:gsub("%%s", "\1"):gsub("%p", "%%%0"):gsub("\1", ".*") .. "$"
		end
	end
	return subjects
end

local function FromAuction(index, subject)
	if GetInboxInvoiceInfo(index) then return true end
	for _, pattern in ipairs(Subjects()) do
		if subject:find(pattern) then return true end
	end
	return false
end

function M.Read(index)
	if index < 1 or index > (GetInboxNumItems()) then return end
	local package, stationery, sender, subject, money, cod, days, items, wasRead, returned, _, canReply, gm = GetInboxHeaderInfo(index)
	local letter = { index = index, icon = package or stationery, sender = sender or UNKNOWN, subject = subject or "", money = money or 0, cod = cod or 0,
		days = days or 0, items = items or 0, read = wasRead, canReply = canReply and sender ~= nil, gm = gm }
	letter.auction = FromAuction(index, letter.subject)
	letter.player = not letter.auction and (canReply or returned or letter.cod > 0) or false
	return letter
end

function M.Matches(letter)
	if M.filter == "auction" and not letter.auction or M.filter == "player" and not letter.player then return false end
	return not M.search or (letter.sender .. "\n" .. letter.subject):lower():find(M.search, 1, true) ~= nil
end

function M.Letters()
	local list = {}
	for index = 1, (GetInboxNumItems()) do
		local letter = M.Read(index)
		if M.Matches(letter) then list[#list + 1] = letter end
	end
	return list
end

-- Emptied letters vanish and the others move up, so a number alone says nothing: sender, subject and age have to fit too.
function M.Same(a, b)
	return a ~= nil and b ~= nil and a.sender == b.sender and a.subject == b.subject and math.abs(a.days - b.days) < 0.02
end

function M.Find(ref)
	local best
	for index = 1, (GetInboxNumItems()) do
		local letter = M.Read(index)
		if M.Same(ref, letter) and (not best or math.abs(index - ref.index) < math.abs(best.index - ref.index)) then best = letter end
	end
	return best
end

-- Money without a trailing "0c".
function M.Coins(money)
	return (UI.Coins(money):gsub(" 0|cff%x%x%x%x%x%x[^|]*|r", ""))
end

function M.Days(days)
	if days >= 1 then return L["%d d"]:format(days) end
	return L["%d h"]:format(math.max(1, math.floor(days * 24)))
end

function M.Worth(letter)
	if letter.cod > 0 then return L["COD %s"]:format(M.Coins(letter.cod)) end
	if letter.money > 0 then return M.Coins(letter.money) .. (letter.items > 0 and " +" .. letter.items or "") end
	if letter.items > 0 then return letter.items == 1 and L["1 item"] or L["%d items"]:format(letter.items) end
	return ""
end
