-- The quests: a list by zones, and one quest to read. (MapWindow.lua puts them beside the map, onto it, or under it.)
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PART, QUEST, THING = 28, 40, 34
local MISSING = 134400 -- (the question mark, until the game knows the picture)
local list, page, words, chosen
local rows, parts = {}, {}

local function Hover(row, on)
	row.hover = on
	UI.Paint(row.back, "ink", (row.quest and row.quest.id == chosen) and 0.12 or on and 0.06 or 0)
end

local function Line(pool, i, height, click)
	if pool[i] then return pool[i] end
	local row = CreateFrame("Button", nil, list.sheet)
	row:SetHeight(height)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row:SetScript("OnEnter", function() Hover(row, true) end)
	row:SetScript("OnLeave", function() Hover(row, false) end)
	row:SetScript("OnClick", function(_, button) click(row, button) end)
	pool[i] = row
	return row
end

local function Part(i)
	local row = Line(parts, i, PART - 4, function(row)
		M.FoldQuests(row.part)
		M.DrawMap()
	end)
	if not row.name then
		row.name = UI.Text(row, "note", "muted")
		row.name:SetPoint("LEFT", row, "LEFT", 6, 0)
		row.name:SetWordWrap(false)
		row.mark = UI.Text(row, "note", "muted")
		row.mark:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	end
	return row
end

local function Quest(i)
	local row = Line(rows, i, QUEST - 2, function(row, button)
		if button == "RightButton" or IsShiftKeyDown() then
			M.WatchQuest(row.quest.id)
			return M.DrawMap()
		end
		M.ReadQuestOf(row.quest.id, true)
	end)
	if not row.name then
		row.level = UI.Text(row, "note")
		row.level:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -4)
		row.name = UI.Text(row, "body", "ink")
		row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 32, -2)
		row.name:SetWordWrap(false)
		row.line = UI.Text(row, "note")
		row.line:SetPoint("TOPLEFT", row, "TOPLEFT", 32, -20)
		row.line:SetWordWrap(false)
		row.dot = UI.Shape(row, "ARTWORK", "dot")
		row.dot:SetSize(7, 7)
		row.dot:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	end
	return row
end

-- Fills the list; returns how high it is and the words for how many quests there are.
local function DrawList(width)
	local all, count, most = M.QuestList(words)
	local y, p, q = 0, 0, 0
	for _, part in ipairs(all) do
		p = p + 1
		local head = Part(p)
		head.part = part
		head.name:SetText(part.name)
		head.name:SetWidth(width - 30)
		head.mark:SetText(part.folded and "+" or "–")
		head:SetPoint("TOPLEFT", list.sheet, "TOPLEFT", 0, -y)
		head:SetWidth(width)
		head:Show()
		Hover(head, head.hover)
		y = y + PART
		for _, quest in ipairs(part.quests) do
			q = q + 1
			local row = Quest(q)
			row.quest = quest
			row.level:SetText(quest.level)
			row.level:SetTextColor(Style.Color(quest.color))
			row.name:SetText(quest.title)
			row.name:SetWidth(width - 54)
			row.line:SetText(quest.line)
			row.line:SetWidth(width - 54)
			row.line:SetTextColor(Style.Color(quest.ready and "rep" or "muted"))
			row.dot:SetShown(quest.watched)
			UI.Paint(row.dot, "rep")
			row:SetPoint("TOPLEFT", list.sheet, "TOPLEFT", 0, -y)
			row:SetWidth(width)
			row:Show()
			Hover(row, row.hover)
			y = y + QUEST
		end
		y = y + 4
	end
	for i = p + 1, #parts do parts[i]:Hide() end
	for i = q + 1, #rows do rows[i]:Hide() end
	list.none:SetShown(q == 0 and p == 0)
	list.none:SetText(words and L["No quest fits."] or L["No quests."])
	list.none:SetWidth(width - 12)
	return math.max(y, 30), L["%d of %d"]:format(count, most)
end

-- ---- one quest ------------------------------------------------------------------------------------------------------------------
local texts, things = {}, {}
local function Text(i, size, color, y, width, word)
	texts[i] = texts[i] or UI.Text(page.sheet, "note")
	local text = texts[i]
	Style.Font(text, size)
	text:SetTextColor(Style.Color(color))
	text:SetWidth(width)
	text:SetText(word)
	text:SetPoint("TOPLEFT", page.sheet, "TOPLEFT", 0, -y)
	text:Show()
	return y + text:GetStringHeight()
end

local function Thing(i, own, x, y, width)
	local row = things[i]
	if not row then
		row = CreateFrame("Frame", nil, page.sheet)
		row:SetHeight(THING - 4)
		row.tile = UI.Tile(row, THING - 6, function() row.own.tip() end, function()
			local link = row.own.link and row.own.link()
			if link and IsModifiedClick() then HandleModifiedItemClick(link) end
		end)
		row.tile:SetPoint("LEFT", row, "LEFT", 0, 0)
		row.name = UI.Text(row, "note")
		row.name:SetPoint("LEFT", row.tile, "RIGHT", 8, 0)
		row.name:SetWordWrap(false)
		things[i] = row
	end
	row.own = own
	row.tile.Set(own.texture or MISSING, own.count)
	row.name:SetText(own.name)
	row.name:SetWidth(width - THING - 6)
	if own.usable == false then row.name:SetTextColor(Style.Color("bad")) else M.NameColor(row.name, own.quality) end
	row:SetWidth(width)
	row:SetPoint("TOPLEFT", page.sheet, "TOPLEFT", x, -y)
	row:Show()
