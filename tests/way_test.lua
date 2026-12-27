-- The arrow to a quest and the way on the maps: which quest, which direction, how far, and what is drawn where.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q, at = {}, { 0, 0, 0, 0 }
function UnitPosition() if at then return unpack(at) end end
function GetPlayerFacing() return G.facing end
local inside, fight, cvar = false, false, false
function IsInInstance() return inside, inside and "party" or "none" end
function UnitAffectingCombat() return fight end
C_CVar = C_CVar or {}
local get = C_CVar.GetCVarBool
C_CVar.GetCVarBool = function(name) if name == "rotateMinimap" then return cvar end return get and get(name) end
Minimap = CreateFrame("Frame", nil, UIParent)
Minimap:SetSize(200, 200)
function GetMinimapShape() return "SQUARE" end
H.loadModule("KaelUI_QoL", Q)
G.facing, G.now = 0, 100
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, fire, way = K:GetDB("Way"), W.fireEvent, Q.way
local function near(a, b, by) return math.abs(a - b) < (by or 0.01) end
local function step(seconds) G.now = G.now + (seconds or 0.1) W.update(seconds or 0.1) end
local function look() fire("SUPER_TRACKING_CHANGED") G.tick() step() end
local function up() return way.holder:IsShown() end
look()
check(not up(), "no quest: no arrow")

-- Map 5: 1000 yards wide, 800 tall, its middle is 0, 0. x to the east, y to the south.
G.questsOn[5] = { { questID = 11, x = 0.4, y = 0.5 }, { questID = 12, x = 0.5, y = 0.25 } }
G.chosen = 11
look()
check(up() and way.texts.name.text == "Quest 11" and way.texts.far.text == "100 yd", "100 yards to the west: " .. tostring(way.texts.far.text))
check(near(way.turn, math.pi / 2), "it points to the left when one looks north: " .. tostring(way.turn))
G.facing = math.pi / 2
step()
check(near(way.turn, 0), "ahead when one looks there")
G.facing = math.pi
step()
check(near(way.turn, -math.pi / 2), "to the right when one looks south")
G.facing = 0
G.chosen = 12
look()
check(way.texts.far.text == "200 yd" and near(way.turn, 0), "the other one is in the north")

