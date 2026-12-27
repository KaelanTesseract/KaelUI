-- The ledger's page: sums on top, the single lines below.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local ROW, TOP, GAP = 40, 104, 8
local SPANS = { { 0, "Today" }, { 7, "7 days" }, { 30, "30 days" }, { 90, "90 days" } }
local KINDS = { sold = "Sold", bought = "Bought", got = "Money received", sent = "Money sent", paid = "Paid on delivery", post = "Postage", lost = "Deposit lost" }
local page
local span, everyone, offset = 7, false, 0

local function Since()
	local now = time()
	if span > 0 then return now - span * 86400 end
	local d = date("*t", now)
	return now - d.hour * 3600 - d.min * 60 - d.sec
end

local function Signed(money)
	if money == 0 then return "0" end
	return (money < 0 and "-" or "+") .. M.Coins(math.abs(money))
end

function M.CreateBook(parent)
	page = CreateFrame("Frame", nil, parent)
	M.book = page
	page.spans, page.sums, page.rows = {}, {}, {}
	for i, one in ipairs(SPANS) do
		page.spans[i] = UI.Chip(page, "", function() span, offset = one[1], 0; M.Draw() end)
		page.spans[i]:SetPoint("TOPLEFT", i > 1 and page.spans[i - 1] or page, i > 1 and "TOPRIGHT" or "TOPLEFT", i > 1 and 2 or 0, 0)
	end
	page.who = UI.Chip(page, "", function() everyone, offset = not everyone, 0; M.Draw() end)
	page.who:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 0)
	for i, label in ipairs({ L["Earned"], L["Spent"], L["Left over"] }) do
		local sum = CreateFrame("Frame", nil, page)
		sum:SetHeight(54)
		local back = UI.Shape(sum, "BACKGROUND", "button")
		back:SetAllPoints(sum)
		UI.OnStyle(function() UI.Paint(back, "ink", 0.07) end)
		sum.label = UI.Text(sum, "note", "muted")
		sum.label:SetPoint("TOPLEFT", sum, "TOPLEFT", 10, -8)
		sum.label:SetText(label)
		sum.money = UI.Text(sum, "body")
		sum.money:SetPoint("BOTTOMLEFT", sum, "BOTTOMLEFT", 10, 8)
		page.sums[i] = sum
	end
	page.empty = UI.Text(page, "note", "muted")
	page.empty:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -TOP)
	page.empty:SetText(L["Nothing yet. The ledger counts from now on."])
	page.begun = UI.Text(page, "note", "muted")
	page.begun:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -TOP + 6)
	page.thumb = page:CreateTexture(nil, "OVERLAY")
	page.thumb:SetColorTexture(1, 1, 1, 0.25)
end

local function Row(n)
	local row = page.rows[n]
	if row then return row end
	row = CreateFrame("Frame", nil, page)
	row:SetHeight(ROW)
	row.money = UI.Text(row, "note")
	row.money:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -4)
	row.name = UI.Text(row, "note", "ink")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -4)
	row.name:SetPoint("RIGHT", row.money, "LEFT", -8, 0)
	row.name:SetWordWrap(false)
	row.when = UI.Text(row, "note", "muted")
	row.when:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 4)
	row.kind = UI.Text(row, "note", "muted")
	row.kind:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 4)
	page.rows[n] = row
	return row
end

function M.ScrollBook(delta) offset = math.max(0, offset - delta * 2) end

function M.DrawBook(width, height)
	for i, one in ipairs(SPANS) do page.spans[i].Set(L[one[2]], span == one[1]) end
	page.who.Set(everyone and L["All characters"] or L["This character"], true)
	local list, got, spent = M.ReadBook(Since(), not everyone and UnitGUID("player") or nil)
	local each = (width - 2 * GAP) / 3
	for i, money in ipairs({ got, -spent, got - spent }) do
		local sum = page.sums[i]
		sum:SetWidth(each)
		sum:ClearAllPoints()
		sum:SetPoint("TOPLEFT", page, "TOPLEFT", (i - 1) * (each + GAP), -36)
		sum.money:SetText(Signed(money))
		sum.money:SetTextColor(Style.Color(money < 0 and "bad" or "ink"))
	end
	-- A span longer than the ledger is old shows no more than a shorter one: say why.
	local young = span > 0 and M.BookSince() > Since() and #list > 0
	local top = TOP + (young and 20 or 0)
	page.begun:SetShown(young)
	page.begun:SetText(L["The ledger counts since %s."]:format(date(L["%m/%d %H:%M"], M.BookSince())))
	page.empty:SetShown(#list == 0)
	local room = math.max(1, math.floor((height - top) / ROW))
	offset = math.max(0, math.min(offset, #list - room))
	local shown = math.min(room, #list)
	for n = 1, math.max(shown, #page.rows) do
		local line = n <= shown and list[n + offset]
		local row = line and Row(n) or page.rows[n]
		row:SetShown(line ~= nil and line ~= false)
		if line then
			row:SetWidth(width)
			row:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -(top + (n - 1) * ROW))
			row.name:SetText(line.n or "")
			row.money:SetText(Signed(line.m))
			row.money:SetTextColor(Style.Color(line.own and "muted" or line.m < 0 and "bad" or "ink"))
			row.kind:SetText(line.own and L["Between your characters"] or L[KINDS[line.k] or "Postage"])
			row.when:SetText(date(L["%m/%d %H:%M"], line.t))
		end
	end
	page.thumb:SetShown(#list > room)
	if #list > room then
		local whole = room * ROW
		local size = math.max(16, whole * room / #list)
		page.thumb:SetSize(3, size)
		page.thumb:ClearAllPoints()
		page.thumb:SetPoint("TOPLEFT", page, "TOPLEFT", width + 5, -(top + (whole - size) * offset / (#list - room)))
	end
end
