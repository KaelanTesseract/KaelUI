-- The ledger: what mail and the auction house brought and cost. It listens to the game's own commands, so letters emptied by
-- another addon or in the game's window count too, and writes a line only once the game says it worked.
local _, M = ...
local K = KaelUI

local KEEP, MOST = 90 * 86400, 4000 -- (seconds, lines)
local taking, sending, sendMoney -- what was asked for and isn't answered yet

local function Book()
	local shared = K:GetShared("Mail")
	shared.book = shared.book or {}
	return shared.book
end

function M.IsOwn(name)
	for _, char in ipairs(K.State.Characters()) do
		if char.name == name then return true end
	end
	return false
end

-- kind: "sold", "bought", "got", "sent", "paid" (cash on delivery), "post" or "lost" (a deposit); money is negative when it went away.
local function Write(kind, name, money, own)
	if money == 0 then return end
	local book = Book()
	book[#book + 1] = { t = time(), who = UnitGUID("player"), k = kind, n = name, m = money, own = own or nil }
	if #book > MOST then table.remove(book, 1) end
end

local function WriteAll(lines)
	for _, line in ipairs(lines) do
		Write(unpack(line, 1, 4))
		if line.done then line.done() end
	end
	M.Draw()
end
M.WriteBook = WriteAll

local function Bill(index)
	local kind, item, _, bid, _, deposit, _, _, _, _, count = GetInboxInvoiceInfo(index)
	return kind, (count or 1) > 1 and ("%s (%d)"):format(item or "", count) or item, bid or 0, deposit or 0
end

local function MoneyLine(letter)
	if letter.money == 0 then return end
	local kind, item, _, deposit = Bill(letter.index)
	if kind == "seller" then return { "sold", item or letter.subject, letter.money - deposit, done = item and function() M.DepositBack(item, deposit) end } end
	if letter.auction then return end -- (an outbid bid coming back is no income)
	return { "got", letter.sender, letter.money, M.IsOwn(letter.sender) }
end

local function ItemLines(letter, all)
	local lines = {}
	if letter.cod > 0 then lines[1] = { "paid", letter.sender, -letter.cod } end
	local kind, item, bid = Bill(letter.index)
	-- (once for each letter: with the last thing in it)
	if kind == "buyer" and (all or letter.items == 1) then lines[#lines + 1] = { "bought", item or letter.subject, -bid } end
	if letter.auction and not kind and (all or letter.items == 1) then lines[#lines + 1] = M.DepositLost(letter.subject) end
	return lines
end

local function Take(lines) taking = #lines > 0 and { lines = lines, money = GetMoney() } or nil end

function M.StartBook()
	hooksecurefunc("TakeInboxMoney", function(index) K.Safe(function()
		local letter = M.Read(index)
		if letter then Take({ MoneyLine(letter) }) end
	end) end)
	hooksecurefunc("TakeInboxItem", function(index) K.Safe(function()
		local letter = M.Read(index)
		if letter then Take(ItemLines(letter)) end
	end) end)
	hooksecurefunc("AutoLootMailItem", function(index) K.Safe(function()
		local letter = M.Read(index)
		if not letter then return end
		local lines = ItemLines(letter, true)
		lines[#lines + 1] = MoneyLine(letter)
		Take(lines)
	end) end)
	hooksecurefunc("SetSendMailMoney", function(money) sendMoney = money end)
	hooksecurefunc("SendMail", function(to) K.Safe(function()
		sending = { { "post", to, -GetSendMailPrice() } }
		if (sendMoney or 0) > 0 then sending[2] = { "sent", to, -sendMoney, M.IsOwn(to) } end
	end) end)
	M.StartDeposits()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "MAIL_SUCCESS", "MAIL_FAILED", "MAIL_SEND_SUCCESS", "PLAYER_MONEY" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "MAIL_FAILED" then
			taking, sending = nil, nil
		elseif event == "MAIL_SEND_SUCCESS" then
			local lines = sending
			sending = nil
			if lines then K.Safe(WriteAll, lines) end
		elseif taking and (event == "MAIL_SUCCESS" or GetMoney() ~= taking.money) then
			local lines = taking.lines
			taking = nil
			K.Safe(WriteAll, lines)
		end
	end)
	local shared, book, since = K:GetShared("Mail"), Book(), time() - KEEP
	shared.bookSince = shared.bookSince or book[1] and book[1].t or time()
	-- What is too old.
	while book[1] and book[1].t < since do table.remove(book, 1) end
end

function M.BookSince() return K:GetShared("Mail").bookSince or time() end

-- The lines from `since` on, newest first, and their sums. Money between one's own characters is neither earned nor spent.
function M.ReadBook(since, who)
	local list, got, spent = {}, 0, 0
	local book = Book()
	for i = #book, 1, -1 do
		local line = book[i]
		if line.t >= since and (not who or line.who == who) then
			list[#list + 1] = line
			if not line.own then
				if line.m > 0 then got = got + line.m else spent = spent - line.m end
			end
		end
	end
	return list, got, spent
end
