-- Conversations and quests: a card, a panel at the edge, or subtitles at the bottom of the screen that are read bit by bit.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD = M.PAD
local FOOT = 50
local LOOKS = {
	card = { width = 500, columns = 2, size = "body", most = 560 },
	side = { width = 340, columns = 1, size = "body" },
	haze = { width = 820, columns = 3, size = "title", most = 460, middle = true },
}
local BIT = 230 -- (letters of a subtitle)
local window, sheet
local bits, bit, heard = {}, 1, nil
local bound = false

local function Name()
	local look = M.DB().talk
	return LOOKS[look] and look or "card"
end

-- A text in bits for the subtitles: whole sentences as long as they fit, a new paragraph always begins a new bit.
function M.Bits(text)
	local list = {}
	for paragraph in (text or ""):gmatch("[^\n]+") do
		local now = ""
		for sentence in (paragraph .. " "):gmatch(".-[%.!%?]*%s") do
			if now ~= "" and #now + #sentence > BIT then
				list[#list + 1] = strtrim(now)
				now = ""
			end
			now = now .. sentence
		end
		if strtrim(now) ~= "" then list[#list + 1] = strtrim(now) end
	end
	return list
end

-- ---- pieces -------------------------------------------------------------------------------------------------------------------
local texts, entries, cells = { n = 0 }, { n = 0 }, { n = 0 }
local function Next(pool, create)
	pool.n = pool.n + 1
	pool[pool.n] = pool[pool.n] or create()
	pool[pool.n]:Show()
	return pool[pool.n]
end
local function Rest(pool)
	for i = pool.n + 1, #pool do pool[i]:Hide() end
end

local function CreateText()
	local text = UI.Text(sheet, "body")
	text:SetJustifyV("TOP")
	return text
end

local function CreateEntry()
	local entry = CreateFrame("Button", nil, sheet)
	entry.back = UI.Shape(entry, "BACKGROUND", "button")
	entry.back:SetAllPoints(entry)
	entry.icon = entry:CreateTexture(nil, "ARTWORK")
	entry.icon:SetSize(18, 18)
	entry.icon:SetPoint("LEFT", entry, "LEFT", 7, 0)
	entry.mark = UI.Text(entry, "title")
	entry.mark:SetPoint("CENTER", entry, "LEFT", 16, 0)
	entry.word = UI.Text(entry, "body")
	entry.word:SetPoint("LEFT", entry, "LEFT", 33, 0)
	function entry.Paint() UI.Paint(entry.back, "ink", entry.hover and 0.12 or 0.04) end
	entry:SetScript("OnEnter", function()
		entry.hover = true
		entry.Paint()
		if entry.own.spell then
			GameTooltip:SetOwner(entry, "ANCHOR_RIGHT")
			GameTooltip:SetSpellByID(entry.own.spell)
			GameTooltip:Show()
		end
	end)
	entry:SetScript("OnLeave", function()
		entry.hover = false
		entry.Paint()
		GameTooltip:Hide()
	end)
	entry:SetScript("OnClick", function() entry.own.act() end)
	return entry
end

local function CreateCell()
	local cell = CreateFrame("Button", nil, sheet)
	cell:SetHeight(44)
	cell.back = UI.Shape(cell, "BACKGROUND", "button")
	cell.back:SetAllPoints(cell)
	cell.edge = cell:CreateTexture(nil, "BORDER") -- (the chosen one)
	cell.edge:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -7)
	cell.edge:SetPoint("BOTTOMLEFT", cell, "BOTTOMLEFT", 0, 7)
	cell.edge:SetWidth(3)
	cell.edge:SetColorTexture(1, 1, 1, 1)
	cell.icon = cell:CreateTexture(nil, "ARTWORK")
	cell.icon:SetSize(32, 32)
	cell.icon:SetPoint("LEFT", cell, "LEFT", 7, 0)
	cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	cell.count = UI.Text(cell, "bagCount")
	cell.count:SetPoint("BOTTOMRIGHT", cell.icon, "BOTTOMRIGHT", -2, 1)
	cell.name = UI.Text(cell, "note")
	cell.name:SetWordWrap(false)
	cell.worth = UI.Text(cell, "quest", "muted")
	cell.worth:SetPoint("LEFT", cell.icon, "RIGHT", 9, -9)
	function cell.Paint()
		UI.Paint(cell.back, "ink", cell.picked and 0.2 or cell.hover and 0.12 or 0.05)
		cell.edge:SetShown(cell.picked or false)
		UI.Paint(cell.edge, "highlight")
	end
	cell:SetScript("OnEnter", function()
		cell.hover = true
		cell.Paint()
		GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
		K.Safe(cell.own.tip)
		GameTooltip:Show()
	end)
	cell:SetScript("OnLeave", function()
		cell.hover = false
		cell.Paint()
		GameTooltip:Hide()
	end)
	cell:SetScript("OnClick", function()
		if IsModifiedClick() and cell.own.link and HandleModifiedItemClick(cell.own.link) then return end
		if cell.own.choice and cell.choosing then M.Choose(cell.own.choice) end
	end)
	return cell
end

-- ---- laying them out, from the top down ------------------------------------------------------------------------------------------
local function PutText(y, look, width, text, size, color, gap)
	if not text then return y end
	local piece = Next(texts, CreateText)
	Style.Font(piece, size)
	piece:SetTextColor(Style.Color(color))
	piece:SetJustifyH(look.middle and "CENTER" or "LEFT")
	piece:SetWidth(width)
	piece:SetText(text)
	piece:ClearAllPoints()
	piece:SetPoint("TOPLEFT", sheet, "TOPLEFT", 0, -y - (gap or 0))
	return y + (gap or 0) + piece:GetStringHeight() + 6
end

local function PutEntries(y, look, width, list)
	if #list == 0 then return y end
	y = y + 6
	for _, own in ipairs(list) do
		local entry = Next(entries, CreateEntry)
		entry.own = own
		entry.icon:SetShown(own.icon ~= nil)
		if own.icon then entry.icon:SetTexture(own.icon) end
		entry.mark:SetText(own.mark or "")
		entry.mark:SetTextColor(Style.Color(own.quiet and "muted" or "neutral"))
		entry.word:SetTextColor(Style.Color(own.quiet and "muted" or "ink"))
		local wide = look.middle and 520 or width
		entry.word:SetWidth(wide - 42)
		entry.word:SetText(own.word)
		local height = math.max(30, entry.word:GetStringHeight() + 12)
		entry:SetSize(wide, height)
		entry:ClearAllPoints()
		entry:SetPoint("TOPLEFT", sheet, "TOPLEFT", (width - wide) / 2, -y)
		entry.Paint()
		y = y + height + 4
	end
	return y + 4
end

local function Worth(own) return (own.worth or 0) * math.max(1, own.count or 1) end

-- The reward a vendor pays most for, if that is wanted.
local function Best(list)
	local best
	if not (K:GetModule("QoL") and K:GetDB("QoL").best) then return end
	for _, own in ipairs(list) do if own.choice and Worth(own) > (best and Worth(best) or 0) then best = own end end
	return best
end

local function PutThings(y, look, width, list, page)
	if not list or #list == 0 then return y end
	local columns = math.min(look.columns, look.middle and #list or look.columns)
	local wide = look.middle and 232 or (width - (look.columns - 1) * 8) / look.columns
	local best = page.choices and page.choices > 1 and list == page.things and Best(list) or nil
	for i, own in ipairs(list) do
		local cell = Next(cells, CreateCell)
		cell.own, cell.choosing = own, page.yes ~= nil and page.choices ~= nil and page.choices > 1 and page.handing
		cell.picked = own.choice ~= nil and own.choice == page.chosen
		cell.icon:SetTexture(own.texture)
		if own.usable then cell.icon:SetVertexColor(1, 1, 1) else cell.icon:SetVertexColor(1, 0.35, 0.35) end
		cell.count:SetText(own.count and own.count > 1 and own.count or "")
		local worth = own.worth and own.worth > 0
		cell.worth:SetText(worth and L["sells for %s"]:format(UI.Coins(own.worth * math.max(1, own.count or 1))) or "")
		if own == best then cell.worth:SetText(L["sells best: %s"]:format(UI.Coins(Worth(own)))) end
		cell.worth:SetTextColor(Style.Color(own == best and "rep" or "muted"))
		cell.name:SetText(own.name)
		if own.usable then M.NameColor(cell.name, own.quality) else cell.name:SetTextColor(Style.Color("bad")) end
		cell.name:ClearAllPoints()
		cell.name:SetPoint("LEFT", cell.icon, "RIGHT", 9, worth and 8 or 0)
		cell.name:SetPoint("RIGHT", cell, "RIGHT", -6, worth and 8 or 0)
		cell:SetWidth(wide)
		cell:ClearAllPoints()
		local column, row = (i - 1) % columns, math.floor((i - 1) / columns)
		local inRow = math.min(columns, #list - row * columns)
		local left = look.middle and (width - inRow * wide - (inRow - 1) * 8) / 2 or 0
		cell:SetPoint("TOPLEFT", sheet, "TOPLEFT", left + column * (wide + 8), -y - row * 50)
		cell.Paint()
	end
	return y + math.ceil(#list / columns) * 50 + 2
end

-- ---- the space bar ------------------------------------------------------------------------------------------------------------------
-- Ours only while someone talks, and never in combat: then it belongs to the game.
local page
local function SpaceDoes()
	if not page then return end
	if Name() == "haze" and bit < #bits then return function() M.ReadOn() end end
	if page.yes then return page.yes.space and page.yes.usable and page.yes.act or nil end
	return page.first and page.first.act or nil
end

function M.TalkSpace(on)
	on = on and M.DB().space and window:IsShown() and SpaceDoes() ~= nil or false
	if on == bound or InCombatLockdown() then return end
	bound = on
	if on then SetOverrideBindingClick(window.space, true, "SPACE", "KaelUITalkOn") else ClearOverrideBindings(window.space) end
end

function M.ReadOn()
	bit = bit + 1
	M.DrawTalk()
end

-- ---- all of it ------------------------------------------------------------------------------------------------------------------------
local function DrawFoot(look, width)
	local yes, no = page.yes, page.no
	local reading = look.middle and bit < #bits
	window.yes:SetShown(yes ~= nil)
	window.no:SetShown(no ~= nil)
	window.on:SetShown(reading)
	if yes then
		window.yes.Word(yes.word)
		window.yes.SetUsable(yes.usable)
	end
	if no then window.no.Word(no.word) end
	if reading then window.on.Word(L["Read on"]) end
	local does = M.DB().space and not InCombatLockdown() and SpaceDoes()
	local what = does and (reading and L["Read on"] or page.yes and page.yes.word or page.first and page.first.word)
	window.hint:SetText(what and (look.width < 400 and L["Space bar"] or L["Space bar: %s"]:format(what)) or "")
	local x, buttons = 0, {}
	for _, button in ipairs({ window.yes, window.on, window.no }) do
		if button:IsShown() then
			buttons[#buttons + 1] = button
			x = x + button:GetWidth() + 6
		end
	end
	x = look.middle and (width + 2 * PAD - x + 6) / 2 or PAD
	for _, button in ipairs(buttons) do
		button:ClearAllPoints()
		button:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", x, 12)
		x = x + button:GetWidth() + 6
	end
	window.hint:ClearAllPoints()
	window.hint:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 18)
end

function M.DrawTalk()
	if not window or not window:IsShown() then return end
	local quest = QuestFrame:IsShown()
	page = quest and M.ReadQuest() or not quest and GossipFrame:IsShown() and M.ReadGossip() or nil
	if not page then return end
	page.handing = quest and QuestFrameRewardPanel:IsShown()
	local name = Name()
	local look = LOOKS[name]
	local width = look.width - 2 * PAD
	local key = (page.title or "") .. (page.text or "")
	if key ~= heard then -- (something new is said)
		heard, bits, bit = key, M.Bits(page.text), 1
		window.scroll.To(0)
	end
	window.name:SetText(page.title or "")
	window.name:SetJustifyH(look.middle and "CENTER" or "LEFT")
	window.from:SetText(page.from and L["from %s"]:format(page.from) or "")
	window.from:SetWidth(width)
	window.from:SetJustifyH(look.middle and "CENTER" or "LEFT")
	window.cross:SetShown(page.no ~= nil)

	texts.n, entries.n, cells.n = 0, 0, 0
	local y = PutText(0, look, width, look.middle and bits[bit] or page.text, look.size, "highlight")
	y = PutText(y, look, width, page.goal, "body", "neutral", 6)
	y = PutText(y, look, width, page.note, "note", "warn")
	y = PutText(y, look, width, page.warning, "note", "bad", 4)
	y = PutText(y, look, width, page.header, "note", "muted", 8)
	y = PutThings(y, look, width, page.things, page)
	y = PutText(y, look, width, page.header2, "note", "muted", 6)
	y = PutThings(y, look, width, page.things2, page)
	y = PutText(y, look, width, page.more, "note", "ink", 4)
	y = PutEntries(y, look, width, page.entries or {})
	Rest(texts) Rest(entries) Rest(cells)
	y = math.max(1, y)

	local head = page.from and 66 or 46
	local room = look.most or 1080 / M.DB().scale - head - FOOT
	local seen = math.min(y, room)
	window.Lay(look.width, head + seen + FOOT + 4)
	window.fixed = look.middle
	if look.middle then
		window:ClearAllPoints()
		window:SetPoint("BOTTOM", M.talkPlace, "BOTTOM", 0, 0)
	end
	sheet:SetSize(width, y)
	window.scroll:ClearAllPoints()
	window.scroll:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -head)
	window.scroll:SetSize(width, seen)
	window.line:SetShown(y > room)
	window.reach = { head = head, seen = seen, all = y }
	M.DrawTalkLine()
	DrawFoot(look, width)
	M.TalkSpace(true)
end

-- A thin line at the right shows where in a long text one is.
function M.DrawTalkLine()
	local r = window.reach
	if not r or r.all <= r.seen then return end
	window.line:SetSize(3, r.seen * r.seen / r.all)
	window.line:ClearAllPoints()
	window.line:SetPoint("TOPRIGHT", window, "TOPRIGHT", -5, -r.head - r.seen * window.scroll:GetVerticalScroll() / r.all)
end

local function Close() if page and page.no then page.no.act() end end

local function Create()
	M.talkPlace = CreateFrame("Frame", nil, UIParent)
	M.talkPlace:SetSize(LOOKS.haze.width, 200)
	K:RegisterMover(M.talkPlace, "talk", L["Subtitles"], { "BOTTOM", "BOTTOM", 0, 190 }, function() return M.DB().scale end)
	window = M.Window("talk", Name, function() M.DrawTalk() end, Close)
	M.talk = window
	window.from = UI.Text(window, "note", "muted")
	window.from:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -38)
	window.from:SetWordWrap(false)
	window.scroll = UI.Scroller(window)
	sheet = CreateFrame("Frame", nil, window.scroll)
	window.sheet = sheet
	window.scroll:SetScrollChild(sheet)
	window.scroll:HookScript("OnMouseWheel", function() M.DrawTalkLine() end)
	window.line = window:CreateTexture(nil, "ARTWORK")
	window.line:SetColorTexture(1, 1, 1, 1)
	UI.OnStyle(function() UI.Paint(window.line, "ink", 0.25) end)
	window.yes = UI.SmallButton(window, L["Accept"], function() page.yes.act() end, true)
	window.on = UI.SmallButton(window, L["Read on"], function() M.ReadOn() end)
	window.no = UI.SmallButton(window, L["Decline"], Close)
	window.hint = UI.Text(window, "quest", "muted")
	window.space = CreateFrame("Button", "KaelUITalkOn", window)
	window.space:SetScript("OnClick", function()
		local act = SpaceDoes()
		if act then act() end
	end)
	window.texts, window.entries, window.cells = texts, entries, cells
end

-- The game still leads the conversation: its windows stay open, unseen.
function M.FollowTalk()
	local ours = M.DB().talk ~= "game"
	for _, frame in ipairs({ QuestFrame, GossipFrame }) do
		UI.Unseen(frame, ours)
	end
	if ours and (QuestFrame:IsShown() or GossipFrame:IsShown()) then
		window:Show()
		M.DrawTalk()
	elseif window:IsShown() then
		window:Hide()
		page, heard = nil, nil
		GameTooltip:Hide()
		M.TalkSpace(false)
	end
end

function M.StartTalk()
	Create()
	local function Follow() K.Safe(M.FollowTalk) end
	local function Turned()
		M.ForgetChoice()
		Follow()
	end
	for _, frame in ipairs({ QuestFrameGreetingPanel, QuestFrameDetailPanel, QuestFrameProgressPanel, QuestFrameRewardPanel }) do frame:HookScript("OnShow", Turned) end
	for _, frame in ipairs({ QuestFrame, GossipFrame }) do
		frame:HookScript("OnShow", Follow)
		frame:HookScript("OnHide", Follow)
	end
	local waiting = false
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "GOSSIP_SHOW", "GOSSIP_OPTIONS_REFRESHED", "QUEST_ITEM_UPDATE", "QUEST_LOG_UPDATE", "GET_ITEM_INFO_RECEIVED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then return K.Safe(M.TalkSpace, false) end
		if waiting or not window:IsShown() then return end
		waiting = true
		C_Timer.After(0, function()
			waiting = false
			Follow()
		end)
	end)
end
