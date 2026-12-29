-- The window: letters and sending, in three looks. "split" shows the open letter beside the list, "side" takes an
-- edge of the screen and opens the letter inside the list, "compact" shows the letter in place of the list.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, HEAD, FOOT, ROW = 16, 46, 42, 46
local LOOKS = {
	split = { width = 660, height = 520, list = 320 },
	side = { width = 400 },
	compact = { width = 380, height = 520 },
}
local FILTERS = { { "all", "All" }, { "auction", "Auctions" }, { "player", "Players" } }
local SOON = 3 -- (days: from here on the time left is red)
local window
M.page, M.offset = "inbox", 0

function M.Look()
	local name = K:GetDB("Mail").look
	if not LOOKS[name] then name = "split" end
	return LOOKS[name], name
end

-- ---- where it stands --------------------------------------------------------------------------------------------
local function Place(name)
	local db = K:GetDB("Mail")
	local fit = db.scale
	window:SetScale(Style.Scale(fit))
	window:ClearAllPoints()
	if name == "side" then
		local edge = db.edge == "right" and "RIGHT" or "LEFT"
		window:SetPoint("TOP" .. edge, UIParent, "TOP" .. edge, 0, 0)
		window:SetPoint("BOTTOM" .. edge, UIParent, "BOTTOM" .. edge, 0, 0)
	else
		window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", db.x / fit, db.y / fit)
	end
end

local function DragStop()
	window:StopMovingOrSizing()
	local db = K:GetDB("Mail")
	local own, whole = window:GetEffectiveScale(), UIParent:GetEffectiveScale()
	local unit = Style.Scale() * whole
	db.x = math.floor((window:GetLeft() * own - UIParent:GetLeft() * whole) / unit + 0.5)
	db.y = math.floor((window:GetTop() * own - UIParent:GetTop() * whole) / unit + 0.5)
	M.Draw()
end

-- ---- the list ---------------------------------------------------------------------------------------------------
local function Row(n)
	local row = window.rows[n]
	if row then return row end
	row = CreateFrame("Button", nil, window.inbox)
	row:SetHeight(ROW - 2)
	row:RegisterForClicks("LeftButtonUp")
	local back = UI.Shape(row, "BACKGROUND", "button")
	back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(30, 30)
	row.icon:SetPoint("LEFT", row, "LEFT", 7, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.worth = UI.Text(row, "note")
	row.worth:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -5)
	row.worth:SetJustifyH("RIGHT")
	row.days = UI.Text(row, "note")
	row.days:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -8, 5)
	row.days:SetJustifyH("RIGHT")
	row.sender = UI.Text(row, "note")
	row.sender:SetPoint("TOPLEFT", row, "TOPLEFT", 46, -5)
	row.sender:SetPoint("RIGHT", row.worth, "LEFT", -8, 0)
	row.sender:SetWordWrap(false)
	row.subject = UI.Text(row, "note", "muted")
	row.subject:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 46, 5)
	row.subject:SetPoint("RIGHT", row.days, "LEFT", -8, 0)
	row.subject:SetWordWrap(false)
	function row.Paint()
		local letter = row.letter
		UI.Paint(back, "ink", row.open and 0.12 or row.hover and 0.05 or 0)
		row.sender:SetTextColor(Style.Color(letter.read and "muted" or "ink"))
		row.worth:SetTextColor(Style.Color(letter.cod > 0 and "bad" or "ink"))
		row.days:SetTextColor(Style.Color(letter.days < SOON and "bad" or "muted"))
	end
	row:SetScript("OnEnter", function() row.hover = true; row.Paint() end)
	row:SetScript("OnLeave", function() row.hover = false; row.Paint() end)
	row:SetScript("OnClick", function()
		if IsShiftKeyDown() and row.letter.cod == 0 then return M.Collect(row.letter) end
		local again = M.Same(M.open, row.letter) and M.open.index == row.letter.index
		M.Open(not again and row.letter or nil)
	end)
	window.rows[n] = row
	return row
end

