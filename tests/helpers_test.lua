-- The twelve helpers of Quality of Life: each does nothing until switched on.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q, M = {}, {}
H.loadModule("KaelUI_QoL", Q)
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db = K:GetDB("QoL")
local fire = W.fireEvent
local function calls(fn) -- what the game was asked to do meanwhile
	local before = #G.calls
	fn()
	return table.concat(G.calls, ",", before + 1)
end
local function on(key) for k in pairs(db) do if type(db[k]) == "boolean" then db[k] = false end end if key then db[key] = true end end

-- ---- nothing by itself -----------------------------------------------------------------------------------------------
for key, value in pairs(db) do check(value == false, key .. " is off at first") end
G.says = { text = "", active = { { title = "A", isComplete = true, questID = 1 } }, available = { { title = "B", questID = 2 } }, options = {} }
G.q = { title = "Q", choices = {}, gifts = {}, needs = {}, ready = true }
check(calls(function()
	for _, event in ipairs({ "GOSSIP_SHOW", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "MERCHANT_SHOW", "LOOT_READY" }) do fire(event, true) end
	fire("PARTY_INVITE_REQUEST", "x", false, false, false, false, false, false, "P1", false)
	fire("DUEL_REQUESTED", "Fremd")
	fire("PLAYER_LEVEL_UP", 5)
	G.tick()
end) == "", "switched off, nothing happens")

-- ---- quests ------------------------------------------------------------------------------------------------------------
on("quests")
local function says(event) return calls(function() fire(event) end) end
check(says("GOSSIP_SHOW"):find("1"), "a finished quest first: " .. says("GOSSIP_SHOW"))
check(says("GOSSIP_SHOW") == "", "neither again at once: no going in circles")
G.now = G.now + 20
G.shift = true
check(says("GOSSIP_SHOW") == "" and says("QUEST_DETAIL") == "", "Shift pauses it")
G.shift = false
check(says("QUEST_DETAIL") ~= "", "a quest is taken")
G.pvp = true
check(says("QUEST_DETAIL") == "", "not one that switches on player combat")
check(says("QUEST_PROGRESS") ~= "" and says("QUEST_COMPLETE") ~= "", "handed in")
G.q.choices = { 1, 2 }
check(says("QUEST_COMPLETE") == "", "a choice stays the player's")
G.q.choices = {}
G.q.money = 50
local cost = GetQuestMoneyToGet
function GetQuestMoneyToGet() return 50 end
check(says("QUEST_PROGRESS") == "", "nothing that costs money")
GetQuestMoneyToGet = cost
G.repeatable = true
check(says("QUEST_PROGRESS") == "", "nothing repeatable")
G.repeatable = false
do -- things to hand over again and again, which the game doesn't mark; three of them with one person
	local guid = G.guid
	G.guid = "Creature-0-1-0-1-11039-0001"
	G.says = { text = "", active = {}, available = { { title = "X", questID = 77 }, { title = "Y", questID = 78 }, { title = "Z", questID = 79 } }, options = {} }
	G.handin = true
	check(says("GOSSIP_SHOW"):find("77"), "the first is opened, not known yet")
	check(says("QUEST_PROGRESS") == "" and says("QUEST_COMPLETE") == "", "but never handed in by itself")
	G.now = G.now + 100
	check(says("GOSSIP_SHOW") == "", "back at the list the choice is the player's, however long it takes")
	G.guid = "Creature-0-1-0-1-5-0001"
	G.handin = false
	G.says.available = { { title = "N", questID = 90 } }
	check(says("GOSSIP_SHOW"):find("90"), "someone else's quests go on as before")
	says("QUEST_DETAIL")
	G.guid = "Creature-0-9-0-9-11039-0002"
	G.says.available = { { title = "Y", questID = 78 } }
	check(says("GOSSIP_SHOW") == "", "the next time that person is known")
	G.says.active = { { title = "F", isComplete = true, questID = 91 } }
	check(says("GOSSIP_SHOW"):find("91"), "but what is finished is still handed in there")
	G.guid = "Creature-0-1-0-1-6-0001"
	G.q.choices = { 1, 2 }
	G.says.active[1].questID = 92
	says("GOSSIP_SHOW")
	says("QUEST_COMPLETE")
	G.now = G.now + 100
	check(says("GOSSIP_SHOW") == "", "left without choosing a reward: not opened again")
	G.q.choices = {}
	G.guid = guid
end

