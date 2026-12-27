-- The window with friends and guild: a list with words about the chosen one, one wide list, or all in one at the edge.
-- The game's windows open as ever (their keys, their buttons) but unseen, and ours follows them.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, FOOT, SAYS, TITLES = M.PAD, 48, 50, 22
-- columns: where each begins, as a part of the width; "about": the place for the words about one of them
local LOOKS = {
	profile = { width = 1020, about = 340, body = 470, row = 28 },
	tabs = { width = 740, body = 470, row = 28 },
	side = { width = 340, row = 40, head = 74, foot = 80 },
}
local TABS = { { "friends", "Friends" }, { "guild", "Guild" }, { "who", "Players" }, { "ignored", "Ignored" } }
local SIDE_TABS = { { "all", "Contacts" }, { "who", "Players" }, { "ignored", "Ignored" } }
local COLUMNS = {
	guild = { { "name", "Name", 0 }, { "level", "Level", 0.22 }, { "rank", "Rank", 0.3 }, { "zone", "Zone", 0.5 }, { "note", "Note", 0.74 } },
	friends = { { "name", "Name", 0 }, { "level", "Level", 0.38 }, { "zone", "Zone", 0.46 }, { "note", "Note", 0.74 } },
	who = { { "name", "Name", 0 }, { "level", "Level", 0.24 }, { "rank", "Guild", 0.32 }, { "zone", "Zone", 0.62 } },
	ignored = { { "name", "Name", 0 } },
}

