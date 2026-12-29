-- The rares: when one is told, what the card shows, where the arrow leads, and the way from place to place.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q, at, here = {}, { 0, 0, 0, 0 }, 1438
function UnitPosition() return unpack(at) end
function GetPlayerFacing() return 0 end
function IsInInstance() return false, "none" end
function UnitAffectingCombat() return false end
C_Map.GetMapInfo = function(id) return { mapType = 3, name = "Map " .. id, parentMapID = 0 } end
C_Map.GetBestMapForUnit = function() return here end
C_Map.GetWorldPosFromMapPos = function(map, p) return map > 1437 and map < 1453 and 1 or 0, CreateVector2D(map * 10000 - p.y * 1000, -p.x * 1000) end
C_Map.GetPlayerMapPosition = function(map) return CreateVector2D(-at[2] / 1000, (map * 10000 - at[1]) / 1000) end
C_CVar = C_CVar or {}
C_CVar.GetCVarBool = C_CVar.GetCVarBool or function() return false end
Enum.UIMapType = Enum.UIMapType or { Zone = 3 }
Minimap = CreateFrame("Frame", nil, UIParent)
Minimap:SetSize(200, 200)
function GetMinimapShape() return "SQUARE" end
local sounds, marks = 0, {}
SOUNDKIT = SOUNDKIT or {}
SOUNDKIT.RAID_WARNING = 8959
function PlaySound() sounds = sounds + 1 end
local units = {}
function UnitExists(unit) return units[unit] ~= nil or unit == "player" end
function UnitClassification(unit) return units[unit] and units[unit].rank or "normal" end
function UnitName(unit) return units[unit] and units[unit].name or "Me" end
function UnitGUID(unit) return units[unit] and units[unit].guid or "Player-1-1" end
function UnitIsDead(unit) return units[unit] and units[unit].dead or false end
function UnitPlayerControlled(unit) return units[unit] and units[unit].pet or false end
local plate = CreateFrame("Frame", nil, UIParent)
function plate:IsForbidden() return false end
C_NamePlate = { GetNamePlateForUnit = function(unit) return units[unit] and plate end }
C_VignetteInfo = { GetVignettes = function() return marks end, GetVignettePosition = function(mark) return mark.at end,
	GetVignetteInfo = function(mark) return { name = mark.name, objectGUID = mark.guid, isDead = false } end }
NpcDB = { name = function() end, minLevel = function(id) return id == 14431 and 8 or 0 end, maxLevel = function() return 9 end,
	spawns = function(id) if id == 14431 then return { [141] = { { 36, 38 }, { 60, 60 }, { -1, -1 } }, [99999] = { { 5, 5 } } } end end }
local child, open = CreateFrame("Frame", nil, UIParent), 1438
child:SetSize(1000, 700)
WorldMapFrame = WorldMapFrame or CreateFrame("Frame", nil, UIParent)
WorldMapFrame.ScrollContainer = { Child = child }
function WorldMapFrame:GetMapID() return open end
H.loadModule("KaelUI_QoL", Q)
G.now = 100
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local fire, rares, way = W.fireEvent, Q.rares, Q.way
local card, sign = rares.card, rares.sign
local SHELDA = 14431
local function step(seconds) G.now = G.now + (seconds or 1.1) W.update(seconds or 1.1) end
local function stand(map, x, y) at, here = { map * 10000 - y * 10, -x * 10, 0, map > 1437 and map < 1453 and 1 or 0 }, map step() end
local function rare(id, more, extra)
	local it = { rank = "rare", name = "Fury", guid = "Creature-0-1-1-1-" .. id .. "-" .. more }
	for key, value in pairs(extra or {}) do it[key] = value end
	return it
end
local function come(unit, it) units[unit] = it fire("NAME_PLATE_UNIT_ADDED", unit) end
local function go(unit) units[unit] = nil fire("NAME_PLATE_UNIT_REMOVED", unit) end

