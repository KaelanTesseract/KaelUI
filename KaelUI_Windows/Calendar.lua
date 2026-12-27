-- The calendar: the month on the left, beside it the chosen day, an event of it, or the sheet on which one is written.
-- The game counts days as "months from the one shown, day of the month"; so do we.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, SIDE, TOP, FOOT = M.PAD, 1040, 292, 74, 48
local WIDE, HIGH, NAMES = 100, 84, 22 -- a day; the line with the weekdays
local LINES = 3 -- events that fit on a day
local RIGHT = PAD + 7 * WIDE + 16
local COLORS = { HOLIDAY = "neutral", RAID_LOCKOUT = "xp", RAID_RESET = "xp", PLAYER = "mana", GUILD_EVENT = "rep", GUILD_ANNOUNCEMENT = "rep", COMMUNITY_EVENT = "rep", SYSTEM = "soft" }
local OWN = { PLAYER = true, GUILD_EVENT = true, GUILD_ANNOUNCEMENT = true, COMMUNITY_EVENT = true }
local KINDS = { { "Raid", "CALENDAR_TYPE_RAID" }, { "Dungeon", "CALENDAR_TYPE_DUNGEON" }, { "PvP", "CALENDAR_TYPE_PVP" }, { "Meeting", "CALENDAR_TYPE_MEETING" }, { "Other", "CALENDAR_TYPE_OTHER" } }
local FILTERS = { { "calendarShowHolidays", "CALENDAR_FILTER_HOLIDAYS" }, { "calendarShowDarkmoon", "CALENDAR_FILTER_DARKMOON" }, { "calendarShowLockouts", "CALENDAR_FILTER_RAID_LOCKOUTS" },
	{ "calendarShowWeeklyHolidays", "CALENDAR_FILTER_WEEKLY_HOLIDAYS" }, { "calendarShowBattlegrounds", "CALENDAR_FILTER_BATTLEGROUND" } }

local window, menu, side
local flipped = false
local day = 1 -- the chosen one, of the month shown
local page = "day" -- day, info (a holiday or a raid), event (someone's), sheet (one's own), place (where to)
local shown -- which event of the day the page is about
local draft -- the sheet: { new, kind, hour, minute, type, place, locked, auto }
local sure, filling = false, false
local days, names = {}, {}

-- ---- reading ------------------------------------------------------------------------------------------------------------------
local function Month(offset) return C_Calendar.GetMonthInfo(offset or 0) end
local function Now() return C_DateAndTime.GetCurrentCalendarTime() end
local function Order(year, month, number) return year * 10000 + month * 100 + number end
local function Clock(time) return GameTime_GetFormattedTime(time.hour, time.minute, true) end
local function FirstOfWeek() return GetCurrentRegion() == 3 and 2 or CALENDAR_FIRST_WEEKDAY or 1 end

local function Full(number)
	local month = Month()
	local weekday = (month.firstWeekday + number - 2) % 7 + 1
	return FULLDATE:format(CALENDAR_WEEKDAY_NAMES[weekday], CALENDAR_FULLDATE_MONTH_NAMES[month.month], number, month.year)
end

local function Past(number)
	local month, now = Month(), Now()
	return Order(month.year, month.month, number) < Order(now.year, now.month, now.monthDay)
end

-- One event of a day, or nil (in some fights the game keeps them secret).
local function Read(offset, number, index)
	local event = C_Calendar.GetDayEvent(offset, number, index)
	if not event or issecretvalue(event) or issecretvalue(event.title) or issecretvalue(event.calendarType) then return end
	local title = event.isCustomTitle and event.title or _G[event.title] or event.title
	if event.difficultyName and event.difficultyName ~= "" then title = title .. " (" .. event.difficultyName .. ")" end
	local time = event.sequenceType == "END" and event.endTime or event.startTime
	local kind = event.calendarType
	return {
		index = index, kind = kind, time = time, icon = event.iconTexture, status = event.inviteStatus, by = event.invitedBy, mod = event.modStatus, signup = event.inviteType == Enum.CalendarInviteType.Signup,
		title = kind == "RAID_LOCKOUT" and CALENDAR_EVENTNAME_FORMAT_RAID_LOCKOUT:format(title) or kind == "RAID_RESET" and CALENDAR_EVENTNAME_FORMAT_RAID_RESET:format(title) or title,
		going = event.sequenceType == "ONGOING", last = event.sequenceType == "END", quiet = event.sequenceType == "END" and event.dontDisplayEnd, timed = OWN[kind],
	}
end