local window, about, says, opener
local tab, words, chosen, by, down = "friends", nil, nil, "name", false
local items, rows, room = {}, {}, 0
local flipped, wanted = false, false -- (the game's own window is shown; it is about to be)
local sure -- the friend whose removal was asked for once

local function Name() return LOOKS[M.DB().people] and M.DB().people or "profile" end
local function Tab()
	if Name() == "side" then return (tab == "friends" or tab == "guild") and "all" or tab end
	return tab
end

-- ---- names ----------------------------------------------------------------------------------------------------------------------------
local function Colored(name, class)
	local color = class and RAID_CLASS_COLORS[class]
	return color and ("|cff%02x%02x%02x%s|r"):format(color.r * 255, color.g * 255, color.b * 255, name) or name
end

local function Called(entry)
	local name = entry.name and Colored(entry.name, entry.class)
	return entry.account and name and entry.account .. "  " .. name or name or entry.account or ""
end

local function Act(fn)
	if not fn then return end
	if M.PeopleQuiet() then return K:Print(L["The game allows no messages right now."]) end
	fn()
	if sure then sure = nil end
	C_Timer.After(0.3, function() K.Safe(M.FreshPeople) end)
end

-- Removing asks once more: the button changes its word.
local function Drop(entry)
	if sure ~= entry.key then
		sure = entry.key
		return M.DrawPeople()
	end
	Act(entry.drop)
end

-- ---- the list ---------------------------------------------------------------------------------------------------------------------------
local function Buttons(row, on)
	local entry = row.entry
	local two = {}
	if entry and entry.request then two = { { L["Accept"], entry.yes }, { L["Decline"], entry.no } }
	elseif on and entry then
		if sure == entry.key then two = { { L["Really remove"], function() Drop(entry) end, true }, { L["Keep"], function() sure = nil; M.DrawPeople() end, true } }
		elseif entry.ignored then two = { { L["No longer ignore"], entry.no } }
		else
			if entry.tell then two[1] = { L["Whisper"], entry.tell } end
			if entry.invite then two[#two + 1] = { L["Invite"], entry.invite } end
		end
	end
	local right
	for i = 2, 1, -1 do
		local own, button = two[i], row.buttons[i]
		if own and not button then
			button = UI.SmallButton(row, "", function() local act = row.buttons[i].act; if act[3] then act[2]() else Act(act[2]) end end)
			button:SetHeight(22)
			button:HookScript("OnLeave", function() row.Leave() end)
			row.buttons[i] = button
		end
		if button then
			button:SetShown(own ~= nil)
			if own then
				button.act = own
				button.Word(own[1])
				button:ClearAllPoints()
				if right then button:SetPoint("RIGHT", right, "LEFT", -4, 0) else button:SetPoint("RIGHT", row, "RIGHT", -4, 0) end
				right = button
			end
		end
	end
	-- (what they lie over goes away meanwhile)
	for _, key in ipairs(row.low and { "level" } or { "note", "zone" }) do
		local text = row.texts[key]
		text:SetAlpha(right and (key ~= "zone" or not row.texts.note:IsShown()) and 0 or 1)
	end
end

local function Hover(row, on)
	row.hover = on
	UI.Paint(row.back, "ink", (row.entry and row.entry.key == chosen and Name() == "profile") and 0.12 or on and 0.06 or 0)
	Buttons(row, on)
end

local function Tip(row)
	local entry = row.entry
	if not entry or entry.request then return end
	local lines = {}
	if Name() == "side" and entry.note then lines[1] = L["Note"] .. ": " .. entry.note end
	if Name() ~= "profile" and entry.words then lines[#lines + 1] = entry.words end
	if Name() ~= "profile" and entry.drop then lines[#lines + 1] = L["Right click: remove this friend"] end
	if #lines == 0 then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(Called(entry))
	for _, line in ipairs(lines) do GameTooltip:AddLine(line, Style.Color("soft")) end
	GameTooltip:Show()
end

local function Row(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.pane.sheet)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.dot = UI.Shape(row, "ARTWORK", "dot")
	row.dot:SetSize(7, 7)
	row.texts, row.buttons = {}, {}
	for _, key in ipairs({ "name", "level", "rank", "zone", "note" }) do
		row.texts[key] = UI.Text(row, key == "name" and "body" or "note")
		row.texts[key]:SetWordWrap(false)
	end
	function row.Leave()
		if row:IsMouseOver() then return end
		GameTooltip:Hide()
		Hover(row, false)
	end
	row:SetScript("OnEnter", function()
		Hover(row, true)
		Tip(row)
	end)
	row:SetScript("OnLeave", row.Leave)
	row:SetScript("OnClick", function(_, button)
		if row.fold then
			local db = M.DB()
			db[row.fold] = not db[row.fold]
			return M.DrawPeople()
		end
		local entry = row.entry
		if not entry or entry.request then return end
		if button == "RightButton" then
			if entry.drop then sure = entry.key end
		elseif Name() == "profile" then
			chosen = entry.key
		end
		sure = button == "RightButton" and sure or nil
		M.DrawPeople()
	end)
	rows[i] = row
	return row
end

local function Head(row, item, width)
	row.entry, row.fold = nil, item.fold
	row.dot:Hide()
	for key, text in pairs(row.texts) do text:SetShown(key == "name" or key == "level") end
	local name, count = row.texts.name, row.texts.level
	Style.Font(name, "note")
	name:SetTextColor(Style.Color("muted"))
	count:SetTextColor(Style.Color("muted"))
	name:SetText(item.name)
	count:SetText(item.fold and (item.open and item.count .. "  –" or item.count .. "  +") or item.count)
	name:ClearAllPoints()
	name:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 6, 4)
	name:SetWidth(width - 80)
	count:ClearAllPoints()
	count:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -8, 4)
	count:SetWidth(60)
	count:SetJustifyH("RIGHT")
end

local function Person(row, entry, width)
	row.entry, row.fold = entry, nil
	local texts, off, low = row.texts, entry.last ~= nil or entry.state == 4, Name() == "side"
	row.low = low
	row.dot:SetShown(not entry.ignored)
	UI.Paint(row.dot, M.PEOPLE_COLORS[entry.state] or "muted", entry.state == 4 and 0.5 or 1)
	row.dot:ClearAllPoints()
	row.dot:SetPoint("LEFT", row, "LEFT", 6, 0)
	Style.Font(texts.name, "body")
	texts.name:SetTextColor(Style.Color("ink"))
	texts.name:SetText(Called(entry))
	texts.level:SetText(entry.level and entry.level > 0 and entry.level or "")
	texts.rank:SetText(entry.rank or "")
	texts.zone:SetText(entry.zone or entry.last or "")
	texts.note:SetText(entry.note or "")
	for key, color in pairs({ level = "soft", rank = "muted", zone = off and "muted" or "soft", note = "muted" }) do texts[key]:SetTextColor(Style.Color(color)) end
	row:SetAlpha(off and 0.7 or 1)
	if low then
		for _, key in ipairs({ "rank", "note" }) do texts[key]:Hide() end
		if entry.rank then texts.zone:SetText((entry.zone or entry.last) and entry.rank .. ", " .. (entry.zone or entry.last) or entry.rank) end
		for key, y in pairs({ name = -3, zone = -21 }) do
			texts[key]:Show()
			texts[key]:ClearAllPoints()
			texts[key]:SetPoint("TOPLEFT", row, "TOPLEFT", 22, y)
			texts[key]:SetWidth(width - (entry.request and 170 or 62))
		end
		texts.level:Show()
		texts.level:ClearAllPoints()
		texts.level:SetPoint("RIGHT", row, "RIGHT", -8, 0)
		texts.level:SetWidth(30)
		texts.level:SetJustifyH("RIGHT")
		return
	end
	local columns, wide = COLUMNS[Tab()], width - 22
	for _, text in pairs(texts) do text:Hide() end
	for i, own in ipairs(columns) do
		local text, after = texts[own[1]], columns[i + 1]
		text:Show()
		text:ClearAllPoints()
		text:SetPoint("LEFT", row, "LEFT", 22 + own[3] * wide, 0)
		text:SetWidth(((after and after[3] or 1) - own[3]) * wide - 8)
		text:SetJustifyH("LEFT")
	end
end

-- Only the rows in sight are made and filled: a guild may have a thousand members.
local function Paint()
	local from = window.pane:GetVerticalScroll()
	local width, n = window.pane:GetWidth(), 0
	for _, item in ipairs(items) do
		if item.y + item.height > from and item.y < from + room then
			n = n + 1
			local row = Row(n)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window.pane.sheet, "TOPLEFT", 0, -item.y)
			row:SetSize(width, item.height - 2)
			row:SetAlpha(1)
			row.low = false
			if item.entry then Person(row, item.entry, width) else Head(row, item, width) end
			row:Show()
			Hover(row, row:IsMouseOver() and true or false)
		end
	end
	for i = n + 1, #rows do
		rows[i].entry = nil
		rows[i]:Hide()
	end
end

local function Fill()
	local look, db, y = LOOKS[Name()], M.DB(), 0
	items = {}
	for _, part in ipairs(M.PeopleParts(Tab(), words, by, down)) do
		local open = not part.fold or words ~= nil or db[part.fold]
		items[#items + 1] = { name = part.name, count = part.count, fold = part.fold, open = open, y = y, height = 28 }
		y = y + 28
		if open then
			for _, entry in ipairs(part.entries) do
				items[#items + 1] = { entry = entry, y = y, height = look.row }
				y = y + look.row
			end
		end
	end
	return y
end

local function Chosen()
	for _, item in ipairs(items) do if item.entry and item.entry.key == chosen then return item.entry end end
end

-- ---- the words about one of them -----------------------------------------------------------------------------------------------------------
local function DrawAbout(entry)
	local y = 14
	local width = LOOKS.profile.about - 32
	local n = 0
	local function Write(size, color, text, gap)
		if not text then return end
		n = n + 1
		about.texts[n] = about.texts[n] or UI.Text(about, "note")
		local own = about.texts[n]
		Style.Font(own, size)
		own:SetTextColor(Style.Color(color))
		own:SetWidth(width)
		own:SetJustifyH("LEFT")
		own:SetText(text)
		y = y + (gap or 0)
		own:SetPoint("TOPLEFT", about, "TOPLEFT", 16, -y)
		own:Show()
		y = y + own:GetStringHeight()
	end
	local function Titled(title, text)
		if not text then return end
		Write("note", "muted", title, 12)
		Write("body", "soft", text, 1)
	end
	if entry then
		Write("title", "ink", Called(entry))
		local facts = {}
		if entry.level and entry.level > 0 then facts[1] = L["Level %d"]:format(entry.level) end
		facts[#facts + 1] = M.ClassWord(entry.class)
		facts[#facts + 1] = entry.rank
		if #facts > 0 then Write("note", "muted", table.concat(facts, ", "), 3) end
		if not entry.ignored then
			local where = entry.zone or entry.last
			Write("body", M.PEOPLE_COLORS[entry.state], M.StateWord(entry.state) .. (where and ", " .. where or ""), 8)
		end
		if entry.words then Write("body", "soft", entry.words, 8) end
		Titled(L["Note"], entry.note)
		Titled(L["Officer's note"], entry.officer)
	else
		Write("body", "muted", L["Click a name to see more."])
	end
	y = y + 14
	local x = 16
	local function Place(button, on, word)
		button:SetShown(on and true or false)
		if not on then return end
		if word then button.Word(word) end
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", about, "TOPLEFT", x, -y)
		x = x + button:GetWidth() + 6
	end
	Place(about.tell, entry and entry.tell)
	Place(about.invite, entry and entry.invite)
	Place(about.free, entry and entry.ignored)
	Place(about.drop, entry and entry.drop, entry and sure == entry.key and L["Really remove"] or L["Remove"])
	y = y + (x > 16 and 26 or 0)
	if Tab() == "guild" then
		if entry then y = y + 8 end
		Titled(L["Message of the day"], M.GuildSays())
		local news = M.GuildNews()
		if #news > 0 then
			Write("note", "muted", L["News"], 12)
			for _, line in ipairs(news) do Write("note", "soft", line, 3) end
		end
	end
	for i = n + 1, #about.texts do about.texts[i]:Hide() end
end

-- ---- drawing --------------------------------------------------------------------------------------------------------------------------------
local function DrawTabs()
	local x, list = PAD - 7, Name() == "side" and SIDE_TABS or TABS
	for i, chip in ipairs(window.tabs) do
		local own = list[i]
		chip:SetShown(own ~= nil)
		if own then
			chip.key = own[1]
			chip.Set(L[own[2]], own[1] == Tab())
			chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -42)
			x = x + chip:GetWidth() + 2
		end
	end
end

local function DrawTitles(at, width)
	local columns = at and COLUMNS[Tab()] or {}
	for i, chip in ipairs(window.titles) do
		local own = columns[i]
		chip:SetShown(own ~= nil)
		if own then
			chip.key = own[1]
			chip.text:SetText(L[own[2]])
			chip.text:SetTextColor(Style.Color(own[1] == by and "ink" or "muted"))
			chip:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 22 + own[3] * (width - 22), -at)
			chip:SetSize(chip.text:GetStringWidth() + 6, TITLES)
		end
	end
end

local function DrawFoot(side)
	local now = Tab()
	local add = now ~= "guild" and now ~= "who"
	window.add:SetShown(add)
	window.plus:SetShown(add)
	window.find:SetShown(now == "who")
	window.add.hint:SetText(now == "ignored" and L["Name"] or L["Name or BattleTag"])
	window.plus.Word(now == "ignored" and L["Ignore"] or L["Add friend"])
	window.game:ClearAllPoints()
	window.game:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, side and 44 or 12)
	window.search.hint:SetText(now == "who" and L["Name, zone or level"] or L["Search"])
end

function M.DrawPeople()
	if not window or not window:IsShown() then return end
	local look, name, now = LOOKS[Name()], Name(), Tab()
	local side = name == "side"
	local guild = now == "guild" and GetGuildInfo("player")
	window.name:SetText(side and L["Contacts"] or guild or L["Friends and guild"])
	DrawTabs()
	DrawFoot(side)
	window.search:ClearAllPoints()
	local head = M.HEAD + 4
	if side then
		window.search:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -head)
		window.search:SetWidth(look.width - 2 * PAD)
		head = head + 32
	else
		window.search:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -40)
		window.search:SetWidth(190)
	end
	local width = look.width - 2 * PAD - (look.about and look.about + 14 or 0)
	local text = name == "tabs" and now == "guild" and M.GuildSays()
	says:SetShown(text and true or false)
	if text then
		says.text:SetText(text)
		says:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -head)
		says:SetSize(width, SAYS)
		head = head + SAYS + 8
	end
	DrawTitles(not side and now ~= "ignored" and head, width)
	if not side and now ~= "ignored" then head = head + TITLES end
	local foot = look.foot or FOOT
	local whole = M.HEAD + 4 + (look.body or 0) + FOOT
	whole = window.Lay(look.width, whole)
	room = whole - head - foot
	local high = Fill()
	window.pane.Place(PAD, head, width, room, high)
	Paint()
	local on, all = M.PeopleOnline(now)
	window.count:SetShown(now == "friends" or now == "guild")
	window.count:SetText(L["%d of %d online"]:format(on, all))
	window.none:SetShown(#items == 0)
	if #items == 0 then
		window.none:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 6, -head - 10)
		window.none:SetWidth(width - 12)
		window.none:SetText(words and L["Nobody fits."] or now == "who" and L["Type a name, a zone or a level and press Enter. With nothing typed you see who is here."]
			or now == "guild" and not IsInGuild() and L["You are in no guild."] or L["Nobody here yet."])
	end
	about:SetShown(look.about ~= nil)
	if look.about then
		about:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -M.HEAD - 4)
		about:SetSize(look.about, look.body)
		DrawAbout(Chosen())
	end