-- ---- films -------------------------------------------------------------------------------------------------------------
on()
MovieFrame:Show()
fire("PLAY_MOVIE", 9)
on("films")
local function film(...) local args = { ... } return calls(function() fire(unpack(args)) G.tick() end) end
check(film("PLAY_MOVIE", 9) == "stopmovie", "a film seen before, even with the switch off then")
check(film("PLAY_MOVIE", 10) == "", "a new one runs")
check(film("CINEMATIC_START", true) == "" and film("CINEMATIC_START", true) == "stopfilm", "a scene the second time")
G.x = 0.8
check(film("CINEMATIC_START", true) == "", "another place is another scene")
check(film("CINEMATIC_START", false) == "" and film("CINEMATIC_START", false) == "", "a ride goes on")
G.scene = true
G.x = 0.5
film("CINEMATIC_START", false)
check(film("CINEMATIC_START", false) == "stopscene", "a scene of the other kind")

-- ---- flights ------------------------------------------------------------------------------------------------------------
on("flights")
TakeTaxiNode(2)
check(not Q.flight:IsShown(), "not in the air yet")
G.taxi = true
G.tick()
G.now = G.now + 30
G.tick()
check(Q.flight:IsShown() and Q.flight.time:GetText():find("0:30"), "the first flight counts up: " .. tostring(Q.flight.time:GetText()))
G.now = G.now + 60
G.taxi = false
G.tick()
check(not Q.flight:IsShown() and K:GetShared("Flights")["Alpha > Beta"] == 90, "learned")
TakeTaxiNode(2)
G.taxi = true
G.tick()
G.now = G.now + 25
G.tick()
check(Q.flight.time:GetText() == "1:05", "the second counts down: " .. Q.flight.time:GetText())
TaxiRequestEarlyLanding()
G.taxi = false
G.tick()
check(K:GetShared("Flights")["Alpha > Beta"] == 90, "a flight cut short teaches nothing")
TakeTaxiNode(3)
G.now = G.now + 10
G.tick()
G.taxi = true
G.tick()
check(not Q.flight:IsShown(), "a flight that never began is forgotten")
G.taxi = false

-- ---- group ---------------------------------------------------------------------------------------------------------------
on("invites")
G.guids = { P1 = "friend", P2 = "guild", P3 = "bnet" }
local function invite(guid, tank) return calls(function() fire("PARTY_INVITE_REQUEST", "x", tank or false, false, false, false, false, false, guid, false) end) end
check(invite("P1") == "join" and invite("P2") == "join" and invite("P3") == "join", "friends and guild")
check(invite("P4") == "" and invite("P1", true) == "", "no strangers, no questions about roles")
G.queued = true
check(invite("P1") == "", "not if it would end a queue")
G.queued = false
G.dialogs.PARTY_INVITE = CreateFrame("Frame")
invite("P1")
check(G.dialogs.PARTY_INVITE:IsShown(), "the game's question waits: closed now it would decline")
G.group = 2
fire("GROUP_ROSTER_UPDATE")
check(not G.dialogs.PARTY_INVITE:IsShown(), "in the group it closes")

on("raise")
G.dead, G.fights = true, true
G.dialogs.RESURRECT = CreateFrame("Frame")
check(calls(function() fire("RESURRECT_REQUEST", "Berta") G.tick() end) == "", "they still fight")
G.fights = false
check(calls(G.tick) == "rise", "then up")
G.hidden = true
check(calls(function() fire("RESURRECT_REQUEST", "Berta") end) == "", "what the game keeps secret is no yes")
G.hidden = false
G.dialogs.RESURRECT:Hide()
check(calls(function() for _ = 1, 4 do G.tick() end end) == "", "declined by hand stays declined")
check(calls(function() fire("RESURRECT_REQUEST", "Fremd") G.tick() end) == "", "someone outside the group: nobody knows whether they fight")

on("duels")
do
	local mates = G.mates
	G.mates = {}
	local asked = 0
	C_GuildInfo = C_GuildInfo or {}
	C_GuildInfo.GuildRoster = function() asked = asked + 1 end
	check(calls(function() fire("DUEL_REQUESTED", "Fremd") end) == "" and asked > 0, "the guild isn't known yet: nobody is turned away")
	G.mates = mates
end
check(calls(function() fire("DUEL_REQUESTED", "Fremd") end) == "noduel" and calls(function() fire("DUEL_REQUESTED", "Berta") fire("DUEL_REQUESTED", "Carl") end) == "", "only strangers")

on("wear")
G.gear[1] = 20
fire("UPDATE_INVENTORY_DURABILITY")
check(Q.wear:IsShown() and Q.wear.text:GetText():find("20"), "worn")
Q.wear:Click()
G.gear[1] = 15
fire("UPDATE_INVENTORY_DURABILITY")
check(not Q.wear:IsShown(), "clicked away")
G.gear[1] = 0
fire("UPDATE_INVENTORY_DURABILITY")
check(Q.wear:IsShown(), "broken: once more")
G.gear[1] = 100
fire("UPDATE_INVENTORY_DURABILITY")
check(not Q.wear:IsShown(), "repaired")

