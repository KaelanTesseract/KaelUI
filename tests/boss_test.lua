-- Defeated bosses: when they are told, the records, the progress, every look; the game's banner stays away.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q = {}
local kind, dungeon, lock = "party", 33, {}
local list = { { "Rattle", false }, { "Süden", false }, { "Baron", false } }
GetInstanceInfo = function() return "Keep", kind, 1, "Normal", 5, 0, false, 329, 5, dungeon end
GetLFGDungeonNumEncounters = function(id) return id == 33 and #list or 0 end
GetLFGDungeonEncounterInfo = function(_, i) return list[i][1], 1, list[i][2] end
GetInstanceLockTimeRemaining = function() return 0, false, #lock, 0 end
GetInstanceLockTimeRemainingEncounter = function(i) return lock[i][1], 1, lock[i][2] end
strlenutf8 = strlenutf8 or function(s) return #s:gsub("[\128-\191]", "") end
BossBanner = CreateFrame("Frame")
BossBanner:RegisterEvent("BOSS_KILL")
H.loadModule("KaelUI_QoL", Q)
G.now = 100
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, fire = K:GetDB("Boss"), W.fireEvent
local function up() return Q.boss.stage ~= nil and Q.boss.stage:IsShown() end
local function note() return (Q.boss.stage.note:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function rows()
	local s = {}
	for _, row in ipairs(Q.boss.stage.rows) do if row[1]:IsShown() then s[#s + 1] = row[1]:GetText() .. "=" .. row[2]:GetText() end end
	return table.concat(s, ",")
end
local function fight(id, name, long, won)
	fire("ENCOUNTER_START", id, name, 1, 5)
	G.now = G.now + long
	fire("ENCOUNTER_END", id, name, 1, 5, won and 1 or 0)
end
check(not BossBanner:IsEventRegistered("BOSS_KILL"), "the game's banner stays away")
fight(1, "Rattle", 60, false)
check(not up(), "a lost fight: nothing")
fight(1, "Rattle", 222, true)
check(up() and Q.boss.stage.name:GetText() == "Rattle" and note() == "Defeated    Fight 3:42    1 of 3 bosses", "a victory: " .. note())
check(Q.boss.stage.pips[1]:IsShown() and Q.boss.stage.pips[3]:IsShown() and not Q.boss.stage.done:IsShown(), "three small bars, not the last")
W.update(1) W.update(9)
check(not up(), "it goes")
fire("BOSS_KILL", 1, "Rattle")
check(not up(), "the second event of the same victory is not told")
G.now = G.now + 60
fire("BOSS_KILL", 2, "Süden")
check(up() and note() == "Defeated    2 of 3 bosses", "only that event: no length: " .. note())
W.update(9)
db.look = "card"
fight(3, "Baron", 90, true)
check(rows() == "Fight=1:30,Best=1:30 new,Tries=1,Bosses=3 / 3" and Q.boss.stage.head:GetText() == "Dungeon completed", "the last: " .. rows())
W.update(9)
G.now = G.now + 60
fire("PLAYER_ENTERING_WORLD", false, false)
fight(1, "Rattle", 10, false) fight(1, "Rattle", 300, true)
check(rows() == "Fight=5:00,Best=3:42,Tries=2,Bosses=1 / 3", "another visit counts anew, the best stays: " .. rows())
W.update(9)
G.now = G.now + 60
fight(9, "Hidden", 30, true)
check(rows() == "Fight=0:30,Best=0:30 new,Tries=1", "a boss the game does not list: no count: " .. rows())
W.update(9)
kind, dungeon, lock = "raid", nil, { { "Ragnar", false }, { "Lucy", true } }
G.now = G.now + 60
fight(20, "Ragnar", 30, true)
check(rows():find("Bosses=2 / 2", 1, true) and Q.boss.stage.head:GetText() == "Raid completed", "a raid, by its lockout: " .. rows())
W.update(9)
kind = "none"
G.now = G.now + 60
fight(21, "World", 30, true)
check(not up(), "not outside")
kind = "raid"
db.time, db.progress = false, false
fight(22, "Lucy", 30, true)
check(rows() == "Tries=1", "without length and count: " .. rows())
db.time, db.progress = true, true
W.update(9)
-- its likeness: from whoever was met before
UnitExists = function(unit) return unit == "target" or unit == "nameplate1" end
UnitIsPlayer = function() return false end
local who = "Gorm"
UnitName = function() return who end
UnitGUID = function(unit) return unit == "player" and "Player-1-1" or "Creature-0-1-2-3-4711-00AB" end
local body, actor, finder = Q.boss.stage.body, Q.boss.stage.actor, Q.boss.stage.finder
local shows, found, camera
local box = { -1, -1, 0, 1, 1, 4 }
finder.ClearModel = function() found = nil end
finder.SetCreature = function(_, id) found = id * 10 end
finder.GetDisplayInfo = function() return found or 0 end
actor.ClearModel = function() shows = nil end
actor.SetModelByCreatureDisplayID = function(_, id) shows = id return true end
actor.GetActiveBoundingBox = function() return unpack(box) end
body.SetCameraPosition = function(_, x, y, z) camera = { x, y, z } end
local function settle() W.update(0.1) W.update(0.1) W.update(0.5) end
fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
UnitExists = function() return false end
fight(30, "Gorm", 30, true)
settle()
check(body:IsShown() and shows == 47110 and body.alpha > 0.7, "the boss itself: " .. tostring(shows))
W.update(9)
fire("PLAYER_ENTERING_WORLD", false, false)
G.now = G.now + 60
fight(30, "Gorm", 30, true)
settle()
check(shows == 47110, "known for good")
W.update(9)
fight(31, "Nobody", 30, true)
check(up() and not body:IsShown(), "unknown: the words alone")
W.update(9)
-- a raid keeps from us who it is: the look comes from the living boss, here from whom another player aims at
local hidden, loaded, aim = H.secret("Bandalar"), false, "party3target"
G.group = 5
UnitName, UnitGUID = function() return hidden end, function() return hidden end
UnitExists = function(unit) return unit == aim or unit == "target" end
UnitIsPlayer = function(unit) return unit == "target" end
UnitCanAttack, UnitIsBossMob = function(_, unit) return unit == aim end, function(unit) return unit == aim end
actor.SetModelByUnitCreatureDisplayID = function(_, unit) shows = unit return H.secret(true) end
actor.IsLoaded = function() return loaded end
G.now = G.now + 60
aim, shows = "nobody", nil
fire("ENCOUNTER_START", 40, "Bandalar", 1, 5)
check(shows == nil, "nobody aims at it yet")
aim = "party3target"
G.tick()
check(shows == "party3target" and body:IsShown() and body.alpha == 0 and not up(), "taken during the fight, unseen: " .. tostring(shows))
loaded = true
G.tick()
check(not body:IsShown(), "loaded: put away")
UnitExists = function() return false end
fire("ENCOUNTER_END", 40, "Bandalar", 1, 5, 1)
settle()
check(up() and body:IsShown() and shows == "party3target" and body.alpha > 0.7, "shown once it is defeated")
W.update(9)
check(not up() and not body:IsShown(), "both go")
-- a dungeon: who the boss is stays hidden and no unit is known as a boss, but its look is in our list
local listed = 0
for id, look in pairs(Q.BOSS_LOOKS) do
	listed = listed + 1
	check(id > 0 and look > 0, "a boss and its look: " .. id)
end
check(listed > 250, "the list: " .. listed)
UnitExists, UnitIsBossMob = function(unit) return unit == "target" end, function() return false end
UnitIsPlayer = function() return false end
G.now, shows = G.now + 60, nil
fire("ENCOUNTER_START", 2915, "Lady Sarevess", 1, 5)
G.tick()
check(shows == nil and not body:IsShown(), "nothing to look for during the fight")
fire("BOSS_KILL", 2915, "Lady Sarevess")
fire("ENCOUNTER_END", 2915, "Lady Sarevess", 1, 5, 1)
settle()
check(up() and body:IsShown() and shows == Q.BOSS_LOOKS[2915] and body.alpha > 0.7, "the boss of a dungeon: " .. tostring(shows))
W.update(9)
check(not up() and not body:IsShown(), "both go again")
UnitExists = function() return false end
G.now = G.now + 60
box = { H.secret(1), H.secret(1), H.secret(1), H.secret(1), H.secret(1), H.secret(1) }
UnitExists = function(unit) return unit == "boss1" end
fight(41, "Mystery", 30, true)
settle()
check(shows == "boss1" and body.alpha > 0.7, "its measures kept from us: seen all the same")
W.update(9)
box = { -1, -1, 0, 1, 1, 4 }
UnitExists = function() return false end
G.now = G.now + 60
DBM = { Mods = { { encounterId = 42, creatureId = 99 } } }
fight(42, "Known elsewhere", 30, true)
settle()
check(shows == 990, "known by another addon: " .. tostring(shows))
W.update(9)
DBM = nil
db.model = false
G.now = G.now + 60
fight(30, "Gorm", 30, true)
check(up() and not body:IsShown(), "without it if not wanted")
W.update(9)
db.model = true
db.look, db.modelSize = "lines", 1
K:ShowBossExample()
check(body.alpha == 0, "unseen until it is measured")
settle()
local near = camera[1]
check(camera[3] == 2 and body:GetHeight() == 460 and body.points[1][5] == 115 - 68 + 4, "looks at its middle, the feet on the line: " .. tostring(body.points[1][5]))
W.update(9)
box = { -10, -10, 0, 10, 10, 40 }
K:ShowBossExample()
settle()
check(math.abs(camera[1] / near - 10) < 0.01 and body.points[1][5] == 115 - 68 + 4, "ten times as big: ten times as far, so as high as the other")
W.update(9)
box = {}
K:ShowBossExample()
settle()
check(up() and body.alpha == 0, "no measures: the words alone")
W.update(9)
box = { -1, -1, 0, 1, 1, 4 }
for _, look in ipairs({ "haze", "lines", "cut", "band", "card" }) do
	db.look = look
	K:RedrawBoss()
	for _, whole in ipairs({ false, true }) do
		K:ShowBossExample(whole)
		for _ = 1, 30 do W.update(0.1) end
		check(body:IsShown() and shows == 11121, look .. ": with a boss")
		check(up() and (Q.boss.stage.done:IsShown() or false) == (whole and look ~= "card"), look .. (whole and ", the last" or ""))
		W.update(9)
		check(not up(), look .. " goes")
	end
end
db.on = false
K:RedrawBoss()
check(BossBanner:IsEventRegistered("BOSS_KILL"), "off: the game's banner again")
G.now = G.now + 60
fight(1, "Rattle", 30, true)
check(not up(), "off: nothing of ours")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