end

function M.FreshPeople()
	if not window:IsShown() then return end
	M.ReadPeople()
	M.DrawPeople()
end

function M.PeopleTab(key)
	if key == tab then return end
	if tab == "who" then M.StopFinding() end
	tab, words, sure = key, nil, nil
	by, down = "name", false
	window.search:SetText("")
	window.add:SetText("")
	window.pane.To(0)
	M.DrawPeople()
end

-- ---- open and closed --------------------------------------------------------------------------------------------------------------------------
local function LetGo()
	if not InCombatLockdown() then opener:Hide() end
end

-- The guild's window of the game is opened by a secure button over ours, so that the game does it itself.
local function CreateOpener()
	opener = CreateFrame("Button", "KaelUI_GuildOpener", UIParent, "SecureActionButtonTemplate")
	opener:Hide()
	opener:SetFrameStrata("DIALOG")
	opener:RegisterForClicks("AnyUp")
	opener:SetAttribute("useOnKeyDown", false)
	opener:SetAttribute("type", "click")
	opener:SetAttribute("clickbutton", GuildMicroButton)
	opener:SetScript("PreClick", function() wanted = true end)
	opener:SetScript("PostClick", function()
		wanted = false
		LetGo()
	end)
	opener:SetScript("OnLeave", LetGo)
	opener:SetScript("OnEvent", LetGo) -- (this comes just before the fight locks it)
	opener:RegisterEvent("PLAYER_REGEN_DISABLED")
	M.opener = opener
