-- One letter: its text or the auction house's bill, the things in it, and what can be done with it.
local _, M = ...
local K = KaelUI
local L = K.L
local UI = K.UI

local TILE, GAP = 36, 6
local pane

local function Index() -- (where the open letter is now)
	local letter = M.open and M.Find(M.open)
	return letter and letter.index
end

-- The auction house's bill, as lines.
local function Bill(index)
	local kind, item, who, bid, _, deposit, cut, _, hour, minute, count = GetInboxInvoiceInfo(index)
	if not kind then return end
	bid, deposit, cut = bid or 0, deposit or 0, cut or 0
	local lines = { (count and count > 1) and ("%s (%d)"):format(item or "", count) or item or "" }
	local function Line(label, money) lines[#lines + 1] = ("%s: %s"):format(label, money) end
	if who then Line(kind == "buyer" and L["Sold by"] or L["Bought by"], who) end
	if kind == "buyer" then
		Line(L["Paid"], M.Coins(bid))
	else
		Line(L["Sold for"], M.Coins(bid))
		Line(L["Deposit back"], M.Coins(deposit))
		Line(L["The auction house's cut"], "-" .. M.Coins(cut))
		Line(L["For you"], M.Coins(bid + deposit - cut))
		if kind == "seller_temp_invoice" and hour then lines[#lines + 1] = L["The money comes at about %02d:%02d."]:format(hour, minute or 0) end
	end
	return table.concat(lines, "\n")
end

local function Take()
	local letter = M.open and M.Find(M.open)
	if not letter then return end
	if letter.cod > 0 and not M.Busy() then
		if letter.cod > GetMoney() then return end
		if pane.armed ~= "take" then
			pane.armed = "take"
			return M.DrawLetter()
		end
		pane.armed = nil
		return M.Collect(letter, pane.price)
	end
	M.Collect(letter)
end

-- The space bar takes what is in the open letter. It never pays and never stops anything. The key is only ours while a letter
-- is open, and in combat it belongs to the game.
local bound = false
function M.Space(on)
	on = on and M.open ~= nil and M.page == "inbox" and M.window:IsShown() or false
	if on == bound or InCombatLockdown() then return end
	bound = on
	if on then SetOverrideBindingClick(pane.space, true, "SPACE", "KaelUIMailTake") else ClearOverrideBindings(pane.space) end
end

local function BySpace()
	local letter = M.open and M.Find(M.open)
	if letter and letter.cod == 0 and (letter.money > 0 or letter.items > 0) and not M.Busy() then M.Collect(letter) end
end

local function Remove()
	if pane.armed ~= "remove" then
		pane.armed = "remove"
		return M.DrawLetter()
	end
	pane.armed = nil
	M.Remove(M.open)
end

function M.CreateLetter(parent)
	pane = CreateFrame("Frame", nil, parent)
	M.pane = pane
	pane.subject = UI.Text(pane, "body")
	pane.subject:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
	pane.from = UI.Text(pane, "note", "muted")
	pane.from:SetPoint("TOPLEFT", pane.subject, "BOTTOMLEFT", 0, -2)
	pane.scroll = UI.Scroller(pane)
	pane.sheet = CreateFrame("Frame", nil, pane.scroll)
	pane.scroll:SetScrollChild(pane.sheet)
	pane.text = UI.Text(pane.sheet, "note", "highlight")
	pane.text:SetPoint("TOPLEFT", pane.sheet, "TOPLEFT", 0, 0)
	pane.text:SetJustifyV("TOP")
	pane.inside = UI.Text(pane, "note")
	pane.tiles = {}
	pane.space = CreateFrame("Button", "KaelUIMailTake", parent)
	pane.space:SetScript("OnClick", BySpace)
	pane.take = UI.SmallButton(pane, L["Take"], Take, true)
	pane.reply = UI.SmallButton(pane, L["Reply"], function() M.Reply(M.open) end)
	pane.remove = UI.SmallButton(pane, L["Delete"], Remove)
end

local function Tile(n)
	if not pane.tiles[n] then
		pane.tiles[n] = UI.Tile(pane, TILE, function(tile)
			local index = Index()
			if index then GameTooltip:SetInboxItem(index, tile.slot) end
		end, function(tile) if M.open then M.TakeOne(M.open, tile.slot) end end)
	end
	return pane.tiles[n]
end

function M.Open(letter)
	M.open, pane.armed = letter, nil
	pane.scroll:SetVerticalScroll(0)
	M.Draw()
end

-- most: the height there is. Returns the height it takes.
function M.DrawLetter(width, most)
	width, most = width or pane.width, most or pane.most
	pane.width, pane.most = width, most
	local letter = M.open and M.Find(M.open)
	pane:SetShown(letter ~= nil)
	if not letter then return 0 end
	if letter.cod ~= pane.price then pane.armed = nil end
	pane.price = letter.cod

	pane.subject:SetWidth(width)
	pane.subject:SetText(letter.subject)
	pane.from:SetWidth(width)
	pane.from:SetText(L["from %s, %s left"]:format(letter.sender, M.Days(letter.days)))
	local head = pane.subject:GetStringHeight() + 2 + pane.from:GetStringHeight() + 10

	-- What is inside, from the bottom up: buttons, things, money.
	local n = 0
	local each = TILE + GAP
	local row = math.max(1, math.floor((width + GAP) / each))
	if letter.items > 0 then
		for slot = 1, ATTACHMENTS_MAX_RECEIVE do
			if HasInboxItem(letter.index, slot) then
				local _, _, texture, count = GetInboxItem(letter.index, slot)
				n = n + 1
				local tile = Tile(n)
				tile.slot = slot
				tile.Set(texture or "Interface\\Icons\\INV_Misc_QuestionMark", count)
				tile:Show()
			end
		end
	end
	for i = n + 1, #pane.tiles do pane.tiles[i]:Hide() end
	local tiles = math.ceil(n / row) * each
	local inside = letter.cod > 0 and L["Cash on delivery: %s"]:format(M.Coins(letter.cod)) or letter.money > 0 and L["Money: %s"]:format(M.Coins(letter.money)) or ""
	pane.inside:SetText(inside)
	local below = (inside ~= "" and 22 or 0) + tiles + 6 + 26

	local text = GetInboxText(letter.index) -- (this marks it as read)
	local bill = Bill(letter.index)
	if bill then text = bill end
	pane.text:SetWidth(width)
	pane.text:SetText(text or "")
	local whole = text and text ~= "" and pane.text:GetStringHeight() + 8 or 0
	local seen = math.max(0, math.min(whole, most - head - below))
	pane.sheet:SetSize(width, math.max(1, whole))
	pane.scroll:SetSize(width, math.max(1, seen))
	pane.scroll:ClearAllPoints()
	pane.scroll:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -head)

	local y = head + seen
	pane.inside:ClearAllPoints()
	pane.inside:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -y)
	if inside ~= "" then y = y + 22 end
	for i = 1, n do
		pane.tiles[i]:ClearAllPoints()
		pane.tiles[i]:SetPoint("TOPLEFT", pane, "TOPLEFT", (i - 1) % row * each, -(y + math.floor((i - 1) / row) * each))
	end
	y = y + tiles + 6

	-- The buttons.
	local left = 0
	local function Put(button, shown, word, usable)
		button:SetShown(shown)
		if not shown then return end
		button.Word(word)
		button.SetUsable(usable ~= false)
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", pane, "TOPLEFT", left, -y)
		left = left + button:GetWidth() + GAP
	end
	local poor, busy = letter.cod > GetMoney(), M.Busy()
	Put(pane.take, letter.cod > 0 or letter.money > 0 or letter.items > 0,
		busy and L["Stop"] or letter.cod > 0 and (poor and L["Not enough money"] or pane.armed == "take" and L["Really pay %s?"]:format(M.Coins(letter.cod)) or L["Pay and take"]) or L["Take"], busy or not poor)
	Put(pane.reply, letter.canReply, L["Reply"])
	local back = M.CanReturn(letter)
	Put(pane.remove, back or M.CanDelete(letter), pane.armed == "remove" and L["Really?"] or back and L["Return"] or L["Delete"], not busy)
	local height = y + 26
	pane:SetSize(width, height)
	return height
end
