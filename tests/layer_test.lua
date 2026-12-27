-- Changing the layer: whom the card offers, what is asked, whose invitation is taken, and when the group is left again.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q = {}
local inside, fight, group, said, left, moved, prints = false, false, false, {}, 0, 0, {}
function IsInInstance() return inside, inside and "party" or "none" end
function UnitAffectingCombat() return fight end
function IsInGroup() return group end
function GetRealZoneText() return "Winterspring" end
function GetCursorPosition() return 500, 500 end
function UnitFactionGroup() return "Alliance" end
WOW_PROJECT_ID = WOW_PROJECT_ID or 1
C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.SendChatMessage = function(text, kind, _, to) said[#said + 1] = { kind, to, text } end
C_BattleNet.SendWhisper = function(id, text) said[#said + 1] = { "BN", id, text } end
C_PartyInfo = C_PartyInfo or {}
C_PartyInfo.LeaveParty = function() left = left + 1 group = false end
C_PlayerInteractionManager = C_PlayerInteractionManager or {}
C_PlayerInteractionManager.ShardTransferConfirm = function() moved = moved + 1 end
C_GuildInfo = C_GuildInfo or {}
C_GuildInfo.GuildRoster = function() end
local members = { { "Zoe Kahl-Realm", "Winterspring", true, "g1" }, { "Off Line-Realm", "Winterspring", false, "g2" }, { "Far Away-Realm", "Felwood", true, "g3" } }
function GetNumGuildMembers() return #members end
function GetGuildRosterInfo(i)
	local m = members[i]
	return m[1], "", 1, 60, "Mage", m[2], "", "", m[3], 0, "MAGE", 0, 0, false, false, 0, m[4]
end
function BNGetNumFriends() return 2, 2 end
local friends = { { accountName = "A", bnetAccountID = 9, gameAccountInfo = { isOnline = true, wowProjectID = WOW_PROJECT_ID, factionName = "Alliance", characterName = "Anna Moor", areaName = "Winterspring", playerGuid = "b1" } },
	{ accountName = "B", bnetAccountID = 10, gameAccountInfo = { isOnline = true, wowProjectID = WOW_PROJECT_ID, factionName = "Horde", characterName = "Orc", areaName = "Winterspring", playerGuid = "b2" } } }
C_BattleNet.GetFriendAccountInfo = function(i) return friends[i] end
C_FriendList.IsLegacyFriendSystemEnabled = function() return false end
function IsPlayerInGuildFromGUID(guid) return guid == "g1" or guid == "g3" end
H.loadModule("KaelUI_QoL", Q)
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
function K:Print(text) prints[#prints + 1] = text end
local fire, layer = W.fireEvent, Q.layer
local function calls(name) local n = 0 for _, c in ipairs(G.calls) do if c == name then n = n + 1 end end return n end
local function invite(guid, name) fire("PARTY_INVITE_REQUEST", name or "x", false, false, false, false, false, 0, guid) end
local function join() group = true fire("GROUP_ROSTER_UPDATE") end

-- the card
check(layer.Other() == nil, "no addon for layers")
K:PickLayer()
local card = layer.card
check(card:IsShown() and not card.swap:IsShown() and card.guild:IsShown() and card.tip:IsShown(), "the card, with the hint to such an addon")
local list = layer.People()
check(#list == 2 and list[1].name == "Anna Moor" and list[2].short == "Zoe Kahl", "only those here, online, of one's side: " .. #list)
check(layer.rows[1].name.text == "Anna Moor" and layer.rows[2]:IsShown(), "they are listed")

-- asking a friend
layer.rows[1]:Click()
check(#said == 1 and said[1][1] == "BN" and said[1][2] == 9 and layer.rows[1].word.text == "Asked", "a friend is asked by whisper")
invite("g1")
check(calls("join") == 0, "an invitation of somebody else stays a question")
invite("b1")
check(calls("join") == 1, "the friend's is taken, once")
fire("SHARD_TRANSFER")
join()
check(left == 0, "in the group")
fire("SHARD_TRANSFER_IMMINENT")
check(moved == 0, "already moved: nothing to hurry") 
G.tick()
check(left == 1 and not group, "after the change the group is left")
fire("GROUP_ROSTER_UPDATE")

-- asking the guild
G.now = G.now + 500
card.guild:Click()
check(said[2][1] == "GUILD" and said[2][3]:find("Winterspring", 1, true), "the guild is asked, with the zone")
invite("stranger")
check(calls("join") == 1, "no stranger")
invite("g3")
check(calls("join") == 2, "anybody of the guild")
join()
fire("SHARD_TRANSFER_IMMINENT")
check(moved == 1, "the game waits: it is told to go on")
local before = #prints
fire("SHARD_TRANSFER")
check(#prints == before + 1, "it is said")
G.tick()
check(left == 2, "and left again")
fire("GROUP_ROSTER_UPDATE")

-- what one joins otherwise is never left
invite("g1")
group = true
fire("GROUP_ROSTER_UPDATE")
fire("SHARD_TRANSFER")
G.tick()
check(left == 2 and group and calls("join") == 2, "a group of one's own is left alone")
local count = #said
layer.Ask(list[2])
check(#said == count and prints[#prints]:find("group"), "in a group nobody is asked")
group = false
for _, set in ipairs({ function(v) inside = v end, function(v) fight = v end, function(v) G.dead = v end }) do
	set(true)
	layer.Ask(list[2])
	check(#said == count, "not in a dungeon, a fight, dead")
	set(false)
end

-- the setting: stay in the group
Q.DB().layerLeave = false
layer.Ask(list[2])
check(said[#said][1] == "WHISPER" and said[#said][2] == "Zoe Kahl-Realm", "one of the guild by whisper")
invite("g1")
join()
fire("SHARD_TRANSFER")
G.tick()
check(left == 2, "it stays when one wants that")
group = false
fire("GROUP_ROSTER_UPDATE")
Q.DB().layerLeave = true

-- nobody answers; no change
layer.Ask(list[2])
G.now = G.now + 100
G.tick()
check(prints[#prints]:find("Nobody has invited"), "nobody came")
invite("g1")
check(calls("join") == 3, "too late: a question again")
layer.Ask(list[2])
invite("g1")
join()
G.tick()
check(left == 3 and prints[#prints]:find("has not moved"), "no change: said, and left")
fire("GROUP_ROSTER_UPDATE")

-- with an addon for layers
card:Hide()
local ran
SLASH_LAYERSWAP1 = "/ls"
SlashCmdList.LAYERSWAP = function(text) ran = text end
K:PickLayer(nil, "LeftButton")
check(ran == "swap" and not card:IsShown(), "a click starts its search")
ran = nil
K:PickLayer(nil, "RightButton")
check(card:IsShown() and card.swap:IsShown() and card.swap.label.text == "Search with LayerSwap" and not card.tip:IsShown() and ran == nil, "the right button opens the card")
card.swap:Click()
check(ran == "swap" and not card:IsShown(), "its button too")
SLASH_LAYERSWAP1, SlashCmdList.LAYERSWAP = nil, nil
K:PickLayer()
fire("PLAYER_REGEN_DISABLED")
check(not card:IsShown(), "a fight closes it")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
