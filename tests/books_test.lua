-- The library books: which are missing on this character, when the card comes and goes, and where its button leads.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q, at = {}, { 0, 0, 0, 0 }
function UnitPosition() if at then return unpack(at) end end
function GetPlayerFacing() return 0 end
local inside, fight, air = false, false, false
function IsInInstance() return inside, inside and "party" or "none" end
function UnitAffectingCombat() return fight end
function UnitOnTaxi() return air end
local flagged, bags, sounds = {}, {}, 0
C_QuestLog.IsQuestFlaggedCompleted = function(id) return flagged[id] or false end
C_Item.GetItemCount = function(id) return bags[id] or 0 end
C_Item.GetItemIconByID = function(id) return id end
local names, loads = {}, 0
C_Item.GetItemNameByID = function(id) return names[id] end
C_Item.RequestLoadItemDataByID = function() loads = loads + 1 end
C_Map.GetMapInfo = function(id) return { mapType = 3, name = "Map " .. id, parentMapID = 0 } end
SOUNDKIT = SOUNDKIT or {}
SOUNDKIT.MAP_PING = 3175
function PlaySound() sounds = sounds + 1 end
-- Each map its own piece of land: 1000 by 1000 yards, 10000 apart to the north; those above 1438 on the other continent.
C_Map.GetWorldPosFromMapPos = function(map, p) return map > 1437 and map < 1453 and 1 or 0, CreateVector2D(map * 10000 - p.y * 1000, -p.x * 1000) end
C_CVar = C_CVar or {}
C_CVar.GetCVarBool = C_CVar.GetCVarBool or function() return false end
Minimap = CreateFrame("Frame", nil, UIParent)
Minimap:SetSize(200, 200)
function GetMinimapShape() return "SQUARE" end
H.loadModule("KaelUI_QoL", Q)
G.now = 100
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, fire, books, way = K:GetDB("Books"), W.fireEvent, Q.books, Q.way
local function step(seconds) G.now = G.now + (seconds or 1.1) W.update(seconds or 1.1) end
local function stand(map, x, y, south) at = { map * 10000 - y * 10 - (south or 0), -x * 10, 0, map > 1437 and map < 1453 and 1 or 0 } step() end
local function up() return books.card:IsShown() end
local function bagged() fire("BAG_UPDATE_DELAYED") G.now = G.now + 1 G.tick() step() end

