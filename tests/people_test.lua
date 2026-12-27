-- Friends and guild: what is read, the three looks, the buttons, and how our window follows the game's.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
G.pals = { { "Jonas", "Jonas#1", "Tarokk", "SHAMAN", 58, "Winterspring", "on" }, { "Mira", "Mira#2", "Lunelle", "PRIEST", 60, "Felwood", "away", "heals" }, { "Kaya", "Kaya#3", nil, nil, nil, nil, "off" },
	{ "Otto", "Otto#4", "Elsewhere", "MAGE", 80, "Far", "on", nil, 1 } }
G.oldPals = { { name = "Yavara", connected = true, className = "Druid", level = 47, area = "Felwood", notes = "" } }
G.asking = { "Oskar" }
G.mates = { { "Aldric-Realm", 2, 60, "Master", "Stormspire", 1, "tank" }, { "Kael", 7, 60, "Member", "Orgrimmar", 1 }, { "Delphi", 5, 60, "Officer", "Orgrimmar", 4, "heals", "leads" },
	{ "Hilda", 2, 12, "Member", "", 3, "", "", 4 } }
G.start({ version = 1 })
check(#G.errors == 0, "starts without errors " .. tostring(G.errors[1]))
local window, L, db = M.people, K.L, K:GetDB("Windows")
local function last() return G.calls[#G.calls] end
local function rows() local t = {} for _, r in ipairs(window.rows) do if r:IsShown() then t[#t + 1] = r end end return t end
local function names() local t = {} for _, r in ipairs(rows()) do t[#t + 1] = (r.texts.name.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end return table.concat(t, ", ") end
local function row(name) for _, r in ipairs(rows()) do if r.entry and r.texts.name.text:find(name, 1, true) then return r end end error("no row " .. name) end
local function had(word) for _, c in ipairs(G.calls) do if c == word then return true end end return false end
local function enter(r) r:GetScript("OnEnter")(r) end

-- Friends.
check(not window:IsShown(), "closed at first")
FriendsFrame:Show()
G.tick()
check(window:IsShown() and FriendsFrame.alpha == 0 and FriendsFrame:IsShown(), "the game's window opens unseen, ours shows")
check(names() == "Wants to be your friend, Oskar, Online, Jonas  Tarokk, Mira  Lunelle, Otto  Elsewhere, Yavara, Offline, Kaya", "requests, online, offline: " .. names())
check(row("Kaya").texts.zone.text == L["%d hours ago"]:format(2), "when somebody was last here")
row("Oskar").buttons[1]:Click()
check(last() == "accept 501", "a request is accepted")
enter(row("Jonas"))
row("Jonas").buttons[1]:Click()
check(last() == "tell account Jonas", "whispers to the account")
row("Jonas").buttons[2]:Click()
check(last() == "invite account 71", "invites")
enter(row("Otto"))
check(not (row("Otto").buttons[2] and row("Otto").buttons[2]:IsShown()), "nobody from another version of the game is invited")
enter(row("Yavara"))
row("Yavara").buttons[1]:Click()
check(last() == "tell Yavara" and row("Yavara").texts.name.text:find("^|cff"), "an old friend, in the colour of the class")
row("Yavara"):Click("LeftButton")
check(window.about.texts[1].text:find("Yavara") and window.about.tell:IsShown(), "a click: words about them")
local before = #G.calls
window.about.drop:Click()
check(#G.calls == before and window.about.drop.label.text == L["Really remove"], "removing asks once more")
window.about.drop:Click()
check(last() == "remove Yavara", "then does it")
window.search:SetText("feralas")
check(window.none:IsShown() and window.none.text == L["Nobody fits."], "nobody fits")
window.search:SetText("felw")
check(names() == "Online, Mira  Lunelle, Yavara", "search by the zone: " .. names())
window.search:SetText("")
window.add:SetText("New#99")
window.plus:Click()
check(last() == "ask New#99", "a BattleTag is asked")
window.add:SetText("Newman")
window.plus:Click()
check(last() == "add Newman", "a name is added")

-- The guild.
window.tabs[2]:Click()
check(names() == "Online, Aldric, Delphi, Kael, Offline", "the guild, those away folded: " .. names())
check(window.name.text == "Night Watch" and window.count.text == L["%d of %d online"]:format(3, 4), "its name and number")
local fold = rows()[5]
fold:Click("LeftButton")
check(names():find("Hilda") and row("Hilda").texts.zone.text == L["%d days ago"]:format(4), "unfolded")
enter(row("Kael"))
check(not (row("Kael").buttons[1] and row("Kael").buttons[1]:IsShown()), "no whisper to oneself")
W.fireEvent("GUILD_MOTD", "Raid on Sunday")
G.news = { { isHeader = true }, { newsType = 2, whoText = "Aldric", whatText = "Onyxia" } }
G.tick()
row("Delphi"):Click("LeftButton")
local said = {}
for _, t in ipairs(window.about.texts) do if t:IsShown() then said[#said + 1] = t.text end end
said = table.concat(said, "; ")
check(said:find("Raid on Sunday") and said:find("Aldric has defeated Onyxia") and said:find("leads"), "message, news, the officer's note: " .. said)
window.titles[2]:Click()
check(names():find("^Online, Aldric, Delphi, Kael") and names():find("Hilda"), "sorted by level")
window.titles[1]:Click()
window.titles[1]:Click()
check(names():find("^Online, Kael, Delphi, Aldric"), "by name, turned round: " .. names())

-- A thousand members: only the rows in sight are made.
local few = G.mates
G.mates = {}
for i = 1, 1000 do G.mates[i] = { "Mate" .. i, 5, 60, "Member", "Felwood", 1 } end
M.FreshPeople()
check(#window.rows < 30, "a big guild needs few rows: " .. #window.rows)
G.mates = few

-- Chat is shut in some fights: the last list stays, nothing is asked.
M.FreshPeople()
G.hush = true
M.FreshPeople()
before = #G.calls
enter(row("Aldric"))
row("Aldric").buttons[1]:Click()
check(#G.calls == before and #G.errors == 0 and names():find("Aldric"), "nothing is read or sent while the game keeps names back " .. tostring(G.errors[1]))
G.hush = false

-- Players and the ignored.
window.tabs[3]:Click()
G.found = { { fullName = "Zed", filename = "MAGE", level = 40, area = "Felwood", fullGuildName = "Owls" } }
window.search:SetText("40")
window.search:GetScript("OnEnterPressed")(window.search)
check(had("who here true") and last() == "who 40 1", "players are looked for")
W.fireEvent("WHO_LIST_UPDATE")
G.tick()
check(names() == L["Found: %d"]:format(1) .. ", Zed", "and shown: " .. names())
G.shunned = { "Grump" }
window.tabs[4]:Click()
check(last() == "who here false", "the chat gets its answers again")
M.FreshPeople()
enter(row("Grump"))
row("Grump").buttons[1]:Click()
check(last() == "unignore Grump", "no longer ignored")

-- The guild's key while the friends are open: one of the game's windows closes, ours stays.
G.openGuild()
G.tick()
check(window:IsShown() and not FriendsFrame:IsShown() and CommunitiesFrame.alpha == 0 and names():find("Aldric"), "the guild's key")
window.game:Click()
check(not window:IsShown() and CommunitiesFrame.alpha == 1, "the game's window on demand")
G.openGuild()
G.openGuild()
check(window:IsShown(), "ours again next time")
window.cross:Click()
check(not window:IsShown() and not CommunitiesFrame:IsShown(), "the cross closes both")
FriendsFrame:Show()
G.tick()
window.tabs[2]:Click()
window.game.GetLeft, window.game.GetBottom = function() return 10 end, function() return 10 end
enter(window.game)
check(M.opener:IsShown() and M.opener:GetAttribute("clickbutton") == GuildMicroButton, "a secure button opens the guild's window of the game")
G.combat = true
window.cross:Click()
check(not window:IsShown() and FriendsFrame:IsShown(), "closed in a fight: ours only")
FriendsFrame_Update()
check(not window:IsShown(), "and it stays closed")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check(not FriendsFrame:IsShown(), "the game's follows after the fight")

-- What stays with the game.
FriendsFrame.selectedTab = 2
FriendsFrame:Show()
check(not window:IsShown() and FriendsFrame.alpha == 1, "the raid page is the game's")
FriendsFrame:Hide()
FriendsFrame.selectedTab = 1
G.guild = nil
G.openGuild()
check(not window:IsShown() and CommunitiesFrame.alpha == 1, "without a guild: the game's search for one")
CommunitiesFrame:Hide()
G.guild = "Night Watch"

-- The other looks.
FriendsFrame:Show()
G.tick()
for _, look in ipairs({ "tabs", "side" }) do
	db.people = look
	K:RedrawWindows()
	check(window:IsShown() and not window.about:IsShown() and #rows() > 3, "look: " .. look)
end
check(names():find("Jonas") and names():find("Aldric") and names():find("Guild"), "at the edge: all in one: " .. names())
row("Jonas"):Click("RightButton")
enter(row("Jonas"))
check(row("Jonas").buttons[1].label.text == L["Really remove"], "right click: remove")
row("Jonas").buttons[2]:Click()
db.people = "game"
K:RedrawWindows()
check(not window:IsShown() and FriendsFrame.alpha == 1, "or the game's own")
check(#G.errors == 0, "no errors " .. tostring(G.errors[1]))
G.finish()