-- Places the rows between top and bottom; the side panel puts the open letter under its row.
local function DrawList(list, left, width, top, bottom, name)
	local open = M.open and M.Find(M.open)
	local room = bottom - top
	local y, n, last = 0, 0, 0
	M.offset = math.max(0, math.min(M.offset, #list - 1))
	-- (not further than needed to see the last)
	if not (name == "side" and open) then M.offset = math.min(M.offset, math.max(0, #list - math.floor(room / ROW))) end
	if name == "side" then window.pane:Hide() end
	for i = M.offset + 1, #list do
		if y + ROW > room then break end
		local letter = list[i]
		n, last = n + 1, i
		local row = Row(n)
		row.letter, row.open = letter, open ~= nil and open.index == letter.index
		row.icon:SetTexture(letter.icon or "Interface\\Icons\\INV_Misc_Note_01")
		row.sender:SetText(letter.sender)
		row.subject:SetText(letter.subject)
		row.worth:SetText(M.Worth(letter))
		row.days:SetText(M.Days(letter.days))
		row:SetWidth(width)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", left, -(top + y))
		row.Paint()
		row:Show()
		y = y + ROW
		if name == "side" and row.open then
			window.pane:ClearAllPoints()
			window.pane:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", left + 46, -(top + y + 4))
			y = y + M.DrawLetter(width - 54, math.max(140, room - y - 8)) + 16
		end
	end
	for i = n + 1, #window.rows do window.rows[i]:Hide() end
	window.thumb:SetShown(n < #list and n > 0)
	if n < #list and n > 0 then
		local size = room * n / #list
		window.thumb:SetSize(3, size)
		window.thumb:ClearAllPoints()
		window.thumb:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", left + width + 3, -(top + (room - size) * math.min(1, M.offset / math.max(1, #list - n))))
	end
end

local function DrawInbox(look, name, width, height)
	local list = M.Letters()
	local inner = width - 2 * PAD
	local side = look.list or inner
	local letter = M.open and M.Find(M.open)
	if not letter then M.open = nil end
	local instead = name == "compact" and letter ~= nil

	local right = PAD + side
	for i = #FILTERS, 1, -1 do
		local chip = window.filters[i]
		chip.Set(L[FILTERS[i][2]], M.filter == FILTERS[i][1])
		chip:ClearAllPoints()
		right = right - chip:GetWidth()
		chip:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", right, -(HEAD + 1))
		chip:SetShown(not instead)
	end
	window.search:SetWidth(right - PAD - 6)
	window.search:SetShown(not instead)
	window.back:SetShown(instead)

	local top, bottom = HEAD + 34, height - FOOT - 12
	if instead then
		for _, row in ipairs(window.rows) do row:Hide() end
		window.thumb:Hide()
		window.pane:ClearAllPoints()
		window.pane:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", PAD, -top)
		M.DrawLetter(inner, bottom - top)
	else
		DrawList(list, PAD, side, top, bottom, name)
		if name == "split" then
			window.pane:ClearAllPoints()
			window.pane:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", PAD + side + 24, -(HEAD + 4))
			M.DrawLetter(inner - side - 24, bottom - HEAD - 4)
		elseif name == "compact" then
			window.pane:Hide()
		end
	end
	window.empty:SetText(#list == 0 and (GetInboxNumItems() == 0 and L["No letters."] or L["No letter fits."]) or name == "split" and not letter and L["Click a letter to read it."] or "")
	window.empty:ClearAllPoints()
	window.empty:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", #list > 0 and PAD + side + 24 or PAD + 8, -(#list > 0 and HEAD + 6 or top + 8))
	window.empty:SetShown(not instead)

	-- What there is altogether, and taking it.
	local money, worthy, golden, some = 0, false, false, M.filter ~= "all" or M.search ~= nil
	for _, one in ipairs(list) do
		money = money + one.money
		if one.cod == 0 and not one.gm and (one.money > 0 or one.items > 0) then worthy = true end
		if one.cod == 0 and not one.gm and one.money > 0 then golden = true end
	end
	local shown, all = GetInboxNumItems()
	local text = #list == 1 and L["1 letter"] or L["%d letters"]:format(#list)
	if money > 0 then text = text .. ", " .. M.Coins(money) end
	if (all or 0) > shown then text = text .. "  " .. L["(%d more wait)"]:format(all - shown) end
	window.sum:SetText(text)
	window.collect.Word(M.Busy() and L["Stop"] or some and L["Collect these"] or L["Collect all"])
	window.collect.SetUsable(M.Busy() or worthy)
	window.gold.SetUsable(golden and not M.Busy())
end

function M.Draw()
	if not window or not window:IsShown() then return end
	local look, name = M.Look()
	local fit = K:GetDB("Mail").scale
	Place(name)
	local height = look.height or 1080 / fit
	window:SetWidth(look.width)
	window.card:SetShown(name ~= "side" or UI.Framed())
	window.shade:SetShown(name == "side" and not UI.Framed())
	local inbox, book = M.page == "inbox", M.page == "book"
	window.tabs.inbox.Set(L["Inbox"], inbox)
	window.tabs.send.Set(L["Send"], M.page == "send")
	window.tabs.book.Set(L["Ledger"], book)
	window.inbox:SetShown(inbox)
	M.send:SetShown(M.page == "send")
	M.book:SetShown(book)
	M.send.drawing = false
	SetSendMailShowing(M.page == "send") -- (then a right-click in the bags puts a thing into the letter)
	if inbox then
		DrawInbox(look, name, look.width, height)
	elseif book then
		M.DrawBook(look.width - 2 * PAD, height - HEAD - PAD - 4)
	else
		height = M.DrawSend(look.width - 2 * PAD) + HEAD + PAD + 4
	end
	if name ~= "side" then window:SetHeight(height) end
	M.Space(true)
end

-- ---- making it --------------------------------------------------------------------------------------------------
function M.Create(close)
	window = CreateFrame("Frame", nil, UIParent)
	M.window = window
	window:Hide()
	window:SetFrameStrata("HIGH")
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:EnableMouseWheel(true)
	window.card = UI.Shape(window, "BACKGROUND", "card")
	window.card:SetAllPoints(window)
	window.shade = window:CreateTexture(nil, "BACKGROUND")
	window.shade:SetColorTexture(1, 1, 1, 1)
	window.shade:SetAllPoints(window)
	UI.OnStyle(function()
		UI.Paint(window.card, "menu", 0.96)
		UI.Paint(window.shade, "menu", 0.94)
	end)
	window.rows, window.filters, window.tabs = {}, {}, {}

	local head = CreateFrame("Frame", nil, window)
	head:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
	head:SetHeight(40)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function()
		local _, name = M.Look()
		if name ~= "side" then window:StartMoving() end
	end)
	head:SetScript("OnDragStop", function()
		local _, name = M.Look()
		if name ~= "side" then DragStop() end
	end)
	window.name = UI.Text(head, "title")
	UI.Dress(window, window.card, { sign = "map_mail", side = function() return select(2, M.Look()) == "side" end, place = function(shift)
		window.name:SetPoint("TOPLEFT", head, "TOPLEFT", PAD + shift, -11)
	end })
	window.name:SetText(L["Mail"])
	local function Turn(page) return function()
		M.page = page
		M.Draw()
	end end
	window.tabs.inbox = UI.Chip(head, L["Inbox"], Turn("inbox"))
	window.tabs.inbox:SetPoint("LEFT", window.name, "RIGHT", 14, -1)
	window.tabs.send = UI.Chip(head, L["Send"], Turn("send"))
	window.tabs.send:SetPoint("LEFT", window.tabs.inbox, "RIGHT", 4, 0)
	window.tabs.book = UI.Chip(head, L["Ledger"], Turn("book"))
	window.tabs.book:SetPoint("LEFT", window.tabs.send, "RIGHT", 4, 0)
	window.close = CreateFrame("Button", nil, head)
	window.close:SetSize(22, 22)
	window.close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -PAD + 6, -10)
	local cross = UI.Shape(window.close, "ARTWORK", "close")
	cross:SetSize(14, 14)
	cross:SetPoint("CENTER", window.close, "CENTER", 0, 0)
	UI.OnStyle(function() UI.Paint(cross, "muted") end)
	window.close:SetScript("OnEnter", function() UI.Paint(cross, "ink") end)
	window.close:SetScript("OnLeave", function() UI.Paint(cross, "muted") end)
	window.close:SetScript("OnClick", close)

	window.inbox = CreateFrame("Frame", nil, window)
	window.inbox:SetAllPoints(window)
	window.search = UI.Field(window.inbox, L["Search"], function(text)
		text = K.Lower(strtrim(text))
		M.search, M.offset = text ~= "" and text or nil, 0
		M.Draw()
	end)
	window.search:SetHeight(26)
	window.search:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", PAD, -HEAD)
	for i, filter in ipairs(FILTERS) do
		window.filters[i] = UI.Chip(window.inbox, L[filter[2]], function()
			M.filter, M.offset = filter[1], 0
			M.Draw()
		end)
	end
	window.back = UI.SmallButton(window.inbox, L["Back to the list"], function() M.Open(nil) end)
	window.back:SetPoint("TOPLEFT", window.inbox, "TOPLEFT", PAD, -HEAD)
	window.thumb = window.inbox:CreateTexture(nil, "OVERLAY")
	window.thumb:SetColorTexture(1, 1, 1, 0.25)
	window.empty = UI.Text(window.inbox, "note", "muted")
	window.sum = UI.Text(window.inbox, "note", "muted")
	window.sum:SetPoint("BOTTOMLEFT", window.inbox, "BOTTOMLEFT", PAD, 18)
	window.collect = UI.SmallButton(window.inbox, L["Collect all"], function() M.Collect() end, true)
	window.collect:SetPoint("BOTTOMRIGHT", window.inbox, "BOTTOMRIGHT", -PAD, 13)
	window.gold = UI.SmallButton(window.inbox, L["Gold only"], function() M.Collect(nil, nil, true) end)
	window.gold:SetPoint("RIGHT", window.collect, "LEFT", -6, 0)
	window.sum:SetPoint("RIGHT", window.gold, "LEFT", -8, 0)
	window.sum:SetWordWrap(false)
	window:SetScript("OnMouseWheel", function(_, delta)
		if M.page == "book" then
			M.ScrollBook(delta)
		elseif M.page == "inbox" then
			M.offset = math.max(0, M.offset - delta * 2)
		end
		M.Draw()
	end)
	M.CreateLetter(window.inbox)
	window.pane = M.pane
	M.CreateSend(window)
	M.CreateBook(window)
	M.book:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -(HEAD + 4))
	M.book:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, PAD)
	M.send:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -(HEAD + 4))
	M.send:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 0)
end