-- None chosen: the nearest of the list
G.chosen, G.watches = nil, { 12, 11 }
look()
check(way.texts.name.text == "Quest 11", "none chosen: the nearest of the list")
at = { 60, 0, 0, 0 }
look()
check(way.texts.name.text == "Quest 11", "no going back and forth when both are about as near")
at = { 150, 0, 0, 0 }
look()
check(way.texts.name.text == "Quest 12", "clearly nearer: that one")
at = { 0, 0, 0, 0 }
db.nearest = false
look()
check(not up(), "not wanted: no arrow without a choice")
db.nearest = true
look()
way.button.scripts.OnClick(way.button, "LeftButton")
check(G.chosen ~= nil and #G.errors == 0, "a click chooses the next of the list: " .. tostring(G.chosen))
local first = G.chosen
look()
way.button.scripts.OnClick(way.button, "LeftButton")
check(G.chosen ~= first, "and the one after that")
look()
way.button.scripts.OnClick(way.button, "RightButton")
step(2)
check(not up(), "right click: no arrow for this one")
look()
check(up(), "chosen again: it is back")

-- The game's own next step, a mark, another continent
G.chosen, G.steps[11] = 11, { 5, 0.5, 0.75 }
look()
check(near(math.abs(way.turn), math.pi) and way.texts.far.text == "424 yd", "first the next step, the whole way is told: " .. way.texts.far.text)
check(#way.trails.mini.pieces > 0 and way.trails.mini:IsShown(), "the way lies on the minimap")
G.steps[11] = nil
G.toMark, G.mark = true, { uiMapID = 5, position = CreateVector2D(0.5, 0.375) }
look()
check(way.texts.name.text == K.L["Your mark"] and way.texts.far.text == "100 yd", "a mark set on the map")
G.toMark = false
at = { 0, 0, 0, 1 }
look()
check(not up(), "on another continent: nothing")
at = { 0, 0, 0, 0 }
G.questsOn[5], G.questMap, G.questsOn[6] = {}, { [11] = 6 }, { { questID = 11, x = 0.3, y = 0.5 } }
look()
check(way.texts.far.text == "200 yd", "the quest is on another map: " .. way.texts.far.text)
G.questsOn[5] = { { questID = 11, x = 0.4, y = 0.5 }, { questID = 12, x = 0.5, y = 0.25 } }

-- Arrived, and how long it takes
at = { 0, 95, 0, 0 }
look()
check(way.texts.far.text == K.L["You are there"], "there")
at, G.inBlob = { 0, 40, 0, 0 }, true
look()
check(way.texts.far.text == K.L["In the quest's area"], "in its area")
G.inBlob = false
for i = 0, 20 do at = { 0, i * 2, 0, 0 } step(0.5) end
check(way.texts.far.text:find("0:1%d") ~= nil, "walking there, the time is told: " .. way.texts.far.text)
at = { 0, 0, 0, 0 }

-- The minimap: 200 yards from its middle to its edge, so a yard is half a unit
look()
local mini = way.trails.mini
local function spot(region) local p = region.points[1] return p[4], p[5] end
local x, y = spot(mini.ring)
check(mini.ring:IsShown() and near(x, -50) and near(y, 0), "the goal's ring: " .. x .. " " .. y)
local fine = true
for i = 1, mini.used do local px, py = spot(mini.pieces[i]) fine = fine and px <= 0 and px >= -50 and near(py, 0) end
check(fine and mini.used >= 3, "pearls between oneself and the goal: " .. mini.used)
cvar, G.facing = true, math.pi / 2
step()
x, y = spot(mini.ring)
check(near(x, 0) and near(y, 50), "the map turns with one: it is above")
cvar, G.facing = false, 0
at = { 0, -400, 0, 0 }
step()
check(not mini.ring:IsShown() and mini.tip:IsShown() and near(select(1, spot(mini.tip)), -94), "beyond the edge: a tip there")
function GetMinimapShape() return "ROUND" end
at = { -300, -200, 0, 0 }
step()
x, y = spot(mini.tip)
check(near(math.sqrt(x * x + y * y), 94), "a round map: at its rim")
at = { 0, 0, 0, 0 }
db.mini = "line"
K:RedrawWay()
step()
check(mini.straight == 1 and mini.lines[1].from and #G.errors == 0, "as a line")
db.mini = "none"
K:RedrawWay()
step()
check(not mini:IsShown() and up(), "not on the minimap")
db.mini = "beads"

-- The world map
WorldMapFrame = CreateFrame("Frame", nil, UIParent)
WorldMapFrame.ScrollContainer = CreateFrame("Frame", nil, WorldMapFrame)
local child = CreateFrame("Frame", nil, WorldMapFrame.ScrollContainer)
WorldMapFrame.ScrollContainer.Child = child
child:SetSize(1000, 800)
child:SetScale(0.5)
local shown = 5
function WorldMapFrame:GetMapID() return shown end
step()
local world = way.trails.world
x, y = spot(world.ring)
check(world:IsShown() and near(x, 400) and near(y, -400), "the goal on the world map: " .. x .. " " .. y)
check(world.used >= 2 and near(select(2, spot(world.pieces[1])), -400), "and the way to it")
shown = 99
step()
check(not world:IsShown(), "a map that is no place: nothing")
shown = 5
WorldMapFrame:Hide()
step()
check(not world:IsShown(), "map closed")

-- When it stays away
db.when, fight = "calm", true
fire("PLAYER_REGEN_DISABLED") G.tick() step()
check(not up() and not mini:IsShown(), "not in a fight")
fight = false
fire("PLAYER_REGEN_ENABLED") G.tick() step()
check(up(), "after it")
inside = true
look()
check(not up(), "a dungeon: the game tells no positions")
inside = false
at = nil
look()
check(not up() and #G.errors == 0, "no position: nothing")
at = { 0, 0, 0, 0 }
look()
db.on = false
K:RedrawWay()
check(not up() and not mini:IsShown(), "switched off")
db.on = true

-- Every look in every direction and colour
for _, name in ipairs({ "solid", "chevrons", "ring", "light", "band" }) do
	for _, color in ipairs({ "gold", "way", "class", "white", "blue" }) do
		db.look, db.color = name, color
		K:RedrawWay()
		for i = 0, 12 do G.facing = i * 0.55 step() end
	end
	check(up() and way.look == way.looks[name] and way.look:IsShown() and #G.errors == 0, "look: " .. name .. " " .. tostring(G.errors[1]))
end
for _, name in ipairs({ "beads", "arrows", "line" }) do db.mini = name K:RedrawWay() step() end
G.chosen, G.watches = nil, {}
look()
check(not up(), "all done: gone")
K:ShowWayExample()
step(1)
check(up() and way.texts.name.text == K.L["An example"] and #G.errors == 0, "the example: " .. tostring(G.errors[1]))
K:ShowWayExample()
step()
check(not up(), "and off again")
-- Another part of the addon leads to a place on a map.
C_Map.GetWorldPosFromMapPos = function(_, at) local x, y = at:GetXY() return 1, { GetXY = function() return 100 - y * 100, 100 - x * 100 end } end
K:LeadTo("flight1", "Gomm", 4711, 0.5, 0.5)
check(Q.way.Leads("flight1"), "to a place on a map")
K:LeadTo("flight1", "Gomm", 4711, 0.5, 0.5)
check(not Q.way.Leads("flight1") and #G.errors == 0, "and no longer: " .. tostring(G.errors[1]))

-- A ghost: to its body, before everything else.
local ghost, body = false, nil
function UnitIsGhost() return ghost end
function UnitIsDeadOrGhost() return ghost end
C_DeathInfo = { GetCorpseMapPosition = function(map) return map == 99 and body or nil end }
C_Map.GetBestMapForUnit = function() return 5 end
C_Map.GetMapInfo = function(map) return map == 5 and { mapType = 3, parentMapID = 99 } or map == 99 and { mapType = 2, parentMapID = 947 } or { mapType = 1, parentMapID = 0 } end
C_Map.GetWorldPosFromMapPos = function(_, spot) local x, y = spot:GetXY() return 0, { GetXY = function() return 400 - y * 800, 500 - x * 1000 end } end
at, G.facing = { 0, 0, 0, 0 }, 0
G.chosen = 11
look()
check(way.texts.name.text == "Quest 11", "alive: the quest")
ghost, body = true, CreateVector2D(0.5, 0.25)
local function change(event) fire(event) G.tick() step() end
change("PLAYER_ALIVE")
check(up() and way.texts.name.text == "Your corpse" and way.texts.far.text == "200 yd" and near(way.turn, 0), "a ghost: its body, told by the continent: " .. tostring(way.texts.far.text))
way.Next()
look()
check(way.texts.name.text == "Your corpse", "a click changes nothing there")
db.on, db.when, fight = false, "calm", true
change("PLAYER_REGEN_DISABLED")
check(up(), "also with the arrow off for quests")
way.Quiet()
step()
check(not up(), "the right button puts it away")
ghost = false
change("PLAYER_UNGHOST")
check(not up(), "alive again")
ghost, fight = true, false
change("PLAYER_ALIVE")
check(up(), "dead once more: there again")
C_DeathInfo.GetCorpseMapPosition = function(map) if map == 5 then error("no such map") end return map == 99 and body or nil end
change("PLAYER_ALIVE")
check(up() and way.texts.name.text == "Your corpse" and #G.errors == 0, "a map that stops with an error: the next one is asked " .. tostring(G.errors[1]))
body = CreateVector2D(1.4, 0.2)
change("PLAYER_ALIVE")
check(way.texts.name.text == "The nearest dungeon", "a place beside the map is none: " .. tostring(way.texts.name.text))
at = { 0, -100, 0, 0 }
change("PLAYER_DEAD")
at = { 0, 0, 0, 0 }
change("PLAYER_ALIVE")
check(up() and way.texts.far.text == "100 yd" and near(way.turn, -math.pi / 2), "the game tells nothing: where one died " .. tostring(way.texts.far.text))
local number = 7777
GetInstanceInfo = function() return "Deeps", "raid", 1, "", 10, 0, false, number end
ghost, at = false, { 50, 0, 0, 0 }
way.Note()
way.Note()
inside, at = true, nil
way.Note()
change("PLAYER_DEAD")
ghost, inside, at = true, false, { 0, 0, 0, 0 }
way.Note()
change("PLAYER_ALIVE")
check(up() and way.texts.far.text == "50 yd", "died in a dungeon: its door " .. tostring(way.texts.far.text))
local mine = K:GetShared("Deaths")[UnitGUID("player")]
local function yards() change("PLAYER_ALIVE") return math.floor(way.whole or tonumber((way.texts.far.text or ""):match("%d+")) or -1) end
number, mine.inside, mine.door, at = 3052, 3052, nil, { 6630, -4350, 0, 1 }
check(up() and yards() > 300 and yards() < 600 and way.texts.name.text == "Your corpse", "the Barrow Deeps, door not seen: the known way in, the nearer one " .. yards())
mine.door = { n = 0, w = 0, cont = 0 }
check(yards() > 300 and yards() < 600, "called there from far away: the known way in all the same " .. yards())
mine.door = { n = 6630, w = -4300, cont = 1 }
check(yards() == 50, "went in on foot: there " .. yards())
mine.inside, mine.door, mine.n = nil, nil, nil
check(yards() > 300 and way.texts.name.text == "The nearest dungeon", "nothing known at all: the nearest dungeon " .. yards())
at = { 0, 0, 0, 0 }
ghost = false
change("PLAYER_UNGHOST")
ghost = true
body = nil
at = { 0, 0, 0, 77 }
change("PLAYER_ALIVE")
at = { 0, 0, 0, 0 }
check(not up(), "the body unknown and quests off: nothing")
db.on, db.corpse, body = true, false, CreateVector2D(0.5, 0.25)
look()
check(way.texts.name.text == "Quest 11" and #G.errors == 0, "switched off: the quest " .. tostring(G.errors[1]))
G.finish()
