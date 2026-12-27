-- Writing: to whom, subject, letter, things and money. The game holds the things and sends; we only fill in.
local _, M = ...
local K = KaelUI
local L = K.L
local UI = K.UI

local LABEL, TILE, GAP, BODY, RECENT = 64, 36, 6, 110, 8
local page, sending, cod = nil, false, false

local function Money()
	local function Part(field) return tonumber(field:GetText()) or 0 end
	return Part(page.gold) * 10000 + Part(page.silver) * 100 + Part(page.copper)
end

local function Things()
	local n, first = 0, nil
	for slot = 1, ATTACHMENTS_MAX_SEND do
		if HasSendMailItem(slot) then
			n = n + 1
			if not first then
				local name, _, _, count = GetSendMailItem(slot)
				first = name and ((count or 1) > 1 and ("%s (%d)"):format(name, count) or name)
			end
		end
	end
	return n, first
end

-- What still stands in the way; nothing when it can go.
local function Problem()
	if strtrim(page.to:GetText()) == "" then return L["Who shall get it?"] end
	if strtrim(page.subject:GetText()) == "" then return L["A subject is missing."] end
	local money = Money()
	if cod then
		if not C_Mail.IsCODEnabled() then return L["Cash on delivery isn't possible here."] end
		if money == 0 then return L["What shall it cost?"] end
		if Things() == 0 then return L["Cash on delivery needs a thing to pay for."] end
		if money > MAX_COD_AMOUNT * 10000 then return L["At most %s by cash on delivery."]:format(M.Coins(MAX_COD_AMOUNT * 10000)) end
		money = 0
	end
	if money + GetSendMailPrice() > GetMoney() then return L["You don't have that much money."] end
end

local function Send()
	if sending or Problem() or C_Mail.IsCommandPending() then return end
	local money, to = Money(), strtrim(page.to:GetText())
	SetSendMailCOD(cod and money or 0)
	SetSendMailMoney(cod and 0 or money)
	sending, page.sentTo = true, to
	M.DrawSend()
	SendMail(to, strtrim(page.subject:GetText()), page.body:GetText())
end

local function ClearFields()
	for _, field in ipairs({ page.to, page.subject, page.body, page.gold, page.silver, page.copper }) do
		field:SetText("")
		field:ClearFocus()
	end
	cod, page.named = false, nil
end

local function Clear()
	ClearFields()
	for slot = 1, ATTACHMENTS_MAX_SEND do
		if HasSendMailItem(slot) then ClickSendMailItemButton(slot, true) end
	end
	M.DrawSend()
end

function M.Sent()
	sending = false
	if page.sentTo then
		local recent = K:GetShared("Mail")
		recent.names = recent.names or {}
		for i = #recent.names, 1, -1 do
			if recent.names[i] == page.sentTo or i >= RECENT then table.remove(recent.names, i) end
		end
		table.insert(recent.names, 1, page.sentTo)
		K:Print(L["Sent to %s."]:format(page.sentTo))
	end
	page.sentTo = nil
	ClearFields()
	M.DrawSend()
end

function M.SetSending(on)
	sending = on
	M.DrawSend()
end

function M.LeaveSend() -- (the mailbox is closed: the game has given the things back)
	sending, page.sentTo = false, nil
	M.HideNames()
	ClearFields()
end

