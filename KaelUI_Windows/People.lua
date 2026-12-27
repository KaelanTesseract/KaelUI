-- The people: friends, the guild, a search for players, and who is ignored; read into plain lists for PeopleWindow.lua.
-- What the game hides during some fights (chat is shut then) is not read: the last lists stay.
local _, M = ...
local K = KaelUI
local L = K.L

local ON, AWAY, BUSY, OFF = 1, 2, 3, 4
local NEWS = 4
local MINUTE, HOUR, DAY = 60, 3600, 86400
local tokens
local people = { requests = {}, friends = {}, guild = {}, who = {}, ignored = {} }
local asked = false -- (for players: the answer comes later)
local found = 0

function M.PeopleQuiet() return C_ChatInfo.InChatMessagingLockdown() and true or false end

local function Ago(seconds)
	local n, one, many = math.floor(seconds / DAY), "%d day ago", "%d days ago"
	if seconds < HOUR then n, one, many = math.max(1, math.floor(seconds / MINUTE)), "%d minute ago", "%d minutes ago"
	elseif seconds < DAY then n, one, many = math.floor(seconds / HOUR), "%d hour ago", "%d hours ago"
	elseif n >= 365 then n, one, many = math.floor(n / 365), "%d year ago", "%d years ago"
	elseif n >= 30 then n, one, many = math.floor(n / 30), "%d month ago", "%d months ago" end
	return L[n == 1 and one or many]:format(n)
end

local function Token(word) -- (the game's own word for a class, in the player's language)
	if not tokens then
		tokens = {}
		for _, names in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
			for token, name in pairs(names) do tokens[name] = token end
		end
	end
	return word and tokens[word]
end

function M.ClassWord(token) return token and LOCALIZED_CLASS_NAMES_MALE[token] or nil end

local function Filled(text) return text and text ~= "" and text or nil end
local function Tell(name) return function() ChatFrameUtil.SendTell(name) end end
local function Invite(name) return function() C_PartyInfo.InviteUnit(name) end end

-- ---- reading ----------------------------------------------------------------------------------------------------------------------
local function BattleFriend(i)
	local own = C_BattleNet.GetFriendAccountInfo(i)
	if not own then return end
	local game = own.gameAccountInfo or {}
	local on = game.isOnline
	local here = on and game.clientProgram == BNET_CLIENT_WOW
	local entry = { key = "b" .. own.bnetAccountID, account = own.accountName, name = here and Filled(game.characterName), find = own.battleTag,
		class = here and game.classFilename, level = here and game.characterLevel, note = Filled(own.note), words = Filled(own.customMessage) }
	entry.zone = on and (here and Filled(game.areaName) or Filled(game.richPresence))
	entry.state = not on and OFF or (own.isDND or game.isGameBusy) and BUSY or (own.isAFK or game.isGameAFK) and AWAY or ON
	if not on and (own.lastOnlineTime or 0) > 0 then entry.last = Ago(math.max(0, time() - own.lastOnlineTime)) end
	if on then entry.tell = function() ChatFrameUtil.SendBNetTell(own.accountName) end end
	if here and game.wowProjectID == WOW_PROJECT_ID and game.playerGuid then
		entry.invite = function() C_BattleNet.InviteFriend(game.gameAccountID) end
	end
	entry.drop = function() BNRemoveFriend(own.bnetAccountID) end
	return entry
end

