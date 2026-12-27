-- For tools/preview.lua: calendar-card, -haze, -event, -sheet
return function(G, K, M, look)
	local feast, over = { hour = 6, minute = 0, year = 2026, month = 12, monthDay = 16, weekday = 4 }, { hour = 6, minute = 0, year = 2027, month = 1, monthDay = 2, weekday = 7 }
	G.put("2026-12-16", { title = "Feast of Winter Veil", calendarType = "HOLIDAY", sequenceType = "START", startTime = feast, endTime = over })
	G.put("2026-12-23", { title = "Feast of Winter Veil", calendarType = "HOLIDAY", sequenceType = "ONGOING", startTime = feast, endTime = over })
	G.put("2026-12-6", { title = "Darkmoon Faire", calendarType = "HOLIDAY", sequenceType = "START" })
	G.put("2026-12-29", { title = "Molten Core", calendarType = "RAID_LOCKOUT" })
	local list = {}
	for i, one in ipairs({ { "Jaina", 3, "MAGE", "CREATOR" }, { "Kael", 0, "SHAMAN" }, { "Thrall", 1, "SHAMAN" }, { "Anduin", 8, "PRIEST" }, { "Garona", 2, "ROGUE" } }) do list[i] = { name = one[1], inviteStatus = one[2], classFilename = one[3], modStatus = one[4] or "" } end
	G.put("2026-12-23", { title = "Raid night: Molten Core", calendarType = "PLAYER", modStatus = "", inviteStatus = 0, info = { creator = "Jaina", description = "Please bring fire resistance and be at the entrance ten minutes early.", hasPendingInvite = true, eventType = 0, textureIndex = 1 }, invites = list })
	for _, name in ipairs({ "Guild run", "Attunement", "Deadmines with friends", "Meeting" }) do G.put("2026-12-26", { title = name, calendarType = name == "Guild run" and "GUILD_EVENT" or "PLAYER", modStatus = "CREATOR", inviteStatus = 3, info = {} }) end
	K:GetDB("Windows").calendar = look == "haze" and "haze" or "card"
	G.officer = true
	G.openCalendar()
	G.tick()
	local function click(kind, text) for _, one in ipairs(M.calendar.pools[kind]) do if one:IsShown() and (one.name or one.label).text:find(text, 1, true) then return one:Click() end end end
	if look == "event" then click("row", "Raid night") G.tick() end
	if look == "sheet" then
		for _, box in ipairs(M.calendar.days) do if box.offset == 0 and box.day == 27 then box:Click() end end
		M.calendar.pools.strong[1]:Click()
		M.calendar.title:SetText("Molten Core")
		C_Calendar.EventInvite("Thrall")
		C_Calendar.EventInvite("Anduin")
		G.tick()
	end
	assert(#G.errors == 0, G.errors[1])
end