end

local function GuildOpen() return CommunitiesFrame and CommunitiesFrame:IsShown() or false end

local function OverGame()
	if Tab() ~= "guild" or GuildOpen() or InCombatLockdown() then return end
	local button = window.game
	opener:SetScale(window:GetScale())
	opener:ClearAllPoints()
	opener:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", button:GetLeft(), button:GetBottom())
	opener:SetSize(button:GetWidth(), button:GetHeight())
	opener:Show()
end

local function ShowGame()
	if Tab() == "guild" and not GuildOpen() then return K:Print(L["Not in combat."]) end -- (else the secure button lies over it)
	if Tab() ~= "guild" and not FriendsFrame:IsShown() then
		if InCombatLockdown() then return K:Print(L["Not in combat."]) end
		wanted = true
		ToggleFriendsFrame(FRIEND_TAB_FRIENDS)
		wanted = false
		return
	end
	flipped = true
	M.FollowPeople()
end

-- Raid and "quick join" are pages of the friends' window we leave to the game; without a guild so is the search for one.
function M.FollowPeople()
	if not FriendsFrame then return end
	local friends, guild = FriendsFrame:IsShown(), GuildOpen()
	if not friends and not guild then flipped, window.closed = false, false end
	local ours = M.DB().people ~= "game" and not flipped
	local plain = PanelTemplates_GetSelectedTab(FriendsFrame) == FRIEND_TAB_FRIENDS
	local member = IsInGuild()
	UI.Unseen(FriendsFrame, ours and plain)
	if CommunitiesFrame then UI.Unseen(CommunitiesFrame, ours and member) end
	window:SetShown(ours and not window.closed and (friends and plain or guild and member) and true or false)
	M.DrawPeople()