-- ---- everyday ------------------------------------------------------------------------------------------------------------
on("loot")
G.lying = { { 1, 1 }, { 2, 1 } }
G.now = G.now + 5
local took = calls(function() fire("LOOT_READY", true) fire("LOOT_READY", true) end)
check(took == "take 2,take 1", "everything at once, and once: " .. took)
G.now = G.now + 5
check(calls(function() fire("LOOT_READY", false) end) == "", "only with automatic looting")

on("errors")
local function red(kind, text) return calls(function() fire("UI_ERROR_MESSAGE", kind, text) end) end
fire("PLAYER_REGEN_DISABLED")
check(not UIErrorsFrame.events.UI_ERROR_MESSAGE, "the game's own texts pause")
check(red(1, "Full") == "error Full" and red(2, "Not ready") == "", "important ones stay")
fire("PLAYER_REGEN_ENABLED")
check(UIErrorsFrame.events.UI_ERROR_MESSAGE and red(1, "Full") == "", "after the fight as ever")

on("pictures")
check(calls(function() fire("PLAYER_LEVEL_UP", 9) fire("ACHIEVEMENT_EARNED", 5, false) G.tick() end) == "picture", "one picture of both")
check(calls(function() fire("ACHIEVEMENT_EARNED", 5, true) G.tick() end) == "", "not of an old one")

-- ---- the best paid reward -------------------------------------------------------------------------------------------------
on("best")
G.q = { title = "Q", choices = { 1, 2, 3 }, gifts = {}, needs = {}, ready = true }
local item = C_Item.GetItemInfo
C_Item.GetItemInfo = function(id) return "Thing", nil, 1, 1, 1, "", "", 1, "", 1, id == 2 and 900 or 100 end
local function marked()
	G.quest("Reward")
	local found = 0
	for _, f in ipairs(W.frames) do if type(f.worth) == "table" and f.worth.GetText and f:IsShown() and (f.worth:GetText() or ""):find("best") then found = found + 1 end end
	return found
end
check(marked() == 1, "one reward is marked")
on()
check(marked() == 0, "not with the switch off")
C_Item.GetItemInfo = item

-- ---- restocking ----------------------------------------------------------------------------------------------------------
on("restock")
G.things[501], G.things[502] = G.things[5], G.things[1]
local ware = { name = "Candle", price = 10, stackCount = 5, numAvailable = -1, isPurchasable = true, hasExtendedCost = false }
function GetMerchantItemCostInfo() return 0 end
C_MerchantFrame.GetItemInfo = function() return ware end
function GetMerchantNumItems() return 1 end
function GetMerchantItemID() return 501 end
function GetMerchantItemLink() return 501 end
function GetMoney() return G.purse end
G.purse = 1000
K:RestockList()[1] = { id = 501, count = 48 }
G.carry[501] = 5
local function shop() return calls(function() fire("MERCHANT_SHOW") G.tick() end) end
local got = shop()
check(got == "buy 1 20,buy 1 20,buy 1 5", "43 missing, sold in fives, stacks of 20: " .. got)
G.tick()
check(not G.said("Restocked"), "nothing arrived (full bags): nothing is claimed")
G.purse = 25
check(shop() == "buy 1 10", "as much as the money allows")
G.purse, ware.numAvailable = 1000, 1
check(shop() == "buy 1 5", "as much as there is")
CanAffordMerchantItem = function() return true end
ware.numAvailable, ware.hasExtendedCost = -1, true
check(shop() == "", "never for other things than money")
ware.hasExtendedCost = false
G.carry[501] = 60
check(shop() == "", "enough there")

-- ---- the pages -----------------------------------------------------------------------------------------------------------
local O = {}
H.loadModule("KaelUI_Options", O)
O.window:Show()
O.Show("restock")
local page
for _, f in ipairs(W.frames) do if f.field and f.switch and f.list then page = f end end
check(page.list.rows[1].count:GetText() == "48", "the list shows what is wanted")
function GetCursorInfo() return "item", 502 end
function ClearCursor() G.calls[#G.calls + 1] = "clear" end
page.field:Click()
check(#K:RestockList() == 2 and K:RestockList()[1].id == 502, "dropped: on the list")
page.field:Click()
check(#K:RestockList() == 2, "only once")
page.list.rows[1].count:SetText("7")
page.list.rows[1].count:GetScript("OnTextChanged")(page.list.rows[1].count)
check(K:RestockList()[1].count == 7 and K:RestockList()[2].count == 48, "a new amount")
page.list.rows[1].off:Click()
check(#K:RestockList() == 1 and K:RestockList()[1].id == 501, "off the list")
page.switch:Click()
check(db.restock == false and page.switch.state == "off", "the same switch as on the other page")
O.Show("qol")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