-- the list itself
local ids, quests = {}, {}
for _, book in ipairs(Q.BOOKS) do
	check(not ids[book[1]] and not quests[book[2]], "twice in the list: " .. book[6])
	ids[book[1]], quests[book[2]] = true, true
	check(book[4] > 0 and book[4] < 100 and book[5] > 0 and book[5] < 100 and book[3] >= 1411 and book[3] <= 1458, "a place on a map: " .. book[6])
	local spot = books.Where(book)
	check(spot and spot.hint and #spot.hint > 0, "it is said how to spot it: " .. book[6])
end
check(#Q.BOOKS == 38, "38 books: " .. #Q.BOOKS)

step()
check(not up(), "nothing near: no card")
stand(1429, 65.4, 70.1, 250)
check(not up(), "250 yards away: too far")
stand(1429, 65.4, 70.1, 150)
check(up() and books.card.name.text == "Archmage Theocritus' Research Journal" and books.card.note.text:find("150 yd", 1, true), "150 yards: " .. tostring(books.card.note.text))
check(sounds == 1 and loads == 1, "one sound, its name asked for once")
names[203755] = "Das Tagebuch"
stand(1429, 65.4, 70.1, 240)
check(up() and sounds == 1 and books.card.name.text == "Das Tagebuch", "a few yards more: it stays, in the game's language")
stand(1429, 65.4, 70.1, 260)
check(not up(), "far: it goes")

stand(1429, 65.4, 70.1, 50)
fight = true
fire("PLAYER_REGEN_DISABLED")
check(not up(), "a fight sends it away at once")
step()
check(not up(), "and keeps it away")
fight = false
step()
check(up(), "after it the card is back")
for _, set in ipairs({ function(v) inside = v end, function(v) air = v end, function(v) G.dead = v end }) do
	set(true) step()
	check(not up(), "not in a dungeon, on a flight, dead")
	set(false) step()
	check(up(), "back again")
end

-- the button
K:GetDB("Way").on = false
K:RedrawWay()
books.card.go:Click()
step(0.1)
check(not up() and way.holder:IsShown() and way.texts.name.text == "Das Tagebuch", "the arrow leads there, also when it is off for quests")
stand(1429, 65.4, 70.1, 100)
check(not up() and way.holder:IsShown(), "on the way: no card")
bags[203755] = 1
bagged()
check(not way.holder:IsShown() and not up(), "taken: the arrow goes")
check(books.State(Q.BOOKS[1]) == "carried", "it counts as carried")
bags[203755] = 0
check(books.State(Q.BOOKS[1]) == "carried", "in a closed bank it still does")
flagged[79092] = true
check(books.State(Q.BOOKS[1]) == "handed", "handed in")

-- another character has nothing of it
flagged[79092] = nil
local me = UnitGUID
UnitGUID = function(unit) if unit == "player" then return "Player-1-OTHER" end return me(unit) end
check(books.State(Q.BOOKS[1]) == nil, "for another character it is still missing")
UnitGUID = me

-- the same book in two places
stand(1432, 35.6, 48.9, 20)
check(up() and books.card.note.text:find("20 yd", 1, true), "the second place of a book")
flagged[79093] = true
step()
check(not up(), "handed in: neither place tells it")

-- not now
stand(1436, 45.4, 70.5, 30)
check(up(), "the next book")
books.card.off:Click()
step()
check(not up(), "sent away: it stays away")

flagged[79092] = true
-- the list of the settings
local list, have = K:ListBooks()
check(#list == 38 and have == 2, "two of 38: " .. have)
check(list[1].book[1] == 209845 and list[1].far and list[1].zone == "Map 1436", "the nearest missing one first")
check(list[38].state and list[37].state and not list[36].state, "those one has at the end")
local far
for _, it in ipairs(list) do if it.book[3] == 1442 then far = it end end
check(far.far == nil and K:GoToBook(far.book) == false and not way.holder:IsShown(), "no way to another continent")
check(K:GoToBook(list[1].book) == true, "one that was sent away can be chosen")
step(0.1)
check(way.holder:IsShown(), "the arrow shows it")
G.chosen = nil
way.Quiet()
check(not way.holder:IsShown(), "a right click on the arrow ends it")
K:GoToBook(list[1].book)
G.questsOn[5] = { { questID = 11, x = 0.4, y = 0.5 } }
G.chosen = 11
fire("SUPER_TRACKING_CHANGED")
G.tick()
step(0.1)
check(not way.holder:IsShown(), "a quest chosen later takes over (its arrow is off)")

-- the overview
fire("SUPER_TRACKING_CHANGED") G.chosen = nil G.tick()
function GetCursorPosition() return 500, 500 end
K:PickBook()
check(books.pick:IsShown() and #books.pickRows == 38, "the overview shows all 38")
local first, last = books.pickRows[1], books.pickRows[38]
check(first.it.state == nil and first.far.text:find("yd") and last.it.state and last.tick.alpha ~= 0 and last.far.text == "Handed in", "the missing with their way, those one has ticked: " .. tostring(last.far.text))
check(books.pick.count.text == "2 of 38 collected on this character", "and how many: " .. tostring(books.pick.count.text))
first:GetScript("OnEnter")(first)
last:Click()
check(books.pick:IsShown() and not way.holder:IsShown(), "a click on one that is there does nothing")
local target = first.it.book
first:Click()
step(0.1)
check(not books.pick:IsShown() and way.holder:IsShown(), "a click on a missing one: the arrow, and the card goes")
K:PickBook()
local led
for _, row in ipairs(books.pickRows) do if row.it.leads then led = row end end
check(led and led.it.book == target and led.far.text == "On the way", "it is marked in the overview")
led:Click()
check(books.pick:IsShown() and not way.holder:IsShown() and led.far.text ~= "On the way", "a second click ends the way")
for _, row in ipairs(books.pickRows) do if row.it.book[3] == 1442 then row:Click() end end
check(books.pick:IsShown() and not way.holder:IsShown(), "another continent: it says so")
fire("PLAYER_REGEN_DISABLED")
check(not books.pick:IsShown(), "a fight closes it")

-- off, and the example
db.on = false
K:RedrawBooks()
stand(1431, 16.7, 28.5, 10)
check(not up() and not books.runner:IsShown(), "off: nothing runs")
K:ShowBookExample()
step()
check(up(), "the example shows even so")
books.card.go:Click()
check(not up(), "its button ends it")
at = nil
db.on = true
K:RedrawBooks()
step()
check(not up() and #G.errors == 0, "no position: nothing, no error " .. tostring(G.errors[1]))
G.finish()