end

local function CloseGame(but)
	for _, frame in ipairs({ FriendsFrame, CommunitiesFrame }) do
		if frame ~= but and frame:IsShown() then HideUIPanel(frame) end
	end
end

local function Close()
	if InCombatLockdown() then -- (the game's windows may not be closed by us now; after the fight they are)
		window.closed = true
		return window:Hide()
	end
	CloseGame()
end

local function Opened(frame, key)
	flipped, window.closed = wanted, false
	C_Timer.After(0, function() if not InCombatLockdown() and frame:IsShown() then K.Safe(CloseGame, frame) end end) -- (never both)
	if not flipped then
		M.PeopleTab(key)
		K.Safe(M.AskPeople)
		K.Safe(M.ReadPeople)
	end
	K.Safe(M.FollowPeople)
end

-- ---- made once ------------------------------------------------------------------------------------------------------------------------------------
local function CreateAbout()
	about = CreateFrame("Frame", nil, window)
	about.texts = {}
	local back = UI.Shape(about, "BACKGROUND", "button")
	back:SetAllPoints(about)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.05) end)
	local function Button(word, act, strong) return UI.SmallButton(about, word, function() local entry = Chosen(); if entry then act(entry) end end, strong) end
	about.tell = Button(L["Whisper"], function(entry) Act(entry.tell) end, true)
	about.invite = Button(L["Invite"], function(entry) Act(entry.invite) end)
	about.free = Button(L["No longer ignore"], function(entry) Act(entry.no) end)
	about.drop = Button(L["Remove"], Drop)
	window.about = about

	says = CreateFrame("Frame", nil, window)
	local ground = UI.Shape(says, "BACKGROUND", "button")
	ground:SetAllPoints(says)
	UI.OnStyle(function() UI.Paint(ground, "ink", 0.05) end)
	says.name = UI.Text(says, "note", "muted")
	says.name:SetPoint("TOPLEFT", says, "TOPLEFT", 12, -5)
	says.name:SetText(L["Message of the day"])
	says.text = UI.Text(says, "body", "ink")
	says.text:SetPoint("TOPLEFT", says, "TOPLEFT", 12, -24)
	says.text:SetPoint("RIGHT", says, "RIGHT", -12, 0)
	says.text:SetWordWrap(false)
	window.says = says
