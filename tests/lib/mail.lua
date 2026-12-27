-- A mailbox that behaves like the game's: one command at a time, answered later (G.answer), emptied auction letters vanish and
-- the others move up. Load bags.lua first.
return function(G)
	-- The game's completion of names: G.known { name, priority }; what begins with the text, our Battle.net friends G.pals.
	Enum.AutoCompleteEntryFlag = { InGroup = 1, InGuild = 2, Friend = 4, Bnet = 8, InteractedWith = 16, Online = 32, InAOI = 64, AccountCharacter = 128, RecentPlayer = 256 }
	Enum.AutoCompletePriority = { Other = 0, Interacted = 1, InGroup = 2, Guild = 3, Friend = 4, AccountCharacter = 5, AccountCharacterSameRealm = 6 }
	G.known, G.pals = {}, {}
	C_AutoComplete = { GetAutoCompleteResults = function(text, most, cursor, full, include, exclude)
		assert(cursor == #text and full == true and include == 503 and exclude == 8)
		local list = {}
		for _, one in ipairs(G.known) do if one[1]:lower():find(text:lower(), 1, true) == 1 and #list < most then list[#list + 1] = { name = one[1], priority = one[2] } end end
		return list
	end }
	WOW_PROJECT_ID = 16
	function Ambiguate(name) return name end
	function UnitFactionGroup() return "Horde" end
	function BNGetNumFriends() return #G.pals, 0 end
	C_BattleNet = C_BattleNet or {}
	C_BattleNet.GetFriendAccountInfo = function(i) return { gameAccountInfo = G.pals[i] } end
	local W = G.W
	ATTACHMENTS_MAX_RECEIVE, ATTACHMENTS_MAX_SEND, MAX_COD_AMOUNT, UNKNOWN, MAIL_REPLY_PREFIX = 16, 12, 10000, "Unbekannt", "AW:"
	-- (Of the auction house only what the ledger listens to; tests/lib/market.lua has the rest.)
	local function nothing() end
	C_AuctionHouse = C_AuctionHouse or { PostItem = nothing, ConfirmPostItem = nothing, PostCommodity = nothing, ConfirmPostCommodity = nothing, CancelAuction = nothing,
		GetCancelCost = function() return G.cancelCost or 0 end, CalculateItemDeposit = function(_, duration) return 100 * duration end, CalculateCommodityDeposit = function(_, duration, count) return 10 * duration * count end }
	AUCTION_DURATION_ONE, AUCTION_DURATION_TWO, AUCTION_DURATION_THREE = "2 Stunden", "8 Stunden", "24 Stunden"
	C_Item.GetItemName = function(place) return place.name end
	C_Item.GetItemID = function(place) return place.id end
	AUCTION_EXPIRED_MAIL_SUBJECT, AUCTION_SOLD_MAIL_SUBJECT = "Auktion abgelaufen: %s", "Auktion erfolgreich: %s"
	G.letters, G.free, G.sendItems, G.waiting = {}, 10, {}, 0
	local pending
	local function command(name, fn)
		assert(not pending, "a second command while one is pending: " .. name)
		G.calls[#G.calls + 1] = name
		pending = fn
	end
	function G.answer()
		if not pending then return false end
		local fn = pending
		pending = nil
		fn()
		return true
	end
	local function settle(i)
		local m = G.letters[i]
		if m.auction and m.money == 0 and not next(m.items) then table.remove(G.letters, i) end
		W.fireEvent("MAIL_SUCCESS")
		W.fireEvent("MAIL_INBOX_UPDATE")
	end
	function G.letter(m)
		m.money, m.cod, m.items, m.days = m.money or 0, m.cod or 0, m.items or {}, m.days or 29.5
		G.letters[#G.letters + 1] = m
		return m
	end
	local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
	C_Mail = { IsCommandPending = function() return pending ~= nil end, IsCODEnabled = function() return true end }
	function GetInboxNumItems() return #G.letters, #G.letters + G.waiting end
	function GetInboxHeaderInfo(i)
		local m = assert(G.letters[i], "no such letter: " .. tostring(i))
		local n = count(m.items)
		return n > 0 and 900 + i or nil, 800, m.sender, m.subject, m.money, m.cod, m.days, n > 0 and n or nil, m.read, m.returned, false, m.player, m.gm
	end
	function GetInboxInvoiceInfo(i)
		local m = assert(G.letters[i])
		if m.bill then return unpack(m.bill, 1, 11) end
	end
	function GetInboxText(i) G.letters[i].read = true return G.letters[i].text, nil, nil, false, G.letters[i].bill ~= nil end
	function HasInboxItem(i, s) return G.letters[i] ~= nil and G.letters[i].items[s] ~= nil end
	function GetInboxItem(i, s) local id = G.letters[i].items[s] if id then return G.things[id][1], id, 1000 + id, 3, 1, true end end
	function InboxItemCanDelete(i) return not (G.letters[i].player and (count(G.letters[i].items) > 0 or G.letters[i].money > 0)) end
	function TakeInboxMoney(i)
		command("money " .. G.letters[i].subject, function()
			G.money, G.letters[i].money = G.money + G.letters[i].money, 0
			settle(i)
		end)
	end
	function TakeInboxItem(i, s)
		local m = G.letters[i]
		command("item " .. m.subject .. " " .. s, function()
			if G.free == 0 or m.stuck then return W.fireEvent("MAIL_FAILED") end
			G.money, m.cod, m.items[s], G.free = G.money - m.cod, 0, nil, G.free - 1
			settle(i)
		end)
	end
	function AutoLootMailItem(i)
		local m = G.letters[i]
		assert(m.cod == 0)
		command("all " .. m.subject, function()
			G.money, m.money, m.items = G.money + m.money, 0, {}
			settle(i)
		end)
	end
	date = os.date
	G.keys = {}
	function SetOverrideBindingClick(owner, first, key, button)
		assert(not InCombatLockdown() and owner.kind and first == true and _G[button], "a key bound in combat")
		G.keys[key] = _G[button]
	end
	function ClearOverrideBindings(owner) assert(not InCombatLockdown() and owner.kind, "a key freed in combat") G.keys = {} end
	function DeleteInboxItem(i) command("delete " .. G.letters[i].subject, function() table.remove(G.letters, i) W.fireEvent("MAIL_INBOX_UPDATE") end) end
	function ReturnInboxItem(i) command("return " .. G.letters[i].subject, function() table.remove(G.letters, i) W.fireEvent("MAIL_INBOX_UPDATE") end) end
	C_Container.CalculateTotalNumberOfFreeBagSlots = function() return G.free end
	-- sending
	function HasSendMailItem(s) return G.sendItems[s] ~= nil end
	function GetSendMailItem(s) local id = G.sendItems[s] if id then return G.things[id][1], id, 1000 + id, 2, 1 end end
	function ClickSendMailItemButton(s, clear)
		if clear then G.sendItems[s] = nil elseif G.cursor then G.sendItems[s], G.cursor = 1, false end
		W.fireEvent("MAIL_SEND_INFO_UPDATE")
	end
	function GetSendMailPrice() return 30 * math.max(1, count(G.sendItems)) end
	function SetSendMailMoney(v) G.sendMoney = v end
	function SetSendMailCOD(v) G.sendCod = v end
	function SetSendMailShowing(v) G.attaching = v end
	function SendMail(to, subject, body)
		command(("send %s|%s|%s|%d|%d"):format(to, subject, body, G.sendMoney, G.sendCod), function()
			G.sendItems = {}
			W.fireEvent("MAIL_SEND_SUCCESS")
		end)
	end
	function IsShiftKeyDown() return G.shift == true end
	local tip = GameTooltip
	function tip:SetInboxItem(i, s) assert(G.letters[i].items[s]) G.tip[1] = "inbox" end
	function tip:SetSendMailItem(s) assert(G.sendItems[s]) G.tip[1] = "send" end
	local frame = W.CreateFrame("Frame", "MailFrame", UIParent)
	MailFrame = frame
	frame:Hide()
	C_PlayerInteractionManager = { ClearInteraction = function(kind) assert(kind == 17) frame:Hide() end }
end