end

local function DrawPage(width)
	local own = M.QuestPage(chosen)
	local n, t, y = 0, 0, 0
	local function Write(size, color, word, gap)
		n = n + 1
		y = Text(n, size, color, y + (gap or 0), width, word)
	end
	local function Things(title, all)
		if #all == 0 then return end
		Write("note", "muted", title, 14)
		y = y + 5
		local columns = width > 380 and 2 or 1
		local wide = width / columns
		for i, thing in ipairs(all) do
			t = t + 1
			Thing(t, thing, (i - 1) % columns * wide, y + math.floor((i - 1) / columns) * THING, wide)
		end
		y = y + math.ceil(#all / columns) * THING - 4
	end
	if own then
		Write("title", "ink", own.title)
		local about = L["Level %d"]:format(own.level or 0)
		if own.part then about = about .. ", " .. own.part end
		Write("note", "muted", about, 2)
		if own.group and own.group > 1 then Write("note", "warn", L["For a group of %d"]:format(own.group), 2) end
		if own.goal then Write("note", "soft", own.goal, 10) end
		if own.ready then
			Write("note", "rep", L["Ready to hand in"], 10)
		elseif #own.goals > 0 then
			Write("note", "muted", L["Goals"], 14)
			for _, goal in ipairs(own.goals) do Write("note", goal.done and "muted" or "ink", goal.text, 3) end
		end
		Things(#own.choices > 1 and L["One of these as a reward"] or L["Reward"], own.choices)
		Things(#own.choices > 0 and L["And always"] or L["Reward"], own.gifts)
		if own.more then Write("note", "soft", own.more, 8) end
		if own.story then
			Write("note", "muted", L["The story"], 16)
			Write("note", "soft", own.story, 3)
		end
		page.watch.Word(own.watched and L["Stop tracking"] or L["Track"])
		page.share:SetShown(own.share)
		page.drop:SetShown(own.drop)
		page.drop.Word(own.armed and L["Really abandon?"] or L["Abandon"])
	end
	page.watch:SetShown(own ~= nil)
	if not own then
		page.share:Hide()
		page.drop:Hide()
		Write("note", "muted", L["Click a quest to read it."])
	end
	local lost = own and own.armed and M.LostWithQuest(chosen)
	page.lost:SetShown(own ~= nil and own.armed)
	page.lost:SetText(lost and L["You also lose: %s"]:format(lost) or L["Click again to abandon it."])
	page.lost:SetWidth(width)
	for i = n + 1, #texts do texts[i]:Hide() end
	for i = t + 1, #things do things[i]:Hide() end
	return y + 8
end

-- ---- for the map ----------------------------------------------------------------------------------------------------------------
function M.ChosenQuest() return chosen end

-- show: also shows it on the map (a click on it in the list).
function M.ReadQuestOf(id, show)
	M.CalmQuest()
	if id ~= chosen then page.To(0) end
	chosen = id
	if id then
		C_QuestLog.RequestLoadQuestByID(id)
		if show then M.ShowQuestOnMap(id) end
	end
	M.DrawMap()
end

function M.SearchQuests(text)
	local was = words
	words = strtrim(text) ~= "" and text or nil
	if words and not was then M.UnfoldQuests() end
	list.To(0)
	M.DrawMap()
end

function M.HideQuestList() list.parent:Hide() end
function M.HideQuestPage() page.parent:Hide() end

-- Returns the words for how many, and how high the list is.
function M.PlaceQuestList(x, y, width, height)
	list.parent:Show()
	local all, count = DrawList(width)
	list.Place(x, y, width, height, all)
	return count, math.min(all, height)
end

-- With its buttons at the foot.
function M.PlaceQuestPage(x, y, width, height)
	page.parent:Show()
	local all = DrawPage(width)
	local foot = 34 + (page.lost:IsShown() and page.lost:GetStringHeight() + 6 or 0)
	page.Place(x, y, width, height - foot, all)
	page.lost:SetPoint("TOPLEFT", page.parent, "TOPLEFT", x, -(y + height - foot + 4))
	local left = x
	for _, button in ipairs({ page.watch, page.share, page.drop }) do
		if button:IsShown() then
			button:SetPoint("TOPLEFT", page.parent, "TOPLEFT", left, -(y + height - 26))
			left = left + button:GetWidth() + 6
		end
	end
end

function M.CreateQuests(parent)
	local function Holder() -- (hides a pane with all that belongs to it)
		local holder = CreateFrame("Frame", nil, parent)
		holder:SetAllPoints(parent)
		return holder
	end
	local left, right = Holder(), Holder()
	list = M.Pane(left, function() end)
	list.parent = left
	list.none = UI.Text(list.sheet, "note", "muted")
	list.none:SetPoint("TOPLEFT", list.sheet, "TOPLEFT", 6, -6)
	page = M.Pane(right, function() end)
	page.parent = right
	page.lost = UI.Text(right, "note", "warn")
	page.watch = UI.SmallButton(right, L["Track"], function()
		M.WatchQuest(chosen)
		M.DrawMap()
	end, true)
	page.share = UI.SmallButton(right, L["Share with the group"], function() M.ShareQuest(chosen) end)
	page.drop = UI.SmallButton(right, L["Abandon"], function()
		M.AbandonQuest(chosen)
		M.DrawMap()
	end)
	M.questRows, M.questParts, M.questPage, M.questTexts, M.questThings = rows, parts, page, texts, things
end
