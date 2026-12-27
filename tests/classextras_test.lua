-- Class displays: run once per class (each needs a fresh addon).
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "units.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
for _, class in ipairs({ "SHAMAN", "DRUID", "ROGUE", "HUNTER", "PRIEST" }) do RAID_CLASS_COLORS[class] = RAID_CLASS_COLORS.DRUID end
G.start(nil)

-- Each class gets its own copy of the module's files.
local function As(class, kind)
	G.class = class
	G.units.player.powerType = kind or "MANA"
	local UF = {}
	for _, file in ipairs(H.tocFiles("KaelUI_UnitFrames")) do
		if file ~= "Units.lua" then assert(loadfile(H.root .. "/KaelUI_UnitFrames/" .. file))("KaelUI_UnitFrames", UF) end
	end
	for _, unit in ipairs({ "player", "target", "pet" }) do UF.Create(unit, false) end
	UF.CreateClassExtras()
	return UF
end

local shaman = As("SHAMAN")
check(shaman.totems and not shaman.comboPoints and not shaman.druidMana and not shaman.petMood, "shaman: totems only")
check(not shaman.totems[1].shown, "no totem, no icon")
G.combat = true
G.totems[3] = { of = "Fire" }
W.fireEvent("PLAYER_TOTEM_UPDATE", 3)
local fire = shaman.totems[3]
check(fire.shown and not shaman.totems[1].shown and H.reveal(fire.icon.texture) == 103, "a standing totem with its picture")
check(fire.binding.duration.of == "Fire" and fire.binding.enabled, "the game counts its time down")
G.totems[3] = nil
W.fireEvent("PLAYER_TOTEM_UPDATE", 3)
check(not fire.shown and not fire.binding.enabled, "gone with the totem")
G.combat = false

local druid = As("DRUID")
check(druid.druidMana and druid.comboPoints and not druid.totems, "druid: mana and combo points")
check(not druid.druidMana.shown and not druid.comboPoints.shown, "neither in caster form")
G.combat = true
G.units.player.powerType, G.units.player.mana, G.combo = "ENERGY", 700, 3
W.fireEvent("UNIT_DISPLAYPOWER", "player")
check(druid.druidMana.shown and H.reveal(druid.druidMana.value) == 700 and druid.comboPoints.shown, "cat: both")
local points = druid.comboPoints.points
check(#points == 5 and points[3].low == 2 and points[3].high == 3 and H.reveal(points[3].value) == 3, "the third segment fills at 3 points")
G.units.player.powerType = "RAGE"
W.fireEvent("UNIT_DISPLAYPOWER", "player")
check(druid.druidMana.shown and not druid.comboPoints.shown, "bear: mana, no combo points")
G.combat = false

local rogue = As("ROGUE", "ENERGY")
check(rogue.comboPoints.shown and not rogue.druidMana, "rogue: combo points")
local hunter = As("HUNTER")
check(not hunter.petMood.shown, "hunter without a pet: no face")
G.mood = 1
W.fireEvent("UNIT_HAPPINESS", "pet")
check(hunter.petMood.shown and hunter.petMood.atlas == "UI-PetMad", "an unhappy pet")
check(next(As("PRIEST").extras) == nil, "priest: none of these")
check((W.blockedMessages or 0) == 0 and #G.errors == 0, "nothing blocked, no errors (" .. table.concat(G.errors, "; ") .. ")")
G.finish()