local function Events(offset, number)
	local list = {}
	for i = 1, C_Calendar.GetNumDayEvents(offset, number) do list[#list + 1] = Read(offset, number, i) end
	return list
end

local STATUS = { Invited = "CALENDAR_STATUS_INVITED", Available = "CALENDAR_STATUS_ACCEPTED", Declined = "CALENDAR_STATUS_DECLINED", Confirmed = "CALENDAR_STATUS_CONFIRMED", Out = "CALENDAR_STATUS_OUT",
	Standby = "CALENDAR_STATUS_STANDBY", Signedup = "CALENDAR_STATUS_SIGNEDUP", NotSignedup = "CALENDAR_STATUS_NOT_SIGNEDUP", Tentative = "CALENDAR_STATUS_TENTATIVE" }
local function Status(status)
	local own = Enum.CalendarStatus
	for name, word in pairs(STATUS) do
		if own[name] == status then
			local good = name == "Available" or name == "Confirmed" or name == "Signedup"
			return _G[word], good and "rep" or (name == "Declined" or name == "Out") and "bad" or name == "Tentative" and "neutral" or "muted"
		end
	end
	return "", "muted"
end

-- ---- going about --------------------------------------------------------------------------------------------------------------
local function Leave() -- the event that is open, if one is
	if page == "event" or page == "sheet" or page == "place" then C_Calendar.CloseEvent() end
	page, shown, draft, sure = "day", nil, nil, false
	side.To(0)
end

local function Go(offset, number)
	Leave()
	if offset ~= 0 then C_Calendar.SetMonth(offset) end
	day = math.min(number, Month().numDays)
	M.DrawCalendar()
end

local function Today()
	Leave()
	local now = Now()
	C_Calendar.SetAbsMonth(now.month, now.year)
	day = now.monthDay
	M.DrawCalendar()
end

local function Edge(offset) -- whether there is a month before or after
	local month, last = Month(), offset < 0 and C_Calendar.GetMinDate() or C_Calendar.GetMaxCreateDate()
	local own, its = Order(month.year, month.month, 0), Order(last.year, last.month, 0)
	if offset < 0 then return own > its end
	return own < its
end

local function Waiting() -- the first day somebody waits for an answer
	Today()
	for offset = 0, 12 do
		for number = 1, Month(offset).numDays do
			local index = C_Calendar.GetFirstPendingInvite(offset, number)
			if index then
				Go(offset, number)
				return C_Calendar.OpenEvent(0, number, index)
			end
		end
	end
end

local function Open(event)
	Leave()
	shown = event
	if OWN[event.kind] then
		C_Calendar.OpenEvent(0, day, event.index) -- (it comes with CALENDAR_OPEN_EVENT)
	else
		page = "info"
	end
	M.DrawCalendar()
end

-- ---- writing one --------------------------------------------------------------------------------------------------------------
local function Fill(title, text)
	filling = true
	window.title:SetText(title)
	window.body:SetText(text)
	filling = false
end

local function New(kind)
	Leave()
	C_Calendar[kind == "PLAYER" and "CreatePlayerEvent" or kind == "GUILD_EVENT" and "CreateGuildSignUpEvent" or "CreateGuildAnnouncementEvent"]()
	local month = Month()
	draft = { new = true, kind = kind, hour = 20, minute = 0, type = Enum.CalendarEventType.Other }
	C_Calendar.EventSetDate(month.month, day, month.year)
	C_Calendar.EventSetTime(draft.hour, draft.minute)
	C_Calendar.EventSetType(draft.type)
	C_Calendar.EventSetTitle("")
	C_Calendar.EventSetDescription("")
	C_Calendar.EventClearAutoApprove()
	C_Calendar.EventClearLocked()
	page = "sheet"
	Fill("", "")
	M.DrawCalendar()
	window.title:SetFocus()
end

local function Info()
	local info = C_Calendar.GetEventInfo()
	if info and not issecretvalue(info) and info.title and not issecretvalue(info.title) then return info end
end

-- What is open has come, or was changed by somebody.
local function Opened()
	local info = Info()
	if not info or (draft and draft.new) then return end
	if not C_Calendar.EventCanEdit() then
		page, draft = "event", nil
	elseif not draft or not C_Calendar.EventHaveSettingsChanged() then
		local place = page == "place"
		draft = { kind = info.calendarType, hour = info.time.hour, minute = info.time.minute, type = info.eventType, place = info.textureIndex, locked = info.isLocked, auto = info.isAutoApprove }
		page = place and "place" or "sheet"
		Fill(info.title, info.description or "")
	end
end

local function Keep()
	if draft.new then C_Calendar.AddEvent() else C_Calendar.UpdateEvent() end
	M.DrawCalendar()
end

local function Drop() -- one's own event, for everybody
	if not sure then
		sure = true
		return M.DrawCalendar()
	end
	sure = false
	C_Calendar.ContextMenuSelectEvent(0, day, shown.index)
	C_Calendar.ContextMenuEventRemove()
	Leave()
	M.DrawCalendar()
end

local function Places() -- raids or dungeons, with their number
	local list = {}
	for i, own in ipairs(C_Calendar.EventGetTextures(draft.type)) do
		local difficulty = own.difficultyId and own.difficultyId > 0 and GetDifficultyInfo(own.difficultyId)
		list[i] = { index = i, title = own.title, more = difficulty or "", icon = own.iconTexture }
	end
	return list
end

local function HasPlaces(kind) return kind == Enum.CalendarEventType.Raid or kind == Enum.CalendarEventType.Dungeon end

-- ---- the side: things one below the other -------------------------------------------------------------------------------------
local pools, used, down = { text = {}, row = {}, chip = {}, button = {} }, {}, 0
local INNER = SIDE - 14

local function Take(kind, make)
	local n = (used[kind] or 0) + 1
	used[kind] = n
	pools[kind][n] = pools[kind][n] or make()
	pools[kind][n]:Show()
	return pools[kind][n]
end

local function At(thing, x)
	thing:ClearAllPoints()
	thing:SetPoint("TOPLEFT", side.sheet, "TOPLEFT", x or 0, -down)
end

local function Say(words, size, color, gap)
	if not words or words == "" then return end
	local text = Take("text", function() return UI.Text(side.sheet, "body") end)
	Style.ApplyFont(text, size or "body")
	text:SetTextColor(Style.Color(color or "ink"))
	text:SetWidth(INNER)
	text:SetText(words)
	At(text)
	down = down + math.ceil(text:GetStringHeight()) + (gap or 6)
end

local function NewRow()
	local row = CreateFrame("Button", nil, side.sheet)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.mark = row:CreateTexture(nil, "ARTWORK")
	row.mark:SetColorTexture(1, 1, 1, 1)
	row.mark:SetPoint("LEFT", row, "LEFT", 7, 0)
	row.right = UI.Text(row, "note")
	row.right:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 17, 0)
	row.name:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
	row.name:SetWordWrap(false)
	function row.Draw() UI.Paint(row.back, "ink", row.on and 0.12 or row.hover and row.pick and 0.1 or 0.04) end
	row:SetScript("OnEnter", function() row.hover = true; row.Draw() end)
	row:SetScript("OnLeave", function() row.hover = false; row.Draw() end)
	row:SetScript("OnClick", function() if row.pick then row.pick(row) end end)
	return row
