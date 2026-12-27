-- The game's calendar: December 2026 is month 0 of the player's day (the 23rd). G.dates["y-m-d"] = list of events. After character.lua.
return function(G)
	local W = G.W
	Enum.CalendarStatus = { Invited = 0, Available = 1, Declined = 2, Confirmed = 3, Out = 4, Standby = 5, Signedup = 6, NotSignedup = 7, Tentative = 8 }
	Enum.CalendarInviteType = { Normal = 0, Signup = 1 }
	Enum.CalendarEventType = { Raid = 0, Dungeon = 1, PvP = 2, Meeting = 3, Other = 4 }
	for name, word in pairs({ ACCEPTED = "Accepted", CONFIRMED = "Confirmed", DECLINED = "Declined", INVITED = "Invited", NOT_SIGNEDUP = "Not Signed Up", OUT = "Out", SIGNEDUP = "Signed Up", STANDBY = "Standby", TENTATIVE = "Tentative" }) do _G["CALENDAR_STATUS_" .. name] = word end
	for name, word in pairs({ RAID = "Raid", DUNGEON = "Dungeon", PVP = "PvP", MEETING = "Meeting", OTHER = "Other" }) do _G["CALENDAR_TYPE_" .. name] = word end
	for name, word in pairs({ HOLIDAYS = "Holidays", DARKMOON = "Darkmoon Faire", RAID_LOCKOUTS = "Active Raid Lockouts", WEEKLY_HOLIDAYS = "Weekly Holidays", BATTLEGROUND = "Battleground Call to Arms" }) do _G["CALENDAR_FILTER_" .. name] = word end
	CALENDAR_EVENTNAME_FORMAT_RAID_LOCKOUT, CALENDAR_EVENTNAME_FORMAT_RAID_RESET = "%s Unlocks", "%s Resets"
	CALENDAR_RAID_LOCKOUT_DESCRIPTION, CALENDAR_RAID_RESET_DESCRIPTION = "Your %s instance unlocks at %s.", "%s resets at %s."
	CALENDAR_INVITELIST_SETMODERATOR, CALENDAR_INVITELIST_CLEARMODERATOR, REMOVE, UNKNOWN = "Grant Moderator Status", "Remove Moderator Status", "Remove", "Unknown"
	FULLDATE, FULLDATE_NO_YEAR = "%s, %s %d %d", "%s, %s %d"
	CALENDAR_WEEKDAY_NAMES = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
	CALENDAR_FULLDATE_MONTH_NAMES = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
	CALENDAR_FIRST_WEEKDAY = 1
	RAID_CLASS_COLORS = RAID_CLASS_COLORS or { SHAMAN = { r = 0, g = 0.44, b = 0.87 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
	function GetCurrentRegion() return G.region or 3 end
	function GameTime_GetFormattedTime(h, m) return ("%d:%02d"):format(h, m) end
	function IsInGuild() return not G.alone end
	function CanEditGuildEvent() return G.officer or false end
	function GetDifficultyInfo(id) return id == 2 and "Heroic" or "Normal" end
	C_DateAndTime = C_DateAndTime or {}
	C_DateAndTime.GetCurrentCalendarTime = function() return { year = 2026, month = 12, monthDay = 23, weekday = 4, hour = 15, minute = 0 } end
	local LONG = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
	local at = 2026 * 12 + 11 -- the month shown
	G.dates = {}
	local open, own
	local function month(offset) local n = at + offset return math.floor(n / 12), n % 12 + 1 end
	local function list(offset, day)
		local y, m = month(offset)
		return G.dates[("%d-%d-%d"):format(y, m, day)] or {}
	end
	local function weekday(y, m, d) return tonumber(os.date("*t", os.time({ year = y, month = m, day = d, hour = 12 })).wday) end
	G.did = {}
	if not C_CVar then
		local values = {}
		C_CVar = { GetCVarBool = function(name) return values[name] == "1" end, SetCVar = function(name, value) values[name] = value end }
	end
	local function did(name) return function(...) G.did[#G.did + 1] = { name, ... } end end
	local C = {}
	C_Calendar = C
	function G.count(name) local n, last = 0, nil for _, one in ipairs(G.did) do if one[1] == name then n, last = n + 1, one end end return n, last end
	function C.GetMonthInfo(o) local y, m = month(o) local n = LONG[m] if m == 2 and y % 4 == 0 then n = 29 end return { year = y, month = m, numDays = n, firstWeekday = weekday(y, m, 1) } end
	function C.SetMonth(o) at = at + o end
	function C.SetAbsMonth(m, y) at = y * 12 + m - 1 end
	function C.GetMinDate() return { year = 2026, month = 11, monthDay = 1 } end
	function C.GetMaxCreateDate() return { year = 2027, month = 12, monthDay = 23 } end
	function C.OpenCalendar() W.fireEvent("CALENDAR_UPDATE_EVENT_LIST") end
	function C.GetNumDayEvents(o, d) return #list(o, d) end
	function C.GetDayEvent(o, d, i) return list(o, d)[i] end
	function C.GetHolidayInfo(o, d, i) local e = list(o, d)[i] return { name = e.title, description = e.text, startTime = e.startTime, endTime = e.endTime } end
	function C.GetRaidInfo(o, d, i) local e = list(o, d)[i] return { name = e.title, difficultyName = "", time = e.startTime } end
	local function pending(o, d) for i, e in ipairs(list(o, d)) do if e.info and e.info.hasPendingInvite then return i end end end
	C.GetFirstPendingInvite = pending
	function C.GetNumPendingInvites() local n = 0 for _, l in pairs(G.dates) do for _, e in ipairs(l) do if e.info and e.info.hasPendingInvite then n = n + 1 end end end return n end
	function C.OpenEvent(o, d, i)
		open = { offsetMonths = o, monthDay = d, eventIndex = i }
		own = list(o, d)[i]
		W.fireEvent("CALENDAR_OPEN_EVENT", own.calendarType)
		return true
	end
	function C.CloseEvent() local was = own own, open = nil, nil if was then W.fireEvent("CALENDAR_CLOSE_EVENT") end end
	function C.GetEventIndex() return open end
	function C.GetEventInfo() return own and own.info end
	function C.EventCanEdit() return own and own.modStatus == "CREATOR" or false end
	function C.EventHaveSettingsChanged() return own and own.changed or false end
	C.IsActionPending = function() return false end
	C.CanSendInvite = function() return true end
	C.CanAddEvent = function() return own ~= nil and own.info.title ~= "" end
	C.GetNumInvites = function() return own and own.invites and #own.invites or 0 end
	C.EventGetInvite = function(i) return own.invites[i] end
	C.EventGetStatusOptions = function() return { { status = 1, statusString = "CALENDAR_STATUS_ACCEPTED" }, { status = 3, statusString = "CALENDAR_STATUS_CONFIRMED" } } end
	C.EventGetTextures = function(kind) if kind > 1 then return {} end return { { title = "Deadmines", difficultyId = 1, mapId = 1 }, { title = "Shadowfang Keep", difficultyId = 2, mapId = 2 } } end
	local function begin(kind) return function() own = { calendarType = kind, modStatus = "CREATOR", info = { title = "", description = "", calendarType = kind }, invites = { { name = "Kael", inviteStatus = 3, modStatus = "CREATOR", classFilename = "SHAMAN" } } } end end
	C.CreatePlayerEvent, C.CreateGuildSignUpEvent, C.CreateGuildAnnouncementEvent = begin("PLAYER"), begin("GUILD_EVENT"), begin("GUILD_ANNOUNCEMENT")
	local function set(name, ...)
		local keys = { ... }
		C[name] = function(...)
			G.did[#G.did + 1] = { name, ... }
			for i, key in ipairs(keys) do own.info[key] = select(i, ...) end
			own.changed = true
		end
	end
	set("EventSetTitle", "title") set("EventSetDescription", "description") set("EventSetType", "eventType") set("EventSetTextureID", "textureIndex") set("EventSetDate", "month", "day", "year")
	function C.EventSetTime(h, m) own.info.time = { hour = h, minute = m, month = 12, monthDay = 26, weekday = 7, year = 2026 } own.changed = true end
	function C.EventSetLocked() own.info.isLocked, own.changed = true, true end
	function C.EventClearLocked() own.info.isLocked, own.changed = false, true end
	function C.EventSetAutoApprove() own.info.isAutoApprove, own.changed = true, true end
	function C.EventClearAutoApprove() own.info.isAutoApprove, own.changed = false, true end
	function C.EventInvite(name) own.invites[#own.invites + 1] = { name = name, inviteStatus = 0, modStatus = "", classFilename = "MAGE" } W.fireEvent("CALENDAR_UPDATE_INVITE_LIST", true) end
	function C.EventRemoveInvite(i) table.remove(own.invites, i) end
	C.EventSetInviteStatus = function(i, s) own.invites[i].inviteStatus = s end
	C.EventSetModerator, C.EventClearModerator = did("EventSetModerator"), did("EventClearModerator")
	function C.AddEvent()
		local i = own.info
		local key = ("%d-%d-%d"):format(i.year, i.month, i.day)
		G.dates[key] = G.dates[key] or {}
		table.insert(G.dates[key], { title = i.title, isCustomTitle = true, calendarType = own.calendarType, sequenceType = "", modStatus = "CREATOR", inviteStatus = 3, startTime = i.time, info = i, invites = own.invites })
		W.fireEvent("CALENDAR_NEW_EVENT", false)
		W.fireEvent("CALENDAR_UPDATE_EVENT_LIST")
	end
	function C.UpdateEvent() own.changed = false own.title = own.info.title W.fireEvent("CALENDAR_UPDATE_EVENT") end
	local function answer(status) return function() own.info.inviteStatus, own.inviteStatus, own.info.hasPendingInvite = status, status, false W.fireEvent("CALENDAR_UPDATE_EVENT") end end
	C.EventAvailable, C.EventTentative, C.EventDecline, C.EventSignUp = answer(1), answer(8), answer(2), answer(6)
	local picked
	function C.ContextMenuSelectEvent(o, d, i) picked = { list(o, d), i } end
	function C.ContextMenuEventCanRemove(o, d, i) return list(o, d)[i].modStatus == "CREATOR" end
	function C.ContextMenuEventRemove() table.remove(picked[1], picked[2]) end
	function C.ContextMenuEventCopy() G.copied = true end
	function C.ContextMenuEventClipboard() return G.copied or false end
	C.ContextMenuEventPaste = did("Paste")
	function C.RemoveEvent() G.did[#G.did + 1] = { "RemoveEvent" } for _, l in pairs(G.dates) do for i = #l, 1, -1 do if l[i] == own then table.remove(l, i) end end end C.CloseEvent() end
	-- a day's event
	function G.put(date, event)
		G.dates[date] = G.dates[date] or {}
		event.isCustomTitle = event.isCustomTitle ~= false
		event.sequenceType = event.sequenceType or ""
		local y, m, d = date:match("(%d+)-(%d+)-(%d+)")
		event.startTime = event.startTime or { hour = 19, minute = 30, year = tonumber(y), month = tonumber(m), monthDay = tonumber(d), weekday = weekday(y, m, d) }
		event.endTime = event.endTime or event.startTime
		if event.info then
			event.info.title, event.info.calendarType, event.info.time, event.info.inviteStatus = event.title, event.calendarType, event.startTime, event.inviteStatus
			event.info.inviteType, event.info.eventType = event.inviteType or 0, event.info.eventType or 4
		end
		table.insert(G.dates[date], event)
		return event
	end
	function G.openCalendar()
		if not CalendarFrame then
			CalendarFrame = CreateFrame("Frame", "CalendarFrame", UIParent)
			CalendarFrame:Hide()
			CalendarFrame:SetScript("OnShow", function() C.SetAbsMonth(12, 2026) C.OpenCalendar() end)
			CalendarFrame:SetScript("OnHide", function() C.CloseEvent() end)
			W.fireEvent("ADDON_LOADED", "Blizzard_Calendar")
		end
		CalendarFrame:Show()
	end
end