end

local function CreatePeople()
	window = M.Window("people", function() return Name() == "side" and "side" or "card" end, function() M.DrawPeople() end, function() Close() end)
	M.people = window
	window.count = UI.Text(window.head, "note", "muted")
	window.count:SetPoint("TOPRIGHT", window.head, "TOPRIGHT", -PAD - 26, -14)
	window.pane = M.Pane(window, function()
		GameTooltip:Hide()
		Paint()
	end)
	window.none = UI.Text(window, "body", "muted")
	window.none:SetJustifyH("LEFT")
	window.tabs, window.titles = {}, {}
	for i = 1, #TABS do window.tabs[i] = UI.Chip(window, "", function(chip) M.PeopleTab(chip.key == "all" and "friends" or chip.key) end) end
	for i = 1, 5 do
		local chip = CreateFrame("Button", nil, window)
		chip.text = UI.Text(chip, "note", "muted")
		chip.text:SetPoint("LEFT", chip, "LEFT", 0, 0)
		chip:SetScript("OnClick", function()
			if chip.key == "note" then return end
			if by == chip.key then down = not down else by, down = chip.key, chip.key == "level" end
			M.DrawPeople()
		end)
		window.titles[i] = chip
	end
	local function Seek() if Tab() == "who" then M.FindPlayers(window.search:GetText()) end end
	window.search = UI.Field(window, L["Search"], function(text)
		if Tab() == "who" then return end
		words = text ~= "" and text:lower() or nil
		window.pane.To(0)
		M.DrawPeople()
	end, Seek)
	window.search:SetHeight(26)
	window.find = UI.SmallButton(window, L["Find players"], Seek, true)
	window.find:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	local function Add()
		local name = window.add:GetText()
		window.add:SetText("")
		window.add:ClearFocus()
		Act(function() M.AddPerson(name, Tab() == "ignored") end)
	end
	window.add = UI.Field(window, L["Name or BattleTag"], nil, Add)
	window.add:SetSize(180, 26)
	window.add:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.plus = UI.SmallButton(window, L["Add friend"], Add, true)
	window.plus:SetPoint("LEFT", window.add, "RIGHT", 6, 0)
	window.game = UI.SmallButton(window, L["The game's window"], ShowGame)
	window.game:HookScript("OnEnter", OverGame)
	CreateAbout()
	CreateOpener()
	window.rows = rows
	window:HookScript("OnHide", function()
		M.StopFinding()
		sure = nil
		GameTooltip:Hide()
		LetGo()
	end)