-- the list
local count = 0
for id, it in pairs(Q.RARES) do
	count = count + 1
	check(type(it[1]) == "string" and it[2] > 0 and type(it[3]) == "boolean", "a whole entry: " .. id)
	for _, spot in ipairs(it[4] or {}) do check(#spot == 3 and spot[2] >= 0 and spot[2] <= 100 and spot[3] >= 0 and spot[3] <= 100, "a place: " .. id) end
end
check(count > 480, "all rares: " .. count)
check(Q.AREAS[141] == 1438, "Teldrassil is known")
check(#rares.Spots(SHELDA) == 2, "its own place and the one of the other addon count once, sentinels and unknown areas not: " .. #rares.Spots(SHELDA))

-- on the map
local function stars() local n = 0 for _, one in ipairs(rares.signs) do if one:IsShown() then n = n + 1 end end return n end
step()
local star
for _, one in ipairs(rares.signs) do if one:IsShown() and one.id == SHELDA then star = star or one end end
check(stars() >= 2 and star, "stars on the map: " .. stars())
stand(1438, 80, 80)
star:Click()
check(way.Leads("rare" .. SHELDA), "a click sends the arrow")
star:Click()
check(not way.Leads("rare" .. SHELDA), "a second one ends it")
star:GetScript("OnEnter")(star)
star:GetScript("OnLeave")(star)
open = 5
step()
check(stars() == 0, "none on a map without rares")
open = 1438
K:GetDB("Rares").map = false
step()
check(stars() == 0, "switched off")
K:GetDB("Rares").map = true

-- in sight
stand(1438, 10, 10)
come("nameplate1", rare(1, "a", { rank = "elite" }))
come("nameplate2", rare(2, "b", { pet = true }))
come("nameplate3", rare(3, "c", { dead = true }))
check(not card:IsShown() and sounds == 0, "no elites, no pets, no corpses")
stand(1438, 33, 38)
come("nameplate4", rare(SHELDA, "d"))
check(card:IsShown() and sounds == 1 and card.name.text == "Fury" and card.rank.text:find("8–9", 1, true), "it is told, with its level")
check(card.body.display == Q.RARES[SHELDA][2], "in 3D")
check(sign:IsShown() and sign:GetParent() == plate, "the sign is over its head")
check(way.Leads("rare" .. SHELDA), "the arrow leads to the known place close by")
fire("PLAYER_TARGET_CHANGED")
come("nameplate4", units.nameplate4)
check(sounds == 1, "told once")
stand(1438, 35, 38)
check(not way.Leads("rare" .. SHELDA), "right in front of it: no arrow")
go("nameplate4")
check(not sign:IsShown() and card:IsShown(), "out of sight: the sign goes, the card stays")
stand(1438, 50, 38)
check(way.Leads("rare" .. SHELDA) and card.note.text:find("yd"), "the arrow leads back")
come("nameplate7", rare(SHELDA, "d"))
check(sounds == 1 and sign:IsShown() == false, "the same again is not told")
step()
check(sign:IsShown(), "but has its sign again")
units.nameplate7.dead = true
step()
check(not card:IsShown() and not sign:IsShown() and not way.Leads("rare" .. SHELDA), "dead: all goes")
check(K:GetShared("rares")[SHELDA].dead ~= nil and #K:GetShared("rares")[SHELDA].places == 1, "remembered")
go("nameplate7")
step(200)
come("nameplate8", rare(SHELDA, "e"))
check(sounds == 2, "a new one of the kind is told")
rares.Close()
check(not card:IsShown() and not way.Leads("rare" .. SHELDA), "closed")
step()
check(not card:IsShown() and not rares.runner:IsShown(), "and stays so, nothing runs")
go("nameplate8")

-- one nobody knows, and one out of sight for long
come("nameplate1", rare(999999, "f", { name = "New one", rank = "rareelite" }))
check(card:IsShown() and card.body.unit == "nameplate1", "not in the list: its look comes from the unit")
go("nameplate1")
step(181)
step()
check(not card:IsShown(), "gone for three minutes: the card goes")

-- the game's marks
marks = { { guid = "Creature-0-1-1-1-259398-aa", name = "Delanea", at = { x = 0.9, y = 0.9 } }, { guid = "GameObject-0-1-1-1-5-aa", name = "Chest", at = { x = 0, y = 0 } } }
fire("VIGNETTES_UPDATED")
check(card:IsShown() and card.name.text == "Delanea" and way.Leads("rare259398"), "a mark on the minimap: told, and the arrow goes to its place")
rares.Close()
marks = {}

-- looking for one
stand(1438, 10, 38)
check(K:GoToRare(SHELDA) and way.Leads("rare" .. SHELDA), "the arrow leads to its nearest place")
stand(1438, 35.8, 38.8)
check(way.Leads("rare" .. SHELDA), "not there: on to the next")
stand(1438, 50, 38)
stand(1438, 60, 60)
stand(1438, 33, 38)
step()
check(not way.Leads("rare" .. SHELDA), "all seen: the arrow goes")
check(K:GoToRare(SHELDA) and K:GoToRare(SHELDA) and not way.Leads("rare" .. SHELDA), "a second click ends it")
stand(1429, 10, 10)
check(K:GoToRare(SHELDA) == false, "another continent: no way")
local list, seen = K:ListRares()
check(#list > 50 and seen >= 2 and list[1].far, "the list: " .. #list .. ", " .. seen)
for i = 2, #list do check((list[i - 1].far or math.huge) <= (list[i].far or math.huge), "the nearest first") end

-- without the other addon, switched off, the example
NpcDB = nil
check(not K:HasRareData() and #rares.Spots(259398) > 0, "it works alone")
K:GetDB("Rares").on = false
come("nameplate1", rare(SHELDA, "z"))
check(not card:IsShown(), "off: nothing is told")
K:ShowRareExample()
check(card:IsShown(), "the example")
card.go:Click()
check(not card:IsShown(), "goes with a click")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