-- Our own characters first, then who got the last letters.
local function Names()
	local list, seen = {}, { [K.State.FullName("player")] = true }
	local realm = (UnitGUID("player") or ""):match("^Player%-(%w+)%-")
	local function Add(name)
		if name and not seen[name] then list[#list + 1] = name end
		if name then seen[name] = true end
	end
	for _, char in ipairs(K.State.Characters()) do
		if char.guid:match("^Player%-(%w+)%-") == realm then Add(char.name) end
	end
	for _, name in ipairs(K:GetShared("Mail").names or {}) do Add(name) end
	return list
end

function M.Reply(letter)
	if not letter then return end
	M.page = "send"
	M.Draw()
	page.to:SetText(letter.sender)
	local prefix = (MAIL_REPLY_PREFIX or "RE:") .. " "
	page.subject:SetText(letter.subject:sub(1, #prefix) == prefix and letter.subject or prefix .. letter.subject)
	page.body:SetFocus()
end

function M.CreateSend(parent)
	page = CreateFrame("Frame", nil, parent)
	M.send = page
	page.chips, page.tiles, page.labels = {}, {}, {}
	local function Changed() if page:IsVisible() then M.DrawSend() end end
	local function Field(hint) return UI.Field(page, hint, Changed) end
	page.to, page.subject = Field(L["First and last name"]), Field(L["Subject"])
	page.to:SetMaxLetters(77)
	page.subject:SetMaxLetters(64)

	page.paper = UI.Scroller(page)
	local back = UI.Shape(page, "BACKGROUND", "button")
	back:SetAllPoints(page.paper)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.07) end)
	page.body = CreateFrame("EditBox", nil, page.paper)
	page.body:SetMultiLine(true)
	page.body:SetAutoFocus(false)
	page.body:SetMaxLetters(500)
	page.body:SetTextInsets(10, 10, 7, 7)
	K.Style.Font(page.body, "body")
	page.paper:SetScrollChild(page.body)
	page.paper:EnableMouse(true)
	page.paper:SetScript("OnMouseDown", function() page.body:SetFocus() end)
	page.body:SetScript("OnEscapePressed", function() page.body:ClearFocus() end)
	page.body:SetScript("OnCursorChanged", function(_, _, y, _, height) -- (keeps the written line in sight)
		local top = page.paper:GetVerticalScroll()
		if -y < top then page.paper.To(-y) elseif -y + height + 14 > top + BODY then page.paper.To(-y + height + 14 - BODY) end
	end)

	page.gold, page.silver, page.copper = Field(""), Field(""), Field("")
	for _, part in ipairs({ { page.gold, 7, "g" }, { page.silver, 2, "s" }, { page.copper, 2, "c" } }) do
		part[1]:SetNumeric(true)
		part[1]:SetMaxLetters(part[2])
		part[1].unit = UI.Text(page, "note", "muted")
		part[1].unit:SetText(L[part[3]])
	end
	local order = { page.to, page.subject, page.body, page.gold, page.silver, page.copper }
	for i, field in ipairs(order) do
		field:SetScript("OnTabPressed", function() order[i % #order + 1]:SetFocus() end)
	end
	M.NamesFor(page.to, page, page.subject)
	local function Way(value) return function()
		cod = value
		M.DrawSend()
	end end
	page.along = UI.Chip(page, L["Send along"], Way(false))
	page.cash = UI.Chip(page, L["Cash on delivery"], Way(true))
	page.note = UI.Text(page, "note", "muted")
	page.clear = UI.SmallButton(page, L["Clear"], Clear)
	page.go = UI.SmallButton(page, L["Send"], Send, true)
end

local function Label(n, text, y)
	local label = page.labels[n]
	if not label then
		label = UI.Text(page, "note", "muted")
		page.labels[n] = label
	end
	label:SetText(text)
	label:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -(y + 7))
end

local function Tile(slot)
	if not page.tiles[slot] then
		page.tiles[slot] = UI.Tile(page, TILE, function()
			if HasSendMailItem(slot) then
				GameTooltip:SetSendMailItem(slot)
			else
				GameTooltip:SetText(L["Drop a thing here"])
				GameTooltip:AddLine(L["Or right-click it in your bags."], 1, 1, 1)
			end
		end, function(_, button) ClickSendMailItemButton(slot, button == "RightButton") end)
		page.tiles[slot]:SetScript("OnReceiveDrag", function() ClickSendMailItemButton(slot) end)
	end
	return page.tiles[slot]
end

-- Returns the height it takes.
function M.DrawSend(width)
	width = width or page.width
	if not width or page.drawing then return 0 end
	page.drawing, page.width = true, width
	local inner, y = width - LABEL, 0

	-- Names to click.
	local x, n = 0, 0
	for _, name in ipairs(Names()) do
		n = n + 1
		local chip = page.chips[n] or UI.Chip(page, "", function(own) page.to:SetText(own.name) end)
		page.chips[n], chip.name = chip, name
		chip.Set(name, true)
		if x + chip:GetWidth() > inner then n = n - 1; chip:Hide(); break end
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", page, "TOPLEFT", LABEL + x, -y)
		chip:Show()
		x = x + chip:GetWidth() + GAP
	end
	for i = n + 1, #page.chips do page.chips[i]:Hide() end
	y = y + 30

	local function Wide(field, label, index)
		Label(index, label, y)
		field:SetWidth(inner)
		field:ClearAllPoints()
		field:SetPoint("TOPLEFT", page, "TOPLEFT", LABEL, -y)
		y = y + field:GetHeight() + 8
	end
	-- The subject is the first thing's name, until one is written.
	local count, first = Things()
	local subject = page.subject:GetText()
	if (subject == "" or subject == page.named) and subject ~= (first or "") and not page.subject:HasFocus() then
		page.subject:SetText(first or "")
		page.named = first
	end
	Wide(page.to, L["To"], 1)
	Wide(page.subject, L["Subject"], 2)
	page.paper:SetHeight(BODY)
	page.body:SetWidth(inner)
	Wide(page.paper, L["Letter"], 3)

	Label(4, L["Things"], y)
	local row, shown = math.max(1, math.floor((inner + GAP) / (TILE + GAP))), 0
	local spare = false
	for slot = 1, ATTACHMENTS_MAX_SEND do
		local tile, has = Tile(slot), HasSendMailItem(slot)
		local show = has or not spare
		if not has then spare = true end
		tile:SetShown(show)
		if show then
			local _, _, texture, stack
			if has then _, _, texture, stack = GetSendMailItem(slot) end
			tile.Set(has and (texture or "Interface\\Icons\\INV_Misc_QuestionMark") or nil, stack)
			tile:ClearAllPoints()
			tile:SetPoint("TOPLEFT", page, "TOPLEFT", LABEL + shown % row * (TILE + GAP), -(y + math.floor(shown / row) * (TILE + GAP)))
			shown = shown + 1
		end
	end
	y = y + math.ceil(shown / row) * (TILE + GAP) + 4

	Label(5, L["Money"], y)
	x = LABEL
	for _, part in ipairs({ { page.gold, 72 }, { page.silver, 42 }, { page.copper, 42 } }) do
		part[1]:SetWidth(part[2])
		part[1]:ClearAllPoints()
		part[1]:SetPoint("TOPLEFT", page, "TOPLEFT", x, -y)
		part[1].unit:SetPoint("LEFT", part[1], "RIGHT", 4, 0)
		x = x + part[2] + 20
	end
	-- (Taking the thing out must not turn a price into a gift: cash on delivery stays until somebody changes it.)
	page.along.Set(L["Send along"], not cod)
	page.cash.Set(L["Cash on delivery"], cod)
	page.cash:SetShown(cod or count > 0 and C_Mail.IsCODEnabled())
	page.along:SetShown(page.cash:IsShown())
	if x + page.along:GetWidth() + page.cash:GetWidth() + GAP > width then x, y = LABEL, y + 38 end
	page.along:ClearAllPoints()
	page.along:SetPoint("TOPLEFT", page, "TOPLEFT", x, -(y + 4))
	page.cash:SetPoint("LEFT", page.along, "RIGHT", GAP, 0)
	y = y + 46

	local problem = Problem()
	page.go.SetUsable(not problem and not sending)
	page.go:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -y)
	page.clear:SetPoint("RIGHT", page.go, "LEFT", -GAP, 0)
	page.note:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -(y + 4))
	page.note:SetPoint("RIGHT", page.clear, "LEFT", -8, 0)
	page.note:SetText(sending and L["On its way..."] or problem or L["Postage %s"]:format(M.Coins(GetSendMailPrice())))
	page.drawing = false
	return y + 26
end