end

-- A line: a coloured mark, a name, a word at the right.
local function Row(name, right, color, pick, on)
	local row = Take("row", NewRow)
	row.pick, row.on = pick, on
	row:SetSize(INNER, 28)
	row.mark:SetSize(3, 14)
	row.mark:SetVertexColor(Style.Color(color))
	row.name:SetText(name)
	row.name:SetTextColor(Style.Color("ink"))
	row.right:SetText(right or "")
	row.right:SetTextColor(Style.Color("muted"))
	row.Draw()
	At(row)
	down = down + 31
	return row
end

-- Chips beside each other, in as many lines as they need: { word, on, click }
local function Chips(list)
	local x = 0
	for _, own in ipairs(list) do
		local chip = Take("chip", function() return UI.Chip(side.sheet, "", function(chip) chip.pick(chip) end) end)
		chip.pick = own[3]
		chip.Set(own[1], own[2])
		if x > 0 and x + chip:GetWidth() > INNER then x, down = 0, down + 27 end
		At(chip, x)
		x = x + chip:GetWidth() + 4
	end
	down = down + 33
end

-- Buttons, the same way: { word, click, usable, strong }
local function Buttons(list)
	local x = 0
	for _, own in ipairs(list) do
		local kind = own[4] and "strong" or "button"
		pools[kind] = pools[kind] or {}
		local button = Take(kind, function() return UI.SmallButton(side.sheet, "", function(button) button.pick(button) end, own[4]) end)
		button.pick = own[2]
		button.Word(own[1])
		button.SetUsable(own[3] ~= false)
		if x > 0 and x + button:GetWidth() > INNER then x, down = 0, down + 32 end
		At(button, x)
		x = x + button:GetWidth() + 6
	end
	down = down + 38
end

local function Box(box, height)
	box.wanted = true
	box:Show()
	box:SetWidth(INNER)
	At(box)
	down = down + height + 8
end

-- ---- the pages ----------------------------------------------------------------------------------------------------------------
local function CanWrite() -- not on a day that is over, nor after the last one the game takes
	local month, last = Month(), C_Calendar.GetMaxCreateDate()
	return not Past(day) and Order(month.year, month.month, day) <= Order(last.year, last.month, last.monthDay)
end

