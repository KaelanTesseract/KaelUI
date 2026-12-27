-- The guild bank: its tabs, what lies in them (as it lies, or by kind), a search through all tabs, both logs, the note, and the gold.
-- Putting things in is the bags' part: a right click there goes to the tab shown here, as in the game's own window.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, FOOT = M.PAD, 82
local SLOTS, SIZE, GAP, LINE = 98, 36, 4, 24
local COLUMNS = { card = 14, haze = 14, side = 8 }
local PAGES = { { "things", "Items" }, { "log", "Log" }, { "gold", "Gold" }, { "note", "Note" } }
local window, sheet, split
local page, words = "things", ""
local flipped = false -- (the game's own window is wanted)
local asked = {} -- [tab] = true: the game was asked what lies there
local search, amount

local function Name()
	local look = M.DB().vault
	return COLUMNS[look] and look or "card"
end
local function Current() return GetCurrentGuildBankTab() end

-- ---- what there is -------------------------------------------------------------------------------------------------------------------
-- The tabs one may look into: { index, name, icon, put (may put in), left (stacks to take today, -1: as many as one likes) }
function M.VaultTabs()
	local list = {}
	for i = 1, GetNumGuildBankTabs() do
		local name, icon, see, put, _, left = GetGuildBankTabInfo(i)
		if see then list[#list + 1] = { index = i, name = name and name ~= "" and name or GUILDBANK_TAB_NUMBER:format(i), icon = icon, put = put, left = left or 0 } end
	end
	return list
end

function M.VaultThings(tab)
	local list = {}
	for slot = 1, SLOTS do
		local texture, count, locked, _, quality = GetGuildBankItemInfo(tab, slot)
		local own = { tab = tab, slot = slot }
		if texture then
			local link = GetGuildBankItemLink(tab, slot)
			own.texture, own.count, own.locked, own.quality, own.link = texture, count, locked, quality, link
			own.name = link and link:match("%[(.-)%]") or ""
			own.kind = link and M.KindOf(link) or M.KindCount
		end
		list[slot] = own
	end
	return list
end

local function ByKind(a, b)
	if a.kind ~= b.kind then return a.kind < b.kind end
	if a.name ~= b.name then return a.name < b.name end
	return a.slot < b.slot
end

-- { { title, things, free } }: free: the first empty place and how many there are.
local function Sections()
	if words ~= "" then
		local list = {}
		for _, tab in ipairs(M.VaultTabs()) do
			local found = {}
			for _, own in ipairs(M.VaultThings(tab.index)) do
				if own.name and own.name:lower():find(words, 1, true) then found[#found + 1] = own end
			end
			table.sort(found, ByKind)
			if #found > 0 then list[#list + 1] = { title = tab.name, things = found } end
		end
		return list
	end
	local all = M.VaultThings(Current())
	if not M.DB().vaultKinds then return { { things = all } } end
	local list, full, free, empty = {}, {}, nil, 0
	for _, own in ipairs(all) do
		if own.texture then full[#full + 1] = own else free, empty = free or own, empty + 1 end
	end
	table.sort(full, ByKind)
	for _, own in ipairs(full) do
		local last = list[#list]
		if not last or last.kind ~= own.kind then
			last = { kind = own.kind, title = M.KindName(own.kind), things = {} }
			list[#list + 1] = last
		end
		last.things[#last.things + 1] = own
	end
	if free then list[#list + 1] = { title = L["Free"], things = { { tab = free.tab, slot = free.slot, empty = empty } } } end
	return list
end

local function Ago(year, month, day, hour)
	local hours = ((year or 0) * 365 + (month or 0) * 30 + (day or 0)) * 24 + (hour or 0)
	if hours < 1 then return L["just now"] end
	return L["%s ago"]:format(hours < 24 and L["%d h"]:format(hours) or M.Span(hours * 3600))
end

local DID = { deposit = "put in", withdraw = "took out", move = "moved" }
local PAID = { deposit = "paid in", withdraw = "took out", repair = "for repairs", withdrawForTab = "for a tab", buyTab = "for a tab", depositSummary = "from guild challenges", buyRename = "for a new name", refundRename = "back for the new name" }

-- { who, did, what, when, link }, the newest first
local function Log()
	local list = {}
	if page == "gold" then
		for i = GetNumGuildBankMoneyTransactions(), 1, -1 do
			local kind, who, money, year, month, day, hour = GetGuildBankMoneyTransaction(i)
			list[#list + 1] = { who = who or UNKNOWN, did = PAID[kind] and L[PAID[kind]] or kind, what = UI.Coins(money or 0), when = Ago(year, month, day, hour), color = kind == "deposit" and "rep" or "muted" }
		end
		return list
	end
	local tab = Current()
	for i = GetNumGuildBankTransactions(tab), 1, -1 do
		local kind, who, link, count, _, to, year, month, day, hour = GetGuildBankTransaction(tab, i)
		local what = (link or "?") .. (count and count > 1 and " x " .. count or "")
		if kind == "move" and to then what = what .. "  > " .. (GetGuildBankTabInfo(to) or "?") end
		list[#list + 1] = { who = who or UNKNOWN, did = DID[kind] and L[DID[kind]] or kind, what = what, when = Ago(year, month, day, hour), link = link, color = kind == "deposit" and "rep" or kind == "withdraw" and "warn" or "muted" }
	end
	return list
end

-- What one may take out now, in copper.
function M.VaultLimit()
	if not CanWithdrawGuildBankMoney() then return 0 end
	local limit, all = GetGuildBankWithdrawMoney(), GetGuildBankMoney()
	return limit < 0 and all or math.min(limit, all)
end

-- ---- doing ---------------------------------------------------------------------------------------------------------------------------------
local function Ask()
	if page == "gold" then QueryGuildBankLog(MAX_GUILDBANK_TABS + 1)
	elseif page == "log" then
		QueryGuildBankTab(Current())
		QueryGuildBankLog(Current())
	elseif page == "note" then QueryGuildBankText(Current())
	else QueryGuildBankTab(Current()) end
	asked[Current()] = true
end

local function AskAll() -- (for the search)
	for _, tab in ipairs(M.VaultTabs()) do
		if not asked[tab.index] then
			asked[tab.index] = true
			QueryGuildBankTab(tab.index)
		end
	end
end

local function Pick(own)
	local kind, money = GetCursorInfo()
	if kind == "money" then
		DepositGuildBankMoney(money)
		return ClearCursor()
	end
	PickupGuildBankItem(own.tab, own.slot)
end

local function Click(tile, button)
	local own = tile.own
	split:Hide()
	if own.link and IsModifiedClick() then
		if HandleModifiedItemClick(own.link) then return end
		if IsModifiedClick("SPLITSTACK") and not CursorHasItem() and not own.locked and own.count > 1 then split.Open(tile) end
		return
	end
	if button ~= "RightButton" then return Pick(own) end
	if own.link then AutoStoreGuildBankItem(own.tab, own.slot) end
	GameTooltip:Hide()
end

local function Say(text, bad)
	window.says:SetText(text)
	window.says:SetTextColor(Style.Color(bad and "bad" or "muted"))
end

local function Move(out)
	local money = M.CopperOf(amount:GetText())
	if not money then return Say(L["How much? For example 5g 20s"], true) end
	if out and money > M.VaultLimit() then return Say(L["You may take %s at most."]:format(UI.Coins(M.VaultLimit())), true) end
	if not out and money > GetMoney() then return Say(L["You don't have enough gold."], true) end
	if out then WithdrawGuildBankMoney(money) else DepositGuildBankMoney(money) end
	amount:SetText("")
	amount:ClearFocus()
	Say("")
end

-- ---- pieces ----------------------------------------------------------------------------------------------------------------------------------
local function CreateTile()
	local tile = UI.Tile(sheet, SIZE, function(self)
		if self.own.link then GameTooltip:SetGuildBankItem(self.own.tab, self.own.slot)
		else GameTooltip:SetText(self.own.empty and L["Free places: %d"]:format(self.own.empty) or L["Free"]) end
	end, Click)
	tile.line = tile:CreateTexture(nil, "OVERLAY")
	tile.line:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 2, -1)
	tile.line:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -2, -1)
	tile.line:SetHeight(2)
	tile:RegisterForDrag("LeftButton")
	tile:SetScript("OnDragStart", function() Pick(tile.own) end)
	tile:SetScript("OnReceiveDrag", function() Pick(tile.own) end)
	return tile
end

local function CreateRow()
	local row = CreateFrame("Frame", nil, sheet)
	row:SetHeight(LINE)
	row:EnableMouse(true)
	row.when = UI.Text(row, "note", "muted")
	row.when:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row.who = UI.Text(row, "note")
	row.who:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.did = UI.Text(row, "note")
	row.did:SetPoint("LEFT", row.who, "RIGHT", 6, 0)
	row.what = UI.Text(row, "note")
	row.what:SetWordWrap(false)
	row.what:SetPoint("LEFT", row.did, "RIGHT", 6, 0)
	row.what:SetPoint("RIGHT", row.when, "LEFT", -8, 0)
	row:SetScript("OnEnter", function()
		if not row.link then return end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink(row.link)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return row
end

local function CreateTitle() return UI.Text(sheet, "note", "muted") end

-- How many of a stack to take: they stick to the mouse then.
local function CreateSplit()
	split = CreateFrame("Frame", nil, window)
	split:Hide()
	split:SetFrameStrata("DIALOG")
	split:EnableMouse(true)
	split:SetSize(190, 48)
	local back = UI.Shape(split, "BACKGROUND", "card")
	back:SetAllPoints(split)
	UI.OnStyle(function() UI.Paint(back, "menu", 0.98) end)
	local own
	local function Take()
		local count = math.floor(tonumber(split.field:GetText()) or 0)
		if own and count > 0 then SplitGuildBankItem(own.tab, own.slot, math.min(count, own.count)) end
		split:Hide()
	end
	split.field = UI.Field(split, L["How many"], nil, Take)
	split.field:SetPoint("LEFT", split, "LEFT", 8, 0)
	split.field:SetWidth(94)
	split.take = UI.SmallButton(split, L["Take"], Take, true)
	split.take:SetPoint("RIGHT", split, "RIGHT", -8, 0)
	function split.Open(tile)
		own = tile.own
		split:ClearAllPoints()
		split:SetPoint("BOTTOM", tile, "TOP", 0, 4)
		split:Show()
		split.field:SetText("")
		split.field:SetFocus()
	end
end

-- ---- drawing -----------------------------------------------------------------------------------------------------------------------------------
local function PutThings(columns, tabs)
	local y, use = 0, {}
	for _, tab in ipairs(tabs) do use[tab.index] = tab.left ~= 0 end
	for _, section in ipairs(Sections()) do
		if section.title then
			local title = window.titles.Next()
			title:ClearAllPoints()
			title:SetPoint("TOPLEFT", sheet, "TOPLEFT", 0, -y - 2)
			title:SetText(section.title)
			y = y + 22
		end
		for i, own in ipairs(section.things) do
			local tile = window.tiles.Next()
			tile.own = own
			tile.Set(own.texture, own.count)
			if own.empty then tile.count:SetText(own.empty) end
			tile.icon:SetDesaturated(own.locked and true or false)
			tile:SetAlpha((own.locked or own.texture and not use[own.tab]) and 0.5 or 1)
			tile.line:SetShown(own.quality ~= nil and own.quality > 1)
			if own.quality then
				local r, g, b = C_Item.GetItemQualityColor(own.quality)
				tile.line:SetColorTexture(r, g, b, 1)
			end
			tile:ClearAllPoints()
			tile:SetPoint("TOPLEFT", sheet, "TOPLEFT", (i - 1) % columns * (SIZE + GAP), -y - math.floor((i - 1) / columns) * (SIZE + GAP))
		end
		y = y + math.ceil(#section.things / columns) * (SIZE + GAP) + (section.title and 6 or 0)
	end
	return y, y == 0 and L["Nothing found."] or nil
end

local function PutLog(width)
	local list = Log()
	for i, own in ipairs(list) do
		local row = window.rows.Next()
		row.link = own.link
		row:SetWidth(width)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", sheet, "TOPLEFT", 0, -(i - 1) * LINE)
		row.who:SetText(own.who)
		row.did:SetText(own.did)
		row.did:SetTextColor(Style.Color(own.color))
		row.what:SetText(own.what)
		row.when:SetText(own.when)
	end
	return #list * LINE, #list == 0 and L["Nothing written down yet."] or nil
end

local function Rights(tab)
	if tab.left < 0 then return L["take as much as you like"] end
	if tab.left > 0 then return L["%d stacks left to take today"]:format(tab.left) end
	return tab.put and L["you may only put in"] or L["you may only look"]
end

function M.DrawVault()
	if not window or not window:IsShown() then return end
	local name = Name()
	local columns = COLUMNS[name]
	local inner = columns * (SIZE + GAP) - GAP
	local width = inner + 2 * PAD
	local tabs, now = M.VaultTabs(), nil
	for _, tab in ipairs(tabs) do if tab.index == Current() then now = tab end end
	window.name:SetText(GetGuildInfo("player") or L["Guild bank"])

	local x, y = PAD - 7, 38
	for i, tab in ipairs(tabs) do
		local chip = window.tabs[i]
		if not chip then
			chip = UI.Chip(window, "", function() M.VaultTab(window.tabs[i].index) end)
			window.tabs[i] = chip
		end
		chip.index = tab.index
		chip.Set(tab.name, tab == now and page ~= "gold" and words == "")
		if x + chip:GetWidth() > width - PAD + 7 then x, y = PAD - 7, y + 25 end
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -y)
		chip:Show()
		x = x + chip:GetWidth() + 2
	end
	for i = #tabs + 1, #window.tabs do window.tabs[i]:Hide() end
	y, x = y + 30, PAD - 7
	for _, chip in ipairs(window.pages) do
		chip.Set(chip.word, chip.key == page and words == "")
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -y - 3)
		x = x + chip:GetWidth() + 2
	end
	if name == "side" then y, x = y + 30, PAD end -- (the search gets a line of its own)
	search:ClearAllPoints()
	search:SetPoint("TOPLEFT", window, "TOPLEFT", name == "side" and x or width - PAD - 190, -y)
	search:SetWidth(name == "side" and inner or 190)
	y = y + 40
	window.sub:ClearAllPoints()
	window.sub:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -y)
	window.sub:SetText(words ~= "" and L["In all tabs"] or now and page ~= "gold" and Rights(now) or "")
	y = y + 22

	local foot = name == "side" and FOOT + 34 or FOOT -- (narrow: the gold stands above the buttons)
	window.money:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, foot - 24)
	window.limit:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, foot - 41)
	local body = name == "side" and 1080 / M.DB().scale - y - foot or 7 * (SIZE + GAP) + 4
	window.Lay(width, y + body + foot)
	window.tiles.n, window.rows.n, window.titles.n = 0, 0, 0
	local high, none = 0, nil
	window.note:Hide()
	if #tabs == 0 and page ~= "gold" then none = GetNumGuildBankTabs() == 0 and NO_GUILDBANK_TABS or NO_VIEWABLE_GUILDBANK_TABS
	elseif page == "things" or words ~= "" then high, none = PutThings(columns, tabs)
	elseif page == "note" then
		local text = GetGuildBankText(Current())
		if text and text ~= "" then
			window.note:SetWidth(inner)
			window.note:SetText(text)
			window.note:Show()
			high = window.note:GetStringHeight()
		else none = L["No note."] end
	else high, none = PutLog(inner) end
	window.tiles.Rest() window.rows.Rest() window.titles.Rest()
	window.none:ClearAllPoints()
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -y - 6)
	window.none:SetWidth(inner)
	window.none:SetText(none or "")
	window.pane.Place(PAD, y, inner, body, high)

	window.money:SetText(L["Guild: %s"]:format(UI.Coins(GetGuildBankMoney())))
	local limit = M.VaultLimit()
	window.limit:SetText(GetGuildBankWithdrawMoney() < 0 and L["You may take all"] or L["You may take: %s"]:format(UI.Coins(limit)))
	window.out.SetUsable(limit > 0)
	window.kinds.Set(L["By kind"], M.DB().vaultKinds and true or false)
	window.kinds:SetShown(page == "things" and words == "")
end

function M.VaultTab(tab)
	split:Hide()
	if page == "gold" then page = "things" end
	if words ~= "" then search:SetText("") end
	SetCurrentGuildBankTab(tab)
	window.pane.To(0)
	Ask()
	M.DrawVault()
end

-- ---- open and closed -------------------------------------------------------------------------------------------------------------------------
function M.FollowVault()
	if not GuildBankFrame then return end
	local open = GuildBankFrame:IsShown()
	if not open then flipped = false end
	local ours = M.DB().vault ~= "game" and not flipped
	UI.Unseen(GuildBankFrame, ours)
	if not (ours and open) then return window:Hide() end
	if not window:IsShown() then
		page, words, asked = "things", "", {}
		search:SetText("")
		Say("")
		window:Show()
		window.pane.To(0)
		Ask()
	end
	M.DrawVault()
end

local function Create()
	window = M.Window("vault", Name, function() M.DrawVault() end, function() CloseGuildBankFrame() end) -- (the game closes its window then, ours follows)
	M.vault = window
	window.pane = M.Pane(window, function() split:Hide() end)
	sheet = window.pane.sheet
	window.tiles, window.rows, window.titles, window.tabs, window.pages = M.Pool(CreateTile), M.Pool(CreateRow), M.Pool(CreateTitle), {}, {}
	for i, own in ipairs(PAGES) do
		local chip = UI.Chip(window, L[own[2]], function()
			page = own[1]
			split:Hide()
			search:SetText("")
			window.pane.To(0)
			Ask()
			M.DrawVault()
		end)
		chip.key, chip.word = own[1], L[own[2]]
		window.pages[i] = chip
	end
	window.sub = UI.Text(window, "note", "muted")
	window.none = UI.Text(window, "body", "muted")
	window.note = UI.Text(sheet, "note")
	window.note:SetPoint("TOPLEFT", sheet, "TOPLEFT", 0, 0)
	search = UI.Field(window, L["Search in all tabs"], function(text)
		text = strtrim(text):lower()
		if text == words then return end
		words = text
		if words ~= "" then AskAll() end
		window.pane.To(0)
		M.DrawVault()
	end)
	window.search = search

	window.money = UI.Text(window, "note")
	window.limit = UI.Text(window, "note", "muted")
	window.put = UI.SmallButton(window, L["Pay in"], function() Move(false) end)
	window.put:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 46)
	window.out = UI.SmallButton(window, L["Take out"], function() Move(true) end)
	window.out:SetPoint("RIGHT", window.put, "LEFT", -6, 0)
	amount = UI.Field(window, L["Gold"])
	amount:SetPoint("RIGHT", window.out, "LEFT", -6, 0)
	amount:SetWidth(76)
	amount:SetHeight(26)
	window.amount = amount
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowVault()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 10)
	window.kinds = UI.Chip(window, "", function()
		M.DB().vaultKinds = not M.DB().vaultKinds
		window.pane.To(0)
		M.DrawVault()
	end)
	window.kinds:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD + 7, 10)
	window.says = UI.Text(window, "note", "muted")
	window.says:SetWordWrap(false)
	window.says:SetPoint("LEFT", window.game, "RIGHT", 10, 0)
	window.says:SetPoint("RIGHT", window.kinds, "LEFT", -6, 0)
	CreateSplit()
	window.split = split
	window:HookScript("OnHide", function()
		split:Hide()
		GameTooltip:Hide()
	end)
end

function M.StartVault()
	Create()
	local known, waiting = false, false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not GuildBankFrame then return end
		known = true
		GuildBankFrame:HookScript("OnShow", function() K.Safe(M.FollowVault) end)
		GuildBankFrame:HookScript("OnHide", function() K.Safe(M.FollowVault) end)
		if GuildBankFrame:IsShown() then K.Safe(M.FollowVault) end
	end
	Know()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "GUILDBANKBAGSLOTS_CHANGED", "GUILDBANK_ITEM_LOCK_CHANGED", "GUILDBANK_UPDATE_TABS", "GUILDBANK_UPDATE_MONEY", "GUILDBANK_UPDATE_WITHDRAWMONEY", "GUILD_ROSTER_UPDATE",
		"GUILDBANKLOG_UPDATE", "GUILDBANK_UPDATE_TEXT", "GUILDBANK_TEXT_CHANGED", "GET_ITEM_INFO_RECEIVED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, tab)
		if event == "ADDON_LOADED" then return Know() end
		if not window:IsShown() then return end
		if event == "GUILDBANK_TEXT_CHANGED" and page == "note" and tonumber(tab) == Current() then QueryGuildBankText(Current()) end
		if waiting then return end
		waiting = true
		C_Timer.After(0.05, function() -- (several come at once)
			waiting = false
			K.Safe(M.DrawVault)
		end)
	end)
end
