-- Nameplates: whose line has which colour, what the target's plate has, and the game's own plate under ours.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "units.lua")(G)
dofile(lib .. "plates.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local N = {}
H.loadModule("KaelUI_Nameplates", N)
local first = G.plate("nameplate1", { health = 88, max = 100, name = "Hyäne", level = 55, reaction = 2 }, true)
G.start(nil)
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local Style = K.Style
local db = K:GetDB("Nameplates")
local function has(got, key) return math.abs(H.reveal(got[1]) - (Style.Color(key))) < 0.01 and math.abs(H.reveal(got[3]) - select(3, Style.Color(key))) < 0.01 end
local function percent(text) return text.format:format(H.reveal(text.args[1])) end

-- One that was there before
local hyena = N.plates.nameplate1
check(hyena and hyena:IsShown() and hyena.parent == first and hyena.name.text == "Hyäne" and hyena.side.text == "55", "a plate already there")
check(hyena.point[2] == first.UnitFrame.HealthBarsContainer.healthBar, "it lies on the game's line, where the clicks go")
check(first.UnitFrame.alpha == 0 and first.UnitFrame.SoftTargetFrame.ignoreParentAlpha, "the game's is unseen, its sign isn't")
first.UnitFrame:SetAlpha(1)
check(first.UnitFrame.alpha == 0, "and stays unseen")
check(H.reveal(hyena.bar.value) == 88 and has(hyena.bar.barColor, "bad"), "health, red: attacks on sight")
local function attitude(value)
	G.units.nameplate1.reaction = value
	W.fireEvent("UNIT_FACTION", "nameplate1")
	return hyena.bar.barColor
end
check(has(attitude(4), "neutral") and has(attitude(5), "rep") and has(attitude(3), "bad"), "yellow neutral, green friendly, red again")
db.color = "threat"
check(not hyena.scripts.OnUpdate, "nothing runs on every picture")

-- Threat
local function threat(value)
	G.units.nameplate1.threat = value
	W.fireEvent("UNIT_THREAT_LIST_UPDATE", "nameplate1")
	return hyena.bar.barColor
end
check(has(threat(3), "bad") and has(threat(2), "bad"), "it attacks us: red")
check(has(threat(1), "warn"), "it soon will: orange")
check(has(threat(0), "highlight"), "it attacks another: light")
G.role, G.group = "TANK", true
check(has(threat(3), "highlight") and has(threat(2), "warn") and has(threat(0), "bad"), "the other way round for a tank")
G.role = "DAMAGER"
threat(3)
G.boss = true
check(has(threat(3), "highlight") and #G.errors == 0, "secret: nothing claimed, no error")
G.boss = false
db.color = "attitude"
K:RedrawNameplates()
check(has(hyena.bar.barColor, "bad"), "or by friend and enemy")
db.color = "threat"
threat(nil)
G.units.nameplate1.tapped = true
W.fireEvent("UNIT_FLAGS", "nameplate1")
check(has(hyena.bar.barColor, "muted"), "someone else's prey: grey")
G.units.nameplate1.tapped = nil

-- Others
G.plate("nameplate2", { health = 5, max = 5, name = "Reh", level = 3, reaction = 4 })
check(has(N.plates.nameplate2.name.textColor, "neutral"), "neutral: a yellow name")
G.plate("nameplate3", { health = 5, max = 5, name = "Tessik", level = 60, reaction = 5, friend = true })
local friend = N.plates.nameplate3
check(not friend.bar:IsShown() and not friend.side:IsShown() and has(friend.name.textColor, "rep"), "a friend: only the name")
K:GetDB("Nameplates").friendColor = "white"
G.plate("nameplate9", { health = 5, max = 5, name = "Zara", player = true, class = "DRUID", level = 60, reaction = 5, friend = true })
local function named(r, g, b) K:RedrawNameplates() local c = N.plates.nameplate9.name.textColor return math.abs(c[1] - r) + math.abs(c[2] - g) + math.abs(c[3] - b) < 0.01 end
check(named(1, 1, 1), "friendly players: white")
K:GetDB("Nameplates").friendColor = "own"
K:GetDB("Nameplates").friendOwn = "FF0080"
check(named(1, 0, 128 / 255), "or a colour of one's own")
K:GetDB("Nameplates").friendColor = "green"
K:RedrawNameplates()
check(has(N.plates.nameplate9.name.textColor, "rep"), "or green")
K:GetDB("Nameplates").friendColor = "class"
check(named(RAID_CLASS_COLORS.DRUID.r, RAID_CLASS_COLORS.DRUID.g, RAID_CLASS_COLORS.DRUID.b), "or by class")
W.fireEvent("NAME_PLATE_UNIT_REMOVED", "nameplate9")
G.plate("nameplate4", { health = 5, max = 5, name = "Mirea", player = true, class = "DRUID", level = 60 })
check(N.plates.nameplate4.name.textColor[2] == 0.49, "a player: the class's colour")
G.plate("nameplate5", { health = 5, max = 5, name = "Boss", level = -1, rank = "worldboss", reaction = 2, mark = 8 })
check(N.plates.nameplate5.side.text == "??+" and N.plates.nameplate5.mark:IsShown(), "a boss, marked")
do -- the level's colour, as in the game: grey, green, yellow, orange, red
	local before = G.units.player.level
	G.units.player.level = 50
	local got = {}
	for i, level in ipairs({ 40, 41, 47, 48, 52, 53, 54, 55, -1 }) do
		G.plate("nameplate2" .. i, { health = 5, max = 5, name = "X", level = level, reaction = 2 })
		local c = N.plates["nameplate2" .. i].side.textColor
		got[i] = c[1] == 0.5 and "grey" or c[1] == 0.25 and "green" or c[2] == 0.82 and "yellow" or c[2] == 0.5 and "orange" or c[2] == 0.1 and "red" or "?"
	end
	check(table.concat(got, " ") == "grey green green yellow yellow orange orange red red", "the level's colours: " .. table.concat(got, " "))
	G.units.player.level = 60
	W.fireEvent("PLAYER_LEVEL_CHANGED")
	check(N.plates.nameplate28.side.textColor[1] == 0.25, "a level up: coloured anew")
	G.units.player.level = before
end
G.plate("nameplate6", { widget = true })
check(not N.plates.nameplate6 and G.bases.nameplate6.UnitFrame.alpha ~= 0, "only a quest's bar: the game's plate")

-- The target
G.target(G.units.nameplate1)
check(hyena.target and hyena.width == 190 and percent(hyena.side) == "88 %", "the target: bigger, with percent")
local extras = N.extras
check(extras:IsVisible() and extras.parent == hyena and hyena.effects.on and hyena.effects.unit == "nameplate1" and hyena.effects.scale == 1, "with our effects")
for unit, plate in pairs(N.plates) do
	local row = plate.effects
	if plate.friend then check(not (row and row.on), "none over a friend: " .. unit)
	else check(row.on and row:IsShown() and row.unit == unit and (plate.target or row.scale == 0.75), "our effects over every enemy: " .. unit) end
end
check(hyena.effects.groups[1].filter == "HARMFUL|PLAYER" and hyena.effects.groups[1].buttons[1].mouse == false, "ours only, the mouse goes through")
check(not extras.cast:IsShown(), "no cast yet")
G.units.nameplate1.friend = true
W.fireEvent("UNIT_FACTION", "nameplate1")
check(hyena.friend and not hyena.effects.on, "the target became a friend: no effects")
G.units.nameplate1.friend = nil
W.fireEvent("UNIT_FACTION", "nameplate1")
check(not hyena.friend and hyena.effects.on, "and a foe again: they are back")
G.combat = true
G.casts.target = { name = "Blitzschlag", id = 1, locked = false }
W.fireEvent("UNIT_SPELLCAST_START", "target")
check(extras.cast:IsShown() and H.reveal(extras.cast.name.text) == "Blitzschlag" and has(extras.cast.bar.barColor, "cast"), "it casts")
G.casts.target.locked = true
W.fireEvent("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "target")
check(has(extras.cast.bar.barColor, "muted"), "grey: can't be interrupted")
G.units.nameplate1.health = 40
W.fireEvent("UNIT_HEALTH", "nameplate1")
check(percent(hyena.side) == "40 %", "the percent follow")
G.casts.target = nil
G.target(G.units.nameplate5)
check(not hyena.target and hyena.width == 124 and hyena.side.text == "55" and extras.parent == N.plates.nameplate5, "another target: they go along")
check(not extras.cast:IsShown(), "without the old cast")
db.effects, db.castbar = false, false
G.casts.target = { name = "Feuer", id = 2, locked = false }
K:RedrawNameplates()
for _, plate in pairs(N.plates) do check(not (plate.effects and plate.effects:IsShown()), "no effects anywhere when off") end
check(not extras.cast:IsShown(), "both can be off")
db.effects = "target"
K:RedrawNameplates()
for _, plate in pairs(N.plates) do check(((plate.effects and plate.effects.on) or false) == ((plate.target and not plate.friend) or false), "only over the target") end
db.effects, db.castbar = true, true
G.target(G.units.nameplate3)
check(extras.parent == friend and not (friend.effects and friend.effects:IsShown()) and not extras.cast:IsShown(), "nothing over a friend")

-- Coming and going
G.gone("nameplate3")
check(not N.plates.nameplate3 and not extras:IsShown() and not friend:IsShown(), "gone, the extras too")
W.fireEvent("UNIT_HEALTH", "nameplate3")
local reused = G.plate("nameplate7", { health = 7, max = 10, name = "Wolf", level = 56, reaction = 2 })
check(N.plates.nameplate7 == friend and friend.bar:IsShown() and friend.name.text == "Wolf" and reused.UnitFrame.alpha == 0, "used again, whole")
G.units.target = { health = 1, max = 1, name = "Fern", level = 1 }
W.fireEvent("PLAYER_TARGET_CHANGED")
check(not extras:IsShown(), "a target out of sight")
G.units.nameplate8 = G.units.target
G.plate("nameplate8", G.units.target)
check(extras.parent == N.plates.nameplate8 and extras:IsShown(), "until its plate comes")
db.line, db.length = 1, 0.5
K:RedrawNameplates()
check(hyena.bar.height == 1 and hyena.width == 62, "thickness and length are settings")
local mine = N.plates.nameplate8
check(mine.bar.height == 2 and mine.width == 95, "the target's stays a bit bigger")
db.size = 1.3
K:RedrawNameplates()
check(math.abs(hyena.scale - 768 / 1080 * 1.3) < 0.001 and hyena.ignoreParentScale, "the size is a setting")
G.target(nil)
check(not extras:IsShown(), "no target")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