local function DrawDay()
	local list = Events(0, day)
	for _, event in ipairs(list) do
		local right = event.timed and Clock(event.time) or event.going and L["goes on"] or event.last and L["ends"] or ""
		Row(event.title, right, COLORS[event.kind] or "soft", function() Open(event) end)
	end
	if #list == 0 then Say(L["Nothing on this day."], "body", "muted", 12) end
	down = down + 6
	if not CanWrite() then return end
	local more = { { L["New event"], function() New("PLAYER") end, true, true } }
	if IsInGuild() then
		more[2] = { L["Guild event"], function() New("GUILD_EVENT") end }
		if CanEditGuildEvent() then more[3] = { L["Guild announcement"], function() New("GUILD_ANNOUNCEMENT") end } end
	end
	if C_Calendar.ContextMenuEventClipboard() then more[#more + 1] = { L["Paste"], function() C_Calendar.ContextMenuEventPaste(0, day) end } end
	Buttons(more)
end

local function When(time) return FULLDATE_NO_YEAR:format(CALENDAR_WEEKDAY_NAMES[time.weekday], CALENDAR_FULLDATE_MONTH_NAMES[time.month], time.monthDay) .. "  " .. Clock(time) end

local function DrawInfo()
	Say(shown.title, "title", COLORS[shown.kind], 10)
	if shown.kind == "HOLIDAY" then
		local info = C_Calendar.GetHolidayInfo(0, day, shown.index)
		if not info then return end
		if info.startTime and info.endTime then
			Say(L["From %s"]:format(When(info.startTime)), "note", "soft", 2)
			Say(L["Until %s"]:format(When(info.endTime)), "note", "soft", 12)
		end
		Say(info.description)
	else
		local info = C_Calendar.GetRaidInfo(0, day, shown.index)
		if not info then return end
		local name = info.name .. (info.difficultyName and info.difficultyName ~= "" and " (" .. info.difficultyName .. ")" or "")
		Say((shown.kind == "RAID_RESET" and CALENDAR_RAID_RESET_DESCRIPTION or CALENDAR_RAID_LOCKOUT_DESCRIPTION):format(name, Clock(info.time)))
	end
end

-- Who is invited. mine: one's own event, there a click changes them.
local function DrawInvites(mine)
	local n = C_Calendar.GetNumInvites()
	if n == 0 then return end
	local list, coming = {}, 0
	for i = 1, n do
		local own = C_Calendar.EventGetInvite(i)
		if own and not issecretvalue(own) and not issecretvalue(own.name) then
			local word, color = Status(own.inviteStatus)
			if color == "rep" then coming = coming + 1 end
			list[#list + 1] = { i, own, word, color }
		end
	end
	Say(L["%d of %d are coming"]:format(coming, n), "note", "muted", 6)
	for _, one in ipairs(list) do
		local i, own, word, color = unpack(one)
		local row = Row((own.name or UNKNOWN) .. (own.modStatus == "CREATOR" and "  *" or own.modStatus == "MODERATOR" and "  +" or ""), word, color, mine and function(row)
			local choice = {}
			for _, option in ipairs(C_Calendar.EventGetStatusOptions(i)) do
				choice[#choice + 1] = { text = _G[option.statusString] or option.statusString, on = option.status == own.inviteStatus, value = function() C_Calendar.EventSetInviteStatus(i, option.status) end }
			end
			if own.modStatus ~= "CREATOR" then
				if draft and draft.kind == "PLAYER" then
					local helps = own.modStatus == "MODERATOR"
					choice[#choice + 1] = { text = helps and CALENDAR_INVITELIST_CLEARMODERATOR or CALENDAR_INVITELIST_SETMODERATOR, value = function() C_Calendar[helps and "EventClearModerator" or "EventSetModerator"](i) end }
				end
				choice[#choice + 1] = { text = REMOVE, value = function() C_Calendar.EventRemoveInvite(i) end }
			end
			if #choice > 0 then menu.Choose(row, choice, function(act) act() M.DrawCalendar() end) end
		end)
		row.right:SetTextColor(Style.Color(color))
		local class = own.classFilename and RAID_CLASS_COLORS[own.classFilename]
		if class then row.name:SetTextColor(class.r, class.g, class.b) end
	end
end

local function Copy()
	C_Calendar.ContextMenuSelectEvent(0, day, shown.index)
	C_Calendar.ContextMenuEventCopy()
	M.DrawCalendar()
end

local function KindWord(kind)
	for _, own in ipairs(KINDS) do if Enum.CalendarEventType[own[1]] == kind then return _G[own[2]] end end
	return ""
end

local function DrawEvent()
	local info = Info()
	if not info then return Say(L["Loading"], "body", "muted") end
	Say(info.title, "title", COLORS[info.calendarType], 6)
	local place = info.textureIndex and HasPlaces(info.eventType) and C_Calendar.EventGetTextures(info.eventType)[info.textureIndex]
	Say(Clock(info.time) .. "   " .. KindWord(info.eventType) .. (place and ": " .. place.title or ""), "note", "soft", 2)
	if info.creator and info.creator ~= "" then Say(L["By %s"]:format(info.creator), "note", "muted", 10) end
	Say(info.description, "body", "ink", 12)
	if info.isLocked then Say(L["Closed: no answers any more."], "note", "warn", 10) end
	if info.calendarType ~= "GUILD_ANNOUNCEMENT" then
		local own, signup = Enum.CalendarStatus, info.inviteType == Enum.CalendarInviteType.Signup
		local status, free = info.inviteStatus, not info.isLocked and not Past(info.time.monthDay)
		local word, color = Status(status)
		Say(L["You: %s"]:format(word), "body", color, 8)
		local list = {}
		if signup and status == own.NotSignedup then
			list = { { L["Sign up"], C_Calendar.EventSignUp, free, true }, { L["Maybe"], C_Calendar.EventTentative, free } }
		elseif not signup and status ~= own.Confirmed and status ~= own.Out and status ~= own.Standby then
			list = { { L["Accept"], C_Calendar.EventAvailable, free and status ~= own.Available, true }, { L["Maybe"], C_Calendar.EventTentative, free and status ~= own.Tentative }, { L["Decline"], C_Calendar.EventDecline, free and status ~= own.Declined } }
		end
		for _, one in ipairs(list) do
			local act = one[2]
			one[2] = function() act() M.DrawCalendar() end
		end
		if not (signup and status == own.NotSignedup) then
			list[#list + 1] = { sure and L["Really?"] or signup and L["Sign off"] or L["Off my calendar"], function()
				if not sure then
					sure = true
					return M.DrawCalendar()
				end
				C_Calendar.RemoveEvent()
				Leave()
				M.DrawCalendar()
			end, free or not signup }
		end
		Buttons(list)
		DrawInvites(false)
	end
end

local function Pick(chip, list, take)
	menu.Choose(chip, list, function(value)
		take(value)
		M.DrawCalendar()
	end)
end

local function DrawSheet()
	Say(draft.kind == "GUILD_EVENT" and L["Guild event"] or draft.kind == "GUILD_ANNOUNCEMENT" and L["Guild announcement"] or draft.kind == "COMMUNITY_EVENT" and L["Community event"] or draft.new and L["New event"] or L["Your event"], "title", COLORS[draft.kind], 8)
	Box(window.title, 32)
	Box(window.paper, 92)
	local function Time() C_Calendar.EventSetTime(draft.hour, draft.minute) end
	Chips({
		{ Clock(draft), true, function(chip)
			local list = {}
			for hour = 0, 23 do list[#list + 1] = { text = Clock({ hour = hour, minute = draft.minute }), value = hour, on = hour == draft.hour } end
			Pick(chip, list, function(hour) draft.hour = hour Time() end)
		end },
		{ (":%02d"):format(draft.minute), true, function(chip)
			local list = {}
			for minute = 0, 55, 5 do list[#list + 1] = { text = (":%02d"):format(minute), value = minute, on = minute == draft.minute } end
			Pick(chip, list, function(minute) draft.minute = minute Time() end)
		end },
		{ KindWord(draft.type), true, function(chip)
			local list = {}
			for _, own in ipairs(KINDS) do
				local value = Enum.CalendarEventType[own[1]]
				list[#list + 1] = { text = _G[own[2]], value = value, on = value == draft.type }
			end
			Pick(chip, list, function(value)
				if value == draft.type then return end
				draft.type, draft.place = value, nil
				C_Calendar.EventSetType(value)
				if HasPlaces(value) and #Places() > 0 then page = "place" side.To(0) end
			end)
		end },
	})
	if HasPlaces(draft.type) then
		local place = draft.place and Places()[draft.place]
		Row(place and place.title or L["Where to?"], place and place.more or "", "xp", function() page = "place" side.To(0) M.DrawCalendar() end)
		down = down + 5
	end
	if draft.kind ~= "GUILD_ANNOUNCEMENT" then
		Chips({
			{ L["Closed"], draft.locked, function() draft.locked = not draft.locked C_Calendar[draft.locked and "EventSetLocked" or "EventClearLocked"]() M.DrawCalendar() end },
			{ L["Confirm by itself"], draft.auto, function() draft.auto = not draft.auto C_Calendar[draft.auto and "EventSetAutoApprove" or "EventClearAutoApprove"]() M.DrawCalendar() end },
		})
	end
	local list = { { draft.new and L["Create event"] or L["Save"], Keep, strtrim(window.title:GetText()) ~= "" and (draft.new and C_Calendar.CanAddEvent() or not draft.new and C_Calendar.EventHaveSettingsChanged() and not C_Calendar.IsActionPending()), true } }
	window.keep = list[1][3]
	if not draft.new and shown then
		list[2] = { L["Copy"], Copy }
		if C_Calendar.ContextMenuEventCanRemove(0, day, shown.index) then list[3] = { sure and L["Really delete?"] or L["Delete"], Drop } end
	end
	Buttons(list)
	if draft.kind == "PLAYER" then
		Box(window.invite, 32)
		if not C_Calendar.CanSendInvite() then Say(L["One moment before the next invitation."], "note", "muted") end
	end
	if draft.kind ~= "GUILD_ANNOUNCEMENT" then DrawInvites(true) end
end

local function DrawPlaces()
	Say(L["Where to?"], "title", "ink", 8)
	for _, own in ipairs(Places()) do
		Row(own.title, own.more, "xp", function()
			draft.place, page = own.index, "sheet"
			C_Calendar.EventSetTextureID(own.index)
			side.To(0)
			M.DrawCalendar()
		end, own.index == draft.place)
	end
end

local PAGES = { day = DrawDay, info = DrawInfo, event = DrawEvent, sheet = DrawSheet, place = DrawPlaces }

local function DrawSide(room)
	used = {}
	down = 0
	for _, box in ipairs(window.boxes) do box.wanted = false end
	PAGES[page]()
	for kind, pool in pairs(pools) do
		for i = (used[kind] or 0) + 1, #pool do pool[i]:Hide() end
	end
	for _, box in ipairs(window.boxes) do if not box.wanted then box:Hide() end end
	side.Place(RIGHT, TOP + 2, SIDE - 8, room, down)
	window.date:SetText(Full(day))
	window.back:SetShown(page ~= "day")
end

-- ---- the month ----------------------------------------------------------------------------------------------------------------
local function NewDay(i)
	local box = CreateFrame("Button", nil, window)
	box:SetSize(WIDE - 4, HIGH - 4)
	box:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + (i - 1) % 7 * WIDE, -(TOP + NAMES + math.floor((i - 1) / 7) * HIGH))
	box.back = UI.Shape(box, "BACKGROUND", "button")
	box.back:SetAllPoints(box)
	box.number = UI.Text(box, "note")
	box.number:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -5)
	box.more = UI.Text(box, "groupTime", "muted")
	box.more:SetPoint("TOPRIGHT", box, "TOPRIGHT", -7, -6)
	box.lines = {}
	for n = 1, LINES do
		local mark = box:CreateTexture(nil, "ARTWORK")
		mark:SetColorTexture(1, 1, 1, 1)
		mark:SetSize(2, 12)
		mark:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -8 - n * 17)
		local text = UI.Text(box, "groupTime")
		text:SetPoint("LEFT", mark, "RIGHT", 5, 0)
		text:SetWidth(WIDE - 24)
		text:SetWordWrap(false)
		box.lines[n] = { mark = mark, text = text }
	end
	function box.Draw() UI.Paint(box.back, box.now and "mana" or "ink", box.now and 0.2 or box.on and 0.16 or box.hover and 0.1 or box.offset == 0 and 0.05 or 0.02) end
	box:SetScript("OnEnter", function()
		box.hover = true
		box.Draw()
		if #box.list == 0 then return end
		GameTooltip:SetOwner(box, "ANCHOR_RIGHT")
		GameTooltip:SetText(tostring(box.day))
		for _, event in ipairs(box.list) do
			local r, g, b = Style.Color(COLORS[event.kind] or "soft")
			GameTooltip:AddDoubleLine(event.title, event.timed and Clock(event.time) or " ", r, g, b, Style.Color("soft"))
		end
		GameTooltip:Show()
	end)
	box:SetScript("OnLeave", function()
		box.hover = false
		box.Draw()
		GameTooltip:Hide()
	end)
	box:SetScript("OnClick", function() Go(box.offset, box.day) end)
	return box
end

local function DrawMonth()
	local month, now, before = Month(), Now(), Month(-1)
	local skip = (month.firstWeekday - FirstOfWeek()) % 7
	for i = 1, 42 do
		days[i] = days[i] or NewDay(i)
		local box, number = days[i], i - skip
		box.offset = number < 1 and -1 or number > month.numDays and 1 or 0
		box.day = number < 1 and before.numDays + number or number > month.numDays and number - month.numDays or number
		box.list = Events(box.offset, box.day)
		box.now = box.offset == 0 and month.year == now.year and month.month == now.month and box.day == now.monthDay
		box.on = box.offset == 0 and box.day == day
		box.number:SetText(box.day)
		box.number:SetTextColor(Style.Color(box.offset ~= 0 and "muted" or C_Calendar.GetFirstPendingInvite(0, box.day) and "warn" or box.on and "ink" or "soft"))
		local n = 0
		for _, event in ipairs(box.list) do
			if not event.going and not event.quiet then
				n = n + 1
				local line = box.lines[n]
				if line then
					line.text:SetText(event.title)
					line.text:SetTextColor(Style.Color(box.offset == 0 and "ink" or "muted"))
					line.mark:SetVertexColor(Style.Color(COLORS[event.kind] or "soft"))
				end
			end
		end
		for own, line in ipairs(box.lines) do
			line.mark:SetShown(own <= n)
			line.text:SetShown(own <= n)
		end
		box.more:SetText(n > LINES and "+" .. n - LINES or "")
		box:SetAlpha(box.offset == 0 and 1 or 0.55)
		box.Draw()
	end
	window.name:SetText(CALENDAR_FULLDATE_MONTH_NAMES[month.month] .. " " .. month.year)
	for i, text in ipairs(names) do text:SetText(CALENDAR_WEEKDAY_NAMES[(i + FirstOfWeek() - 2) % 7 + 1]) end
	window.before.SetUsable(Edge(-1))
	window.after.SetUsable(Edge(1))
	local wait = C_Calendar.GetNumPendingInvites()
	window.wait:SetShown(wait > 0)
	window.wait.Set(L["%d invitations"]:format(wait), true)
end

function M.DrawCalendar()
	if not window or not window:IsShown() then return end
	local height = TOP + NAMES + 6 * HIGH + FOOT
	local whole = window.Lay(WIDTH, height)
	DrawMonth()
	DrawSide(whole - TOP - FOOT)
end

-- ---- following the game's window ----------------------------------------------------------------------------------------------
function M.FollowCalendar()
	local game = CalendarFrame
	if not game then return end
	local open = game:IsShown()
	if not open then flipped, window.closed = false, false end
	local ours = M.DB().calendar ~= "game" and not flipped
	UI.Unseen(game, ours)
	if not (ours and open) or window.closed then return window:Hide() end
	if not window:IsShown() then
		page, shown, draft, sure = "day", nil, nil, false
		window:Show()
		side.To(0)
		day = math.min(Now().monthDay, Month().numDays) -- (the game has just turned to this month)
	end
	M.DrawCalendar()
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		Leave()
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(CalendarFrame)
end

local function Paper(room) -- the description: several lines
	local paper = UI.Scroller(room)
	paper:SetHeight(92)
	local back = UI.Shape(paper, "BACKGROUND", "button")
	back:SetAllPoints(paper)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.07) end)
	local body = CreateFrame("EditBox", nil, paper)
	body:SetMultiLine(true)
	body:SetAutoFocus(false)
	body:SetMaxLetters(255)
	body:SetTextInsets(10, 10, 8, 8)
	body:SetWidth(INNER)
	body:SetHeight(92)
	Style.Font(body, "body")
	paper:SetScrollChild(body)
	paper:EnableMouse(true)
	paper:SetScript("OnMouseDown", function() body:SetFocus() end)
	paper.hint = UI.Text(paper, "body", "muted")
	paper.hint:SetPoint("TOPLEFT", paper, "TOPLEFT", 10, -8)
	paper.hint:SetText(L["Description"])
	body:SetScript("OnEscapePressed", function() body:ClearFocus() end)
	body:SetScript("OnCursorChanged", function(_, _, y, _, height) -- (keeps the written line in sight)
		local top, seen = paper:GetVerticalScroll(), paper:GetHeight()
		if -y < top then paper.To(-y) elseif -y + height + 12 > top + seen then paper.To(-y + height + 12 - seen) end
	end)
	return paper, body
end

local function Create()
	window = M.Window("calendar", function() return M.DB().calendar end, function() M.DrawCalendar() end, Close)
	M.calendar = window
	menu = M.Picker(window)
	window.menu, window.days, window.pools = menu, days, pools
	window.before = UI.SmallButton(window, "<", function() Go(-1, 1) end)
	window.before:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -40)
	window.after = UI.SmallButton(window, ">", function() Go(1, 1) end)
	window.after:SetPoint("LEFT", window.before, "RIGHT", 4, 0)
	window.today = UI.SmallButton(window, L["Today"], Today)
	window.today:SetPoint("LEFT", window.after, "RIGHT", 4, 0)
	window.wait = UI.Chip(window, "", Waiting)
	window.wait:SetPoint("LEFT", window.today, "RIGHT", 10, 0)
	window:SetScript("OnMouseWheel", function(_, delta) if Edge(-delta) then Go(-delta, 1) end end)
	for i = 1, 7 do
		names[i] = UI.Text(window, "groupTime", "muted")
		names[i]:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 8 + (i - 1) * WIDE, -TOP - 3)
	end

	side = M.Pane(window, function() end)
	window.side = side
	window.date = UI.Text(window, "body", "soft")
	window.date:SetPoint("TOPLEFT", window, "TOPLEFT", RIGHT, -45)
	window.back = UI.SmallButton(window, L["Back"], function()
		if page == "place" then page = "sheet" else Leave() end
		M.DrawCalendar()
	end)
	window.back:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -40)

	local function Written(call)
		return function(text)
			if filling or not draft then return end
			C_Calendar[call](strtrim(text) == "" and "" or text)
			local can = strtrim(window.title:GetText()) ~= "" and (draft.new and C_Calendar.CanAddEvent() or not draft.new and C_Calendar.EventHaveSettingsChanged() and not C_Calendar.IsActionPending())
			if can ~= window.keep and page == "sheet" then M.DrawCalendar() end
		end
	end
	window.title = UI.Field(side.sheet, L["Name"], Written("EventSetTitle"))
	window.title:SetMaxLetters(31)
	window.paper, window.body = Paper(side.sheet)
	window.title:SetScript("OnTabPressed", function() window.body:SetFocus() end)
	local Told = Written("EventSetDescription")
	window.body:SetScript("OnTextChanged", function()
		window.paper.hint:SetShown(window.body:GetText() == "")
		Told(window.body:GetText())
	end)
	window.invite = UI.Field(side.sheet, L["Invite: name, then Enter"], nil, function()
		local name = strtrim(window.invite:GetText())
		if name == "" or not C_Calendar.CanSendInvite() then return end
		C_Calendar.EventInvite(name)
		window.invite:SetText("")
		window.invite:SetFocus()
	end)
	window.boxes = { window.title, window.paper, window.invite }
	for _, box in ipairs(window.boxes) do box:Hide() end

	window.filter = UI.SmallButton(window, L["What is shown"], function(button)
		local list = {}
		for i, own in ipairs(FILTERS) do list[i] = { text = _G[own[2]], value = own[1], on = C_CVar.GetCVarBool(own[1]) } end
		menu.Choose(button, list, function(name)
			C_CVar.SetCVar(name, C_CVar.GetCVarBool(name) and "0" or "1")
			Leave()
			M.DrawCalendar()
		end)
	end)
	window.filter:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.game = UI.SmallButton(window, L["The game's window"], function()
		Leave()
		flipped = true
		M.FollowCalendar()
		C_Calendar.OpenCalendar() -- (asks for everything anew, so the game's window draws the month we were in)
	end)
	window.game:SetPoint("LEFT", window.filter, "RIGHT", 6, 0)
	window:HookScript("OnHide", function()
		menu:Hide()
		GameTooltip:Hide()
		for _, box in ipairs({ window.title, window.body, window.invite }) do box:ClearFocus() end
	end)
end

-- ---- what the game tells ------------------------------------------------------------------------------------------------------
local HEARD = {
	CALENDAR_OPEN_EVENT = function() -- (by a click of ours, or a link in the chat)
		local at = C_Calendar.GetEventIndex()
		if not at then return end
		if at.offsetMonths ~= 0 then C_Calendar.SetMonth(at.offsetMonths) end
		day = at.monthDay
		shown = Read(0, day, at.eventIndex)
		if not shown then return end
		sure, draft = false, nil
		if OWN[shown.kind] then
			page = "event"
			Opened()
		else
			page = "info"
		end
		side.To(0)
	end,
	CALENDAR_UPDATE_EVENT = function() if page == "event" or page == "sheet" or page == "place" then Opened() end end,
	CALENDAR_NEW_EVENT = function() if draft and draft.new then Leave() end end, -- (it is made)
	CALENDAR_CLOSE_EVENT = function() if page ~= "info" and not (draft and draft.new) then page, shown, draft, sure = "day", nil, nil, false end end,
	CALENDAR_UPDATE_EVENT_LIST = function() end,
	CALENDAR_UPDATE_INVITE_LIST = function() end,
	CALENDAR_UPDATE_PENDING_INVITES = function() end,
	CALENDAR_ACTION_PENDING = function() end,
	PLAYER_GUILD_UPDATE = function() end,
}

function M.StartCalendar()
	Create()
	local known, soon = false, false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not CalendarFrame then return end
		known = true
		CalendarFrame:HookScript("OnShow", function() K.Safe(M.FollowCalendar) end)
		CalendarFrame:HookScript("OnHide", function() K.Safe(M.FollowCalendar) end)
		if CalendarFrame:IsShown() then K.Safe(M.FollowCalendar) end
	end
	Know()
	local watch = CreateFrame("Frame")
	watch:RegisterEvent("ADDON_LOADED")
	watch:RegisterEvent("PLAYER_REGEN_ENABLED")
	for event in pairs(HEARD) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" then
			if window.closed then
				window.closed = false
				K.Safe(Close)
			end
			return
		end
		if not window:IsShown() then return end
		K.Safe(HEARD[event])
		if soon then return end -- (they come in crowds: drawn once)
		soon = true
		C_Timer.After(0, function()
			soon = false
			K.Safe(M.DrawCalendar)
		end)
	end)
end