local function Friends()
	local list = {}
	for i = 1, (BNGetNumFriends()) do list[#list + 1] = BattleFriend(i) end
	if C_FriendList.IsLegacyFriendSystemEnabled() then
		for i = 1, C_FriendList.GetNumFriends() do
			local own = C_FriendList.GetFriendInfoByIndex(i)
			if own and own.name then
				local on, name = own.connected, own.name
				list[#list + 1] = { key = "f" .. name, name = name, class = Token(own.className), level = on and own.level, zone = on and Filled(own.area), note = Filled(own.notes),
					state = not on and OFF or own.dnd and BUSY or own.afk and AWAY or ON, tell = on and Tell(name), invite = on and Invite(name),
					drop = function() C_FriendList.RemoveFriend(name) end }
			end
		end
	end
	return list
end

local function Requests()
	local list = {}
	for i = 1, BNGetNumFriendInvites() do
		local own = C_BattleNet.GetFriendInviteInfo(i)
		if own then
			list[#list + 1] = { key = "r" .. own.inviteID, account = own.accountName, state = AWAY, request = true,
				yes = function() BNAcceptFriendInvite(own.inviteID) end, no = function() BNDeclineFriendInvite(own.inviteID) end }
		end
	end
	return list
end

local function Guild()
	local list, club = {}, C_Club.GetGuildClubId()
	if not club then return list end
	local states = { [Enum.ClubMemberPresence.Online] = ON, [Enum.ClubMemberPresence.OnlineMobile] = ON, [Enum.ClubMemberPresence.Away] = AWAY, [Enum.ClubMemberPresence.Busy] = BUSY }
	for _, id in ipairs(C_Club.GetClubMembers(club)) do
		local own = C_Club.GetMemberInfo(club, id)
		if own and own.name then
			local class = own.classID and C_CreatureInfo.GetClassInfo(own.classID)
			local entry = { key = "g" .. id, name = Ambiguate(own.name, "guild"), class = class and class.classFile, level = own.level, rank = own.guildRank,
				order = own.guildRankOrder or 99, note = Filled(own.memberNote), officer = Filled(own.officerNote), state = states[own.presence] or OFF }
			if entry.state ~= OFF then
				entry.zone = Filled(own.zone)
				if not own.isSelf then entry.tell, entry.invite = Tell(own.name), Invite(own.name) end
			elseif own.lastOnlineYear then
				entry.last = Ago(((own.lastOnlineYear * 365 + (own.lastOnlineMonth or 0) * 30 + (own.lastOnlineDay or 0)) * 24 + (own.lastOnlineHour or 0)) * HOUR)
			end
			list[#list + 1] = entry
		end
	end
	return list
end

local function Ignored()
	local list = {}
	for i = 1, C_FriendList.GetNumIgnores() do
		local name = C_FriendList.GetIgnoreName(i)
		if name then list[#list + 1] = { key = "i" .. name, name = name, ignored = true, no = function() C_FriendList.DelIgnore(name) end } end
	end
	return list
end

function M.ReadPeople()
	if M.PeopleQuiet() then return end
	people.requests, people.friends, people.guild, people.ignored = Requests(), Friends(), Guild(), Ignored()
end

-- Asks the game for news of everyone (it answers with events).
function M.AskPeople()
	C_FriendList.ShowFriends()
	local club = IsInGuild() and C_Club.GetGuildClubId()
	if not club then return end
	C_GuildInfo.GuildRoster()
	C_Club.FocusMembers(club)
	QueryGuildNews()
end

-- ---- players: only after a key or a click ---------------------------------------------------------------------------------------------
function M.FindPlayers(text)
	text = strtrim(text)
	if text == "" then text = 'z-"' .. GetRealZoneText() .. '"' end
	asked = true
	C_FriendList.SetWhoToUi(true) -- (into a list, not into the chat)
	C_FriendList.SendWho(text, Enum.SocialWhoOrigin.Social)
end

function M.StopFinding()
	if asked then C_FriendList.SetWhoToUi(false) end
	asked = false
end

function M.PlayersFound()
	if not asked then return end
	local shown, all = C_FriendList.GetNumWhoResults()
	people.who, found = {}, all
	for i = 1, shown do
		local own = C_FriendList.GetWhoInfo(i)
		if own then
			people.who[i] = { key = "w" .. own.fullName, name = own.fullName, class = own.filename, level = own.level, rank = Filled(own.fullGuildName), zone = Filled(own.area),
				state = ON, tell = Tell(own.fullName), invite = Invite(own.fullName) }
		end
	end
end

function M.AddPerson(name, ignore)
	name = strtrim(name)
	if name == "" then return end
	if ignore then return C_FriendList.AddIgnore(name) end
	if name:find("#", 1, true) then return BNSendFriendInvite(name) end
	C_FriendList.AddFriend(name)
end

-- ---- what the guild says ----------------------------------------------------------------------------------------------------------------
-- The game tells it when one comes in, not after a reload: so it is kept, with the guild's name.
function M.GuildSays(text)
	local db, guild = M.DB(), GetGuildInfo("player")
	if text then db.guildName, db.guildSays = guild or "", text end
	return (not guild or db.guildName == "" or db.guildName == guild) and Filled(db.guildSays) or nil
end

function M.GuildNews()
	local list = {}
	if not IsInGuild() or M.PeopleQuiet() then return list end
	for i = 1, GetNumGuildNews() do
		local own = C_GuildInfo.GetGuildNewsInfo(i)
		local form = own and not own.isHeader and own.newsType and _G["GUILD_NEWS_FORMAT" .. own.newsType]
		if form and (own.whoText or own.whatText) then
			local who, what = own.whoText or "", own.whatText or ""
			if own.newsType == 0 then who = what end -- (what the guild itself reached)
			list[#list + 1] = form:format(who, what)
			if #list == NEWS then break end
		end
	end
	return list
end

-- ---- sorted into parts -------------------------------------------------------------------------------------------------------------------
local function Fits(entry, words)
	if not words then return true end
	for _, key in ipairs({ "name", "find", "rank", "zone", "note" }) do
		if entry[key] and entry[key]:lower():find(words, 1, true) then return true end
	end
	return false
end

local function Name(entry) return (entry.find or entry.name or ""):lower() end

local function Split(list, words, by, down)
	local on, off = {}, {}
	for _, entry in ipairs(list) do
		if Fits(entry, words) then
			local into = entry.state == OFF and off or on
			into[#into + 1] = entry
		end
	end
	local function Value(entry)
		if by == "level" then return entry.level or 0 end
		if by == "rank" then return entry.order or (entry.rank or "\255"):lower() end
		if by == "zone" then return (entry.zone or "\255"):lower() end
		return Name(entry)
	end
	local function Before(a, b)
		local x, y = Value(a), Value(b)
		if x == y or type(x) ~= type(y) then
			if Name(a) == Name(b) then return a.key < b.key end
			return Name(a) < Name(b)
		end
		if down then return x > y end
		return x < y
	end
	table.sort(on, Before)
	table.sort(off, Before)
	return on, off
end

-- The parts of a page: { name, count, entries, key = its fold }. words: what is searched for (lower case, or nil).
function M.PeopleParts(tab, words, by, down)
	local parts = {}
	local function Part(name, entries, fold) if #entries > 0 then parts[#parts + 1] = { name = name, count = #entries, entries = entries, fold = fold } end end
	if tab == "who" then
		Part(L["Found: %d"]:format(found), (Split(people.who, nil, by, down)))
	elseif tab == "ignored" then
		Part(L["Ignored"], (Split(people.ignored, words)))
	elseif tab == "guild" then
		local on, off = Split(people.guild, words, by, down)
		Part(L["Online"], on)
		Part(L["Offline"], off, "guildOff")
	else
		if not words then Part(L["Wants to be your friend"], people.requests) end
		local on, off = Split(people.friends, words, by, down)
		Part(tab == "all" and L["Friends"] or L["Online"], on)
		if tab == "all" then
			local near, far = Split(people.guild, words, by, down)
			Part(L["Guild"], near)
			for _, entry in ipairs(far) do off[#off + 1] = entry end
			Part(L["Offline"], off, "allOff")
		else
			Part(L["Offline"], off, "friendsOff")
		end
	end
	return parts
end

function M.PeopleOnline(tab)
	local list, count = tab == "guild" and people.guild or people.friends, 0
	for _, entry in ipairs(list) do if entry.state ~= OFF then count = count + 1 end end
	return count, #list
end

M.PEOPLE_COLORS = { [ON] = "rep", [AWAY] = "warn", [BUSY] = "bad", [OFF] = "muted" }
function M.StateWord(state) return state == AWAY and L["Away for a moment"] or state == BUSY and L["Busy"] or state == OFF and L["Offline"] or L["Online"] end
