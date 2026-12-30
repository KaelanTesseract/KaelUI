-- The totem radar: where totems were set down, who is in reach, every look, and when it stays away.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q, S = {}, H.secret
local at, mates, standing, hidden = { 1000, 500, 0, 1 }, {}, {}, false
function UnitClass(unit) if unit == "player" then return "Shaman", "SHAMAN" end return "Priest", "PRIEST" end
function UnitExists(unit) return unit == "player" or mates[unit] ~= nil end
function UnitPosition(unit) local p = unit == "player" and at or mates[unit] if p then return unpack(p) end end
function GetTotemDuration(slot) return standing[slot] and {} or nil end
function GetTotemInfo(slot)
	local t = standing[slot]
	if hidden then return S(true), S("T"), S(t.start), S(120), S(9), S(1), S(t.id) end
	return true, "T", t.start, 120, 9, 1, t.id
end
RAID_CLASS_COLORS.PRIEST = RAID_CLASS_COLORS.PRIEST or { r = 1, g = 1, b = 1 }
local words = { [1] = "Repeatedly attacks an enemy within 20 yards.", [2] = "Lasts 2 min, Gruppenmitglieder im Umkreis von 25 Metern.", [3] = "Heals.", [4] = "Party members within 20 yards." }
C_Spell.GetSpellDescription = function(id) return words[id] end
C_Spell.GetSpellTexture = function() return 9 end
local moving, cvars, fight = false, { nameplateShowFriendlyPlayerMinions = "1" }, false
local auras = {} -- number -> { name, kind, ends }
function IsPlayerMoving() return moving end
function GetUnitSpeed() return S(7) end
C_CVar = C_CVar or {}
C_CVar.SetCVar = function(name, value) cvars[name] = value end
C_Spell.GetSpellName = function(id) return ({ [5] = "Grace of Air Totem", [6] = "Tremor Totem" })[id] end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetUnitAuraInstanceIDs = function() local ids = {} for id in pairs(auras) do ids[#ids + 1] = id end return ids end
C_UnitAuras.IsAuraFilteredOutByInstanceID = function(_, id, filter) return filter == "HELPFUL|PLAYER" and auras[id].kind ~= "own" end
C_UnitAuras.GetAuraDataByAuraInstanceID = function(_, id)
	local own = auras[id]
	if fight then return { name = S(own.name), expirationTime = S(own.ends) } end
	return { name = own.name, expirationTime = own.ends }
end
C_Spell.GetSpellCooldown = C_Spell.GetSpellCooldown or function() end
C_SpellBook = C_SpellBook or {}
C_SpellBook.IsSpellKnown = function() return false end
H.loadModule("KaelUI_QoL", Q)
G.facing, G.now = 0, 100
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, fire, R = K:GetDB("Radar"), W.fireEvent, Q.radar
fire("PLAYER_ENTERING_WORLD", true, false)
local function up() return R.stage ~= nil and R.stage:IsShown() end
local function near(a, b) return math.abs(a - b) < 0.01 end
local function set(slot, id, start)
	standing[slot] = { id = id, start = start }
	fire("PLAYER_TOTEM_UPDATE", slot)
end
local function spot(region) local p = region.points[1] return p[4], p[5] end
check(not up(), "no totem: nothing")
G.now = 110
set(1, 1, 110)
check(up(), "a totem: the radar")
local t = R.totems[1]
check(near(t.n, 1000 + math.sqrt(2)) and near(t.w, 500 + math.sqrt(2)), "the fire totem stands to the left in front")
check(t.reach == 20, "its reach is in the spell's text")
set(2, 2, 110)
set(3, 3, 110)
check(R.totems[2].reach == 25 and R.totems[3].reach == 30, "in German too; thirty if the text says nothing")
local round = R.stage.round
local signs, areas, plate = round.signs, round.areas, R.stage.plate
local function color(region) local c = region.vertexColor return c[1] .. " " .. c[2] .. " " .. c[3] end
local function is(region, key) local r, g, b = K.Style.Color(key) return color(region) == r .. " " .. g .. " " .. b end
check(areas[1].line:IsShown() and not areas[2].line:IsShown() and near(areas[1].line:GetWidth(), 25 * 2 * 95 / 40), "one area for all: the smallest reach of those that help")
check(is(areas[1].line, "cloud") and not plate:IsShown(), "in reach")
local x, y = spot(signs[1])
check(x < -8 and y > 8, "the fire totem's sign to the left in front")
at = { 1000, 522, 0, 1 } -- (22 yards to the west)
W.update(0.2)
check(is(areas[1].line, "cloud") and not plate:IsShown(), "only the attacking totem is too far: that does not matter")
at = { 1000, 528, 0, 1 }
W.update(0.2)
check(is(areas[1].line, "bad") and plate:IsShown() and plate.text:GetText() == "29 yd", "out of reach, and how far it is: " .. tostring(plate.text:GetText()))
x, y = spot(areas[1].line)
check(x > 0 and math.abs(y) < 5, "it lies to the east: at the right, looking north")
G.facing = math.pi / 2 -- (looking west)
W.update(0.2)
x, y = spot(areas[1].line)
check(y < 0 and math.abs(x) < 5, "looking west it lies behind")
db.turns = false
W.update(0.2)
x, y = spot(areas[1].line)
check(x > 0 and math.abs(y) < 5 and near(round.me.rotation, math.pi / 2), "north up: the map stays, the arrow turns")
db.turns = true
fire("PLAYER_TOTEM_UPDATE", 1)
check(R.totems[1] == t, "the same totem told again stays where it is")
at = { 1000, 900, 0, 1 }
W.update(0.2)
x, y = spot(signs[1])
check(math.sqrt(x * x + y * y) <= 92, "far away: at the rim")
at, G.facing = { 1000, 560, 0, 1 }, 0
set(4, 4, 111)
W.update(0.2)
check(areas[2].line:IsShown() and is(areas[1].line, "bad") and is(areas[2].line, "cloud"), "one set elsewhere has its own area")
standing[4] = nil
fire("PLAYER_TOTEM_UPDATE", 4)
W.update(0.2)
check(not areas[2].line:IsShown() and not signs[4]:IsShown(), "it is gone")
mates.party1, mates.party2, mates.party3 = { 1005, 500, 0, 1 }, { 1000, 540, 0, 1 }, { 1000, 500, 0, 2 }
at = { 1000, 500, 0, 1 }
W.update(0.2)
local dots = round.mates
check(dots[1]:IsShown() and dots[1].vertexColor[4] == 1 and dots[2].vertexColor[4] < 1 and not dots[3]:IsShown() and not dots[4]:IsShown(), "one in reach, one not, one elsewhere")
db.mates, db.reach = false, false
W.update(0.2)
check(not dots[1]:IsShown() and not areas[1].line:IsShown() and signs[1]:IsShown(), "without the group and the reach")
db.mates, db.reach = true, true
for _, look in ipairs({ "compass", "arcs", "sonar", "light", "row", "glass" }) do
	db.look = look
	K:RedrawRadar()
	W.update(0.2)
	check(#G.errors == 0 and up() and round:IsShown() == (look ~= "row") and R.stage.cells[1]:IsShown() == (look == "row") and not R.stage.cells[4]:IsShown(), look .. ": " .. tostring(G.errors[1]))
	check(round.arcs[1][1]:IsShown() == (look == "arcs") and round.beam:IsShown() == (look == "sonar") and round.winds[1]:IsShown() == (look == "compass"), look .. ": only its own parts")
end
db.look = "arcs"
K:RedrawRadar()
G.now = 170 -- (half of the 120 seconds)
W.update(0.2)
local arc = round.arcs[2]
check(is(arc[10], "earth") and not is(arc[11], "earth") and not is(round.arcs[4][1], "air"), "half the time: half the arc; no air totem: none")
at = { 1000, 528, 0, 1 }
W.update(0.2)
check(is(arc[10], "bad") and is(round.arcs[1][1], "fire"), "the arc of the one out of reach is red, not the attacking one's")
db.look = "glass"
K:RedrawRadar()
hidden, G.facing = true, math.pi / 2
G.now = 200
at = { 2000, 2000, 0, 1 }
set(1, 1, 200)
check(near(R.totems[1].n, 2000 + 2 * math.cos(math.pi * 3 / 4)) and R.totems[1].reach == 20, "hidden numbers: a new totem is set here, the reach as before")
check(#G.errors == 0, "no error with them: " .. tostring(G.errors[1]))
fire("PLAYER_ENTERING_WORLD", false, false)
at = { 2050, 2000, 0, 1 }
fire("PLAYER_TOTEM_UPDATE", 1)
check(near(R.totems[1].n, 2000 + 2 * math.cos(math.pi * 3 / 4)), "just after a loading screen it is an old one")
at = {} -- (a dungeon)
W.update(0.2)
check(up() and signs[1]:IsShown() and not areas[1].fill:IsShown() and not round.me:IsShown() and not dots[1]:IsShown(), "no position: only the totems that stand")
standing = {}
for slot = 1, 4 do fire("PLAYER_TOTEM_UPDATE", slot) end
check(not up(), "none stands: nothing")
G.now = 300
words[5] = "Party members within 20 yards. Lasts 1 min."
set(4, 5, 300)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 5)
W.update(0.2)
check(up() and signs[4]:IsShown() and round.arcs[4][20]:IsShown() and is(round.arcs[4][20], "air") and R.totems[4].full == 60, "a totem set in a raid's fight: its sign, its time from what was cast: " .. tostring(R.totems[4].full))
G.now = 330
W.update(0.2)
check(is(round.arcs[4][10], "air") and not is(round.arcs[4][11], "air"), "half its time")
for _, look in ipairs({ "row", "compass", "sonar", "light", "arcs", "glass" }) do
	db.look = look
	K:RedrawRadar()
	W.update(0.2)
	check(up() and #G.errors == 0 and R.stage.cells[4]:IsShown() == (look == "row"), look .. " there: " .. tostring(G.errors[1]))
	if look == "row" then check(R.stage.cells[4].yards:GetText() == "30" and not R.stage.cells[4].arrow:IsShown(), "the row counts seconds") end
end
local t4 = R.totems[4]
t4.reach, t4.walked = 30, 0
W.update(0.3)
check(t4.near == true and signs[4].alpha ~= 0.4, "no buff known, not walked: in reach")
moving = true
W.update(3) W.update(2)
moving = false
W.update(0.3)
check(t4.near == nil and signs[4].alpha == 0.4, "walked 35 yards: not certain, faint")
local function aura(id, name, kind, ends)
	auras[id] = name and { name = name, kind = kind, ends = ends or 0 } or nil
	fire("UNIT_AURA", "player", {})
end
aura(1, "Grace of Air", "own")
W.update(0.3)
check(t4.near == nil, "a buff long after the totem is not learnt from")
aura(1)
local function again(slot, id)
	standing[slot] = { id = id, start = G.now }
	fire("PLAYER_TOTEM_UPDATE", slot)
	fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", id)
	return R.totems[slot]
end
G.now = 400
t4 = again(4, 5)
aura(2, "Lucky", "own", 420)
aura(3, "Grace of Air", "own")
W.update(0.3)
check(t4.near == true and t4.buff == 3 and K:GetShared("RadarBuffs")[5].name == "Grace of Air", "in calm the totem's buff is learnt")
fight = true
G.now = 410
aura(3)
W.update(0.3)
check(t4.near == false and is(round.arcs[4][1], "bad"), "in a fight the buff goes: too far, red")
aura(4, "Other's", "else")
W.update(0.3)
check(t4.near == false, "a buff of another kind is not it")
aura(5, "Grace of Air", "own")
W.update(0.3)
check(t4.near == true and t4.buff == 5 and not is(round.arcs[4][1], "bad"), "one of its kind comes: back in reach")
G.now = 430
aura(5)
t4 = again(4, 5)
aura(6, "Grace of Air", "own")
W.update(0.3)
check(t4.near == true and t4.buff == 6, "set in a fight: known by when it comes")
G.now = 432
hidden = true
t4 = again(4, 5)
W.update(0.3)
check(t4.near == true and t4.buff == 6, "the same set again: its buff stays")
G.now = 433.9
aura(6)
standing[4] = { id = 5, start = G.now }
fire("PLAYER_TOTEM_UPDATE", 4)
R.totems[4].id = nil -- (all four at once: which spell is hidden)
aura(8, "Grace of Air", "own")
W.update(0.3)
check(R.totems[4].near == true and R.totems[4].buff == 8, "which totem is hidden: the one known for this place")
aura(8)
G.now = 437
local ids = C_UnitAuras.GetUnitAuraInstanceIDs
C_UnitAuras.GetUnitAuraInstanceIDs = function() error("no access") end
R.totems[4].walked = 50
W.update(0.3)
check(R.totems[4].near == nil and #G.errors == 0, "the game refuses the list: not certain, neither near nor far")
C_UnitAuras.GetUnitAuraInstanceIDs = function() return S({}) end
W.update(0.3)
check(R.totems[4].near == nil and #G.errors == 0, "nor when it is hidden")
C_UnitAuras.GetUnitAuraInstanceIDs = ids
W.update(0.3)
check(R.totems[4].near == false, "and its going is seen")
G.now = 439
t4 = again(4, 6)
G.now = 440
aura(7, "Lucky", "own", 450)
W.update(0.3)
aura(7)
W.update(0.3)
check(t4.near == true and not t4.buff, "a totem without a known buff: never red for a stray one")
check(#K:GetShared("RadarNotes") > 2 and #G.errors == 0, "what was found is noted: " .. tostring(G.errors[1]))
K:GetShared("RadarPlates").before = "0"
fire("PLAYER_ENTERING_WORLD", false, false)
check(cvars.nameplateShowFriendlyPlayerMinions == "0" and K:GetShared("RadarPlates").before == nil, "the nameplates go back to what they were")
db.ask = false
K:RedrawRadar()
W.update(0.3)
check(signs[4].alpha == 1, "not asked: nothing faint")
db.ask = true
db.inside = false
K:RedrawRadar()
check(not up(), "left out there if wanted")
db.inside = true
at = { 2000, 2000, 0, 1 }
fire("PLAYER_ENTERING_WORLD", false, false)
check(not up(), "outside again: where that one stands is not known")
at = {}
K:RedrawRadar()
check(up(), "and inside again")
standing[4] = nil
fire("PLAYER_TOTEM_UPDATE", 4)
K:ShowRadarExample()
check(up(), "the example shows there too")
W.update(8)
check(plate:IsShown(), "out of reach in its middle")
W.update(9)
check(not up() and #G.errors == 0, "it ends: " .. tostring(G.errors[1]))
at, hidden = { 2000, 2000, 0, 1 }, false
standing = {}
for slot = 1, 4 do fire("PLAYER_TOTEM_UPDATE", slot) end
check(not up(), "all gone: nothing")
db.when = "fight"
fire("PLAYER_REGEN_DISABLED")
check(up(), "in combat too")
fire("PLAYER_REGEN_ENABLED")
check(not up(), "and after it nothing")
db.when = "always"
K:RedrawRadar()
check(up(), "always")
db.on = false
K:RedrawRadar()
check(not up(), "off")
-- What the totems say in the game's other languages (the wording of Mana Spring Totem and Stoneskin Totem).
for language, said in pairs({
	frFR = "Agit pendant 2 min. Il rend 4 points de mana toutes les 2 secondes à tous les membres du groupe qui se trouvent dans une zone de 23 mètres.",
	esES = "Restaura 4 p. de maná a los miembros del grupo que estén en un radio de 23 metros cada 2 segundos. Dura 2 min.",
	ptBR = "Evoca um Totem por 2 min, que restaura 4 pontos de mana a cada 2 s de todos os integrantes do grupo em um raio de 23 m.",
	itIT = "Evoca per 2 min ai tuoi piedi un totem che aiuta i membri del gruppo o dell'incursione entro 23 m.",
	ruRU = "Призывает тотем, который защищает участников группы в радиусе 23 м, уменьшая урон на 4 ед. Время действия – 2 мин.",
	koKR = "주위 23미터 반경 내에 있는 파티원의 마나를 매 2초마다 4만큼 회복시키게 합니다. 2분 동안 지속됩니다.",
	zhCN = "召唤一个法力之泉图腾，持续2分钟。它可以为半径23码范围内的小队成员每2秒回复4点法力值。",
	zhTW = "召喚一個法力之泉圖騰，持續2分鐘。它可以為半徑23碼範圍內的小隊成員每2秒恢復4點法力。",
}) do
	words[99] = said
	local reach, helps, lasts = R.ReadText(99)
	check(reach == 23 and helps == true and lasts == 120, language .. ": the totem's words " .. tostring(reach) .. " " .. tostring(helps) .. " " .. tostring(lasts))
end
G.finish()