end

function M.StartPeople()
	CreatePeople()
	if not FriendsFrame then return end
	local function Follow() K.Safe(M.FollowPeople) end
	FriendsFrame:HookScript("OnShow", function() K.Safe(Opened, FriendsFrame, "friends") end)
	FriendsFrame:HookScript("OnHide", Follow)
	hooksecurefunc("FriendsFrame_Update", function() if FriendsFrame:IsShown() and not window.closed then Follow() end end) -- (another of its pages)
	local known = false
	local function Know() -- (the game loads the guild's window when it is first opened)
		if known or not CommunitiesFrame then return end
		known = true
		CommunitiesFrame:HookScript("OnShow", function() K.Safe(Opened, CommunitiesFrame, "guild") end)
		CommunitiesFrame:HookScript("OnHide", Follow)
		if CommunitiesFrame:IsShown() then K.Safe(Opened, CommunitiesFrame, "guild") end
	end
	Know()
	local waiting = false
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED", "BN_FRIEND_LIST_SIZE_CHANGED", "BN_FRIEND_INVITE_ADDED", "BN_FRIEND_INVITE_REMOVED",
		"BN_FRIEND_INVITE_LIST_INITIALIZED", "GUILD_ROSTER_UPDATE", "CLUB_MEMBER_UPDATED", "CLUB_MEMBER_PRESENCE_UPDATED", "CLUB_MEMBERS_UPDATED", "CLUB_MEMBER_ADDED",
		"CLUB_MEMBER_REMOVED", "GUILD_MOTD", "GUILD_NEWS_UPDATE", "IGNORELIST_UPDATE", "WHO_LIST_UPDATE", "PLAYER_GUILD_UPDATE", "PLAYER_REGEN_ENABLED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, text)
		if event == "ADDON_LOADED" then return Know() end
		if event == "GUILD_MOTD" and not issecretvalue(text) then K.Safe(M.GuildSays, text) end
		if event == "PLAYER_REGEN_ENABLED" and window.closed then
			window.closed = false
			return K.Safe(CloseGame)
		end
		if not window:IsShown() then return end
		if event == "WHO_LIST_UPDATE" then K.Safe(M.PlayersFound) end
		if waiting then return end
		waiting = true
		C_Timer.After(0.2, function()
			waiting = false
			K.Safe(M.FreshPeople)
		end)
	end)
end
