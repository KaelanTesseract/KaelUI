-- The game's friends and guild, as far as our window reads them. G.pals, G.oldPals, G.asking, G.mates, G.found, G.shunned: who there is.
return function(G)
	local W = G.W
	G.calls = G.calls or {}
	local function note(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	local function call(name) return function(...) local t = { ... } for i, v in ipairs(t) do t[i] = tostring(v) end note(name, unpack(t)) end end
	LOCALIZED_CLASS_NAMES_MALE = { PRIEST = "Priest", DRUID = "Druid", SHAMAN = "Shaman", WARRIOR = "Warrior", MAGE = "Mage", ROGUE = "Rogue", HUNTER = "Hunter", PALADIN = "Paladin", WARLOCK = "Warlock" }
	LOCALIZED_CLASS_NAMES_FEMALE = { PRIEST = "Priestess" }
	BNET_CLIENT_WOW, WOW_PROJECT_ID = "WoW", 16
	function time() return 1000000 end
	Enum.ClubMemberPresence = { Unknown = 0, Online = 1, OnlineMobile = 2, Offline = 3, Away = 4, Busy = 5 }
	Enum.SocialWhoOrigin = { Social = 1 }
	local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DK", "SHAMAN", "MAGE", "WARLOCK", "MONK", "DRUID" }
	C_CreatureInfo = { GetClassInfo = function(id) return { classFile = CLASSES[id] } end }
	C_ChatInfo = C_ChatInfo or {}
	C_ChatInfo.InChatMessagingLockdown = function() return G.hush == true end
	local function shut() if G.hush then return true end end
	-- G.pals[i] = { account, tag, character, class, level, zone, "on"|"away"|"off", note }
	G.pals, G.oldPals, G.asking, G.mates, G.found, G.shunned, G.news = {}, {}, {}, {}, {}, {}, {}
	function BNGetNumFriends() return #G.pals, 0 end
	C_BattleNet = C_BattleNet or {}
	C_BattleNet.GetFriendAccountInfo = function(i)
		local p = G.pals[i]
		assert(not shut(), "secret")
		return { bnetAccountID = i, accountName = p[1], battleTag = p[2], isAFK = p[7] == "away", isDND = false, note = p[8] or "", customMessage = "", lastOnlineTime = 1000000 - 7200,
			gameAccountInfo = { isOnline = p[7] ~= "off", clientProgram = p[3] and "WoW" or "App", wowProjectID = p[9] or 16, characterName = p[3], classFilename = p[4], characterLevel = p[5],
				areaName = p[6], richPresence = "In the app", playerGuid = p[3] and "Player-" .. i, gameAccountID = 70 + i } }
	end
	C_BattleNet.InviteFriend = call("invite account")
	C_BattleNet.GetFriendInviteInfo = function(i) return { inviteID = 500 + i, accountName = G.asking[i] } end
	function BNGetNumFriendInvites() return #G.asking end
	BNAcceptFriendInvite, BNDeclineFriendInvite, BNSendFriendInvite, BNRemoveFriend = call("accept"), call("decline"), call("ask"), call("remove")
	C_FriendList = C_FriendList or {}
	for name, fn in pairs({ IsLegacyFriendSystemEnabled = function() return true end, GetNumFriends = function() return #G.oldPals end, GetNumOnlineFriends = function() return 0 end,
		GetFriendInfoByIndex = function(i) return G.oldPals[i] end, ShowFriends = call("ask friends"), RemoveFriend = call("remove"), AddFriend = call("add"), AddIgnore = call("ignore"),
		DelIgnore = call("unignore"), GetNumIgnores = function() return #G.shunned end, GetIgnoreName = function(i) return G.shunned[i] end, SetWhoToUi = call("who here"),
		SendWho = call("who"), GetNumWhoResults = function() return #G.found, #G.found end, GetWhoInfo = function(i) return G.found[i] end }) do C_FriendList[name] = fn end
	ChatFrameUtil = ChatFrameUtil or {}
	ChatFrameUtil.SendTell, ChatFrameUtil.SendBNetTell = call("tell"), call("tell account")
	C_PartyInfo = C_PartyInfo or {}
	C_PartyInfo.InviteUnit = call("invite")
	-- G.mates[i] = { name, classID, level, rank, zone, presence, note, officer's note, days away }
	G.guild = "Night Watch"
	function IsInGuild() return G.guild ~= nil end
	function GetGuildInfo() return G.guild end
	function Ambiguate(name) return (name:gsub("%-.*", "")) end
	function GetRealZoneText() return "Felwood" end
	C_Club = { GetGuildClubId = function() return G.guild and "77" end, FocusMembers = call("focus"),
		GetClubMembers = function() assert(not shut(), "secret") local list = {} for i = 1, #G.mates do list[i] = i end return list end,
		GetMemberInfo = function(_, i)
			local m = G.mates[i]
			return { name = m[1], classID = m[2], level = m[3], guildRank = m[4], guildRankOrder = m[10] or i, zone = m[5], presence = m[6], memberNote = m[7] or "", officerNote = m[8] or "", isSelf = m[1] == "Kael",
				lastOnlineYear = m[9] and 0, lastOnlineMonth = m[9] and 0, lastOnlineDay = m[9], lastOnlineHour = m[9] and 0 }
		end }
	C_GuildInfo = C_GuildInfo or {}
	C_GuildInfo.GuildRoster = call("ask guild")
	C_GuildInfo.GetGuildNewsInfo = function(i) return G.news[i] end
	function GetNumGuildNews() return #G.news end
	QueryGuildNews = call("ask news")
	GUILD_NEWS_FORMAT2, GUILD_NEWS_FORMAT3 = "%s has defeated %s", "%s received %s"
	-- the windows
	FRIEND_TAB_FRIENDS = 1
	FriendsFrame = W.CreateFrame("Frame", "FriendsFrame", UIParent)
	FriendsFrame:Hide()
	FriendsFrame.selectedTab = 1
	FriendsFrame:SetScript("OnShow", function() FriendsFrame_Update() end)
	function FriendsFrame_Update() end
	function PanelTemplates_GetSelectedTab(frame) return frame.selectedTab end
	function ToggleFriendsFrame() if FriendsFrame:IsShown() then FriendsFrame:Hide() else FriendsFrame:Show() end end
	local close = HideUIPanel
	function HideUIPanel(frame) if frame == FriendsFrame or frame == CommunitiesFrame then assert(not G.combat, "closed in a fight") frame:Hide() else close(frame) end end
	GuildMicroButton = W.CreateFrame("Button", "GuildMicroButton", UIParent)
	function G.openGuild() -- (loaded when first asked for)
		if not CommunitiesFrame then
			CommunitiesFrame = W.CreateFrame("Frame", "CommunitiesFrame", UIParent)
			CommunitiesFrame:Hide()
			W.fireEvent("ADDON_LOADED", "Blizzard_Communities")
		end
		if CommunitiesFrame:IsShown() then CommunitiesFrame:Hide() else CommunitiesFrame:Show() end
	end
end
