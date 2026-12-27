-- Conversations and quests in a window of our own.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
dofile(lib .. "loot.lua")(G)
dofile(lib .. "talk.lua")(G)
dofile(lib .. "character.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
function UnitName() return "Jägerin Alda" end
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, talk = K:GetDB("Windows"), M.talk
local function last() return G.calls[#G.calls] end
local function shown(list) local n = 0 for _, f in ipairs(list) do if f:IsShown() then n = n + 1 end end return n end
local function says(text) for _, t in ipairs(talk.texts) do if t:IsShown() and tostring(t.text):find(text, 1, true) then return true end end return false end
local function space() talk.space:Click() end

-- A conversation.
check(not talk:IsShown(), "nobody talks")
G.says = { text = "Seid gegrüßt.", active = { { title = "Offen", questID = 1 }, { title = "Fertig", questID = 2, isComplete = true } }, available = { { title = "Neu", questID = 3 } },
	options = { { name = "Zweite", icon = 5, orderIndex = 7 }, { name = "Erste", icon = 6, orderIndex = 2 } } }
G.gossip()
check(talk:IsShown() and GossipFrame.alpha == 0 and GossipFrame.scale < 0.1 and says("gegrüßt"), "ours, the game's unseen")
check(shown(talk.entries) == 5 and talk.entries[4].word.text == "Erste" and talk.entries[1].mark.text == "?" and talk.entries[3].mark.text == "!", "quests first, then the answers in order")
talk.entries[4]:Click()
check(last() == "option 2", "an answer")
check(G.keys.SPACE == "KaelUITalkOn", "the space bar is ours")
space()
check(last() == "active 2", "the space bar takes the finished one")
G.says.active, G.says.available = {}, {}
G.gossip()
check(G.keys.SPACE == nil, "it never picks an answer")
talk.cross:Click()
check(last() == "bye" and not talk:IsShown(), "goodbye")

-- A quest being offered.
G.q = { title = "Winterwölfe", text = "Die Wölfe werden dreister.", goal = "Erlege 8 Winterwölfe.", choices = { 4, 7 }, gifts = { 1 }, money = 12000, xp = 4350, spells = { 9, 12 } }
G.quest("Detail")
check(talk:IsShown() and talk.name.text == "Winterwölfe" and says("dreister") and says("Erlege 8") and says("4350"), "what it is about")
check(shown(talk.cells) == 4 and says("One of these") and says("always"), "two to choose from, one thing and a spell not known yet")
local before = #G.calls
talk.cells[1]:Click()
check(not talk.cells[1].picked and #G.calls == before, "nothing to choose yet")
talk.cells[1]:GetScript("OnEnter")(talk.cells[1])
check(G.tip[#G.tip] == "SetQuestItem choice 1", "what it is")
check(talk.cells[1].worth.text:find("12"), "what it sells for")
space()
check(last() == "accept", "accepted with the space bar")
talk.no:Click()
check(last() == "close" and not talk:IsShown() and G.keys.SPACE == nil, "declined, the key is free again")
G.q.pvp = true
G.quest("Detail")
check(G.keys.SPACE == nil, "with PvP not by the space bar")
before = #G.calls
talk.yes:Click()
check(#G.calls == before and says("attackable"), "it asks first")
talk.yes:Click()
check(last() == "accept", "then it accepts")
CloseQuest()
G.q.pvp, G.q.auto = false, true
G.quest("Detail")
check(not talk.no:IsShown() and not talk.cross:IsShown(), "accepted by itself: no declining")
talk.yes:Click()
check(last() == "acknowledge", "seen")
CloseQuest()

-- Asked about, handed in.
G.q = { title = "Pelze", text = "Hast du sie?", needs = { 2 }, ready = false }
G.quest("Progress")
check(says("Not finished") and not talk.yes:IsEnabled() and shown(talk.cells) == 1 and G.keys.SPACE == nil, "not finished yet")
G.q.ready = true
G.quest("Progress")
space()
check(last() == "complete", "finished: on with it")
G.q = { title = "Pelze", text = "Danke!", choices = { 4, 7, 3 }, money = 50 }
G.quest("Reward")
check(talk:IsShown() and not talk.yes:IsEnabled() and G.keys.SPACE == nil and says("Choose"), "choose first")
talk.cells[2]:Click()
check(talk.cells[2].picked and talk.yes:IsEnabled(), "chosen")
space()
check(last() == "reward 2", "handed in with the second")
G.quest("Reward")
check(not talk.yes:IsEnabled(), "the next one starts without a choice")
G.q = { title = "Eins", text = "Danke!", choices = { 4 } }
G.quest("Reward")
talk.yes:Click()
check(last() == "reward 1", "a single one needs no choosing")
G.q = { title = "Teuer", text = "Danke!", cost = 5000 }
G.quest("Reward")
check(G.keys.SPACE == nil and talk.yes:IsEnabled() and talk.yes.label.text:find("50"), "the space bar never pays")
talk.yes:Click()
check(last() == "reward 0", "no reward to choose")

-- Combat, switching off.
G.q = { title = "Kampf", text = "Schnell!" }
G.quest("Detail")
check(G.keys.SPACE ~= nil, "bound")
G.enterCombat()
check(G.keys.SPACE == nil, "in combat the key is the game's")
G.quest("Detail")
check(#G.errors == 0 and G.keys.SPACE == nil, "also for a quest during it")
G.leaveCombat()
G.tick()
check(G.keys.SPACE ~= nil, "and ours again")
db.space = false
K:RedrawWindows()
check(G.keys.SPACE == nil and talk.hint.text == "", "switched off")
db.space = true

-- The list of someone with only quests; all looks; subtitles.
G.says.active, G.says.available = { { title = "Fertig", isComplete = true } }, { { title = "Neu" } }
G.quest("Greeting")
check(shown(talk.entries) == 2, "their quests")
talk.entries[2]:Click()
check(last() == "greet available 1", "one of them")
local long = ("Dies ist ein Satz mit einigen Wörtern darin. "):rep(12) .. "\n\nEnde."
G.q = { title = "Lang", text = long, choices = { 4, 7 } }
for _, look in ipairs({ "side", "card", "haze" }) do
	db.talk = look
	K:RedrawWindows()
	G.quest("Detail")
	check(talk.ground[look]:IsShown() and shown(talk.cells) == 2 and #G.errors == 0, look .. " " .. tostring(G.errors[1]))
end
local bits = M.Bits(long)
check(#bits == 4 and bits[4] == "Ende." and #bits[1] <= 235, "in whole sentences: " .. #bits)
check(table.concat(bits, " "):gsub("%s+", " ") == long:gsub("%s+", " "), "nothing is lost")
check(talk.on:IsShown(), "there is more")
before = #G.calls
space() space() space()
check(#G.calls == before and says("Ende.") and not talk.on:IsShown(), "read to the end")
space()
check(last() == "accept", "then accepted")
db.talk = "game"
K:RedrawWindows()
check(not talk:IsShown() and QuestFrame.alpha == 1 and QuestFrame.scale == 1 and G.keys.SPACE == nil, "the game's own")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
