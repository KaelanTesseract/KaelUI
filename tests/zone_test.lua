-- The names of zones: when they come, what they say, in every look; the game's own stay away.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q = {}
UnitOnTaxi = function() return G.taxi or false end
H.loadModule("KaelUI_QoL", Q)
G.area, G.spot, G.land = "Moor", "Camp", "contested"
G.now = 100
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, fire = K:GetDB("Zone"), W.fireEvent
local function stage() return Q.zone.stage end
local function up() return stage() ~= nil and stage():IsShown() end
local function spelt()
	local s = ""
	for i = 1, Q.zone.letters.shown do s = s .. Q.zone.letters[i]:GetText() end
	return s
end
local function go(area, spot, event)
	G.area, G.spot = area, spot
	fire(event or "ZONE_CHANGED")
	fire("ZONE_CHANGED_INDOORS")
	G.tick()
end
check(not ZoneTextFrame:IsEventRegistered("ZONE_CHANGED") and not ZoneTextFrame:IsEventRegistered("ZONE_CHANGED_NEW_AREA"), "the game's own words stay away")
fire("PLAYER_ENTERING_WORLD", false, true)
G.tick()
check(not up(), "a reload: nothing")
go("Düster", "Mühle", "ZONE_CHANGED_NEW_AREA")
check(up() and spelt() == "Düster", "a new zone: " .. spelt())
check(stage().place:GetText() == "Mühle" and stage().land:GetText() == "Contested Territory", "the place and whose land: " .. tostring(stage().land:GetText()))
go("Düster", "Brücke")
check(spelt() == "Düster", "a place does not push the zone's name away")
W.update(0.5) W.update(1) W.update(6)
check(not up(), "it goes")
go("Düster", "Hof")
check(up() and spelt() == "Hof" and not stage().land:IsShown() and not stage().place:IsShown(), "a place: only its name")
W.update(9)
go("Düster", "") W.update(9)
go("Düster", "Hof")
check(not up(), "not the same place again at once")
G.now = G.now + 60
go("Düster", "") go("Düster", "Hof")
check(up(), "but later")
W.update(9)
G.taxi = true
go("Düster", "Wald")
check(not up(), "no places in flight")
G.taxi = false
db.places = false
go("Düster", "See")
check(not up(), "no places if not wanted")
db.places = true
G.toasts = true
go("Heide", "Heide")
check(not up(), "the game's message goes first")
G.toasts = false
G.tick()
check(up() and spelt() == "Heide" and not stage().place:IsShown(), "then the zone; a place of the same name is left out")
G.land, G.owner = "hostile", "Horde"
go("Steppe", "")
check(stage().land:GetText() == "Horde Territory", "whose: " .. tostring(stage().land:GetText()))
G.land, G.owner = nil, nil
go("Höhle", "")
check(up() and not stage().land:IsShown(), "nobody's")
for _, look in ipairs({ "haze", "line", "card", "film", "band" }) do
	db.look = look
	K:RedrawZone()
	K:MoveZoneHome()
	check(Q.zone.holder:GetFrameStrata() == (look == "card" and "HIGH" or "MEDIUM"), look .. ": the right height")
	for _, small in ipairs({ false, true }) do
		K:ShowZoneExample(small)
		for _ = 1, 30 do W.update(0.1) end
		check(up() and (look == "haze" or stage().name:IsShown()), look .. (small and ", a place" or ""))
		W.update(9)
		check(not up(), look .. " goes")
	end
end
db.on = false
K:RedrawZone()
check(ZoneTextFrame:IsEventRegistered("ZONE_CHANGED") and ZoneTextFrame:IsEventRegistered("ZONE_CHANGED_NEW_AREA"), "off: the game's own again")
go("Moor", "Camp")
check(not up(), "off: nothing of ours")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
