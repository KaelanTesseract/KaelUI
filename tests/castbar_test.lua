-- Cast bars and the target's effects.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "units.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local UF = H.loadModule("KaelUI_UnitFrames", {})
G.start(nil)
G.tick()
local mine, theirs = UF.castBars.player, UF.castBars.target
check(#G.errors == 0 and not mine.shown and not theirs.shown, "no cast, no bar")

local function cast(unit, event, c) G.casts[unit] = c; W.fireEvent("UNIT_SPELLCAST_" .. event, unit) end
G.combat = true
cast("player", "START", { name = "Heal", id = 1, locked = false })
check(mine.shown and H.reveal(mine.name.text) == "Heal" and mine.bar.direction == 0, "a cast fills up")
check(mine.binding.enabled and mine.binding.duration.of == "Heal", "the game counts the time down")
check(not theirs.shown, "only that unit's bar")
cast("player", "STOP", nil)
check(not mine.shown and not mine.binding.enabled, "gone when it ends")
cast("player", "CHANNEL_START", { name = "Mind Flay", id = 2, channel = true, locked = false })
check(mine.shown and mine.bar.direction == 1, "a channel runs down")
cast("player", "START", { name = "New", id = 3, locked = false })
cast("player", "INTERRUPTED", G.casts.player)
check(mine.shown and H.reveal(mine.name.text) == "New", "an old cast's end doesn't take the new one away")
cast("player", "INTERRUPTED", nil)
check(not mine.shown, "interrupted")

-- breath and fatigue
do
	local lines, place = UF.timers, UF.timerPlace
	check(MirrorTimerContainer.parent ~= UIParent and not MirrorTimerContainer:IsEventRegistered("MIRROR_TIMER_START"), "the game's breath bar is put away")
	check(not lines[1]:IsShown() and not place.scripts.OnUpdate, "nothing on land")
	G.timers.BREATH = 60000
	W.fireEvent("MIRROR_TIMER_START", "BREATH", 60000, 60000, -1, 0, "Breath", 0)
	check(lines[1]:IsShown() and lines[1].name:GetText() == "Breath" and lines[1].time:GetText() == "60" and not lines[2]:IsShown(), "under water: its name and seconds")
	G.timers.BREATH = 10500
	place.scripts.OnUpdate(place, 0.1)
	check(lines[1].time:GetText() == "11" and lines[1].bar.value == 10500, "it runs down")
	W.fireEvent("MIRROR_TIMER_START", "EXHAUSTION", 30000, 60000, -1, 0, "Fatigue", 0)
	W.fireEvent("MIRROR_TIMER_START", "BREATH", 10500, 60000, 10, 0, "Breath", 0)
	check(lines[2]:IsShown() and lines[2].name:GetText() == "Fatigue" and not lines[3]:IsShown(), "a second below it; the same again is no other")
	W.fireEvent("MIRROR_TIMER_STOP", "BREATH")
	check(lines[1].name:GetText() == "Fatigue" and not lines[2]:IsShown(), "the rest moves up")
	W.fireEvent("MIRROR_TIMER_STOP", "EXHAUSTION")
	check(not lines[1]:IsShown() and not place.scripts.OnUpdate, "and all is gone")
end

G.target({ health = 1, max = 1, name = "A", reaction = 2 })
cast("target", "START", { name = "Bolt", id = 4, locked = true })
check(theirs.shown and H.reveal(theirs.bar.barColor[1]) == 0x9A / 255, "can't be interrupted: grey")
cast("target", "INTERRUPTIBLE", { name = "Bolt", id = 4, locked = false })
check(H.reveal(theirs.bar.barColor[1]) == 1, "can be: gold")
G.casts.target = { name = "Other", id = 5, locked = false }
G.target({ health = 1, max = 1, name = "B", reaction = 2 })
check(H.reveal(theirs.name.text) == "Other", "a new target: its cast")
G.casts.target = nil
G.target(nil)
check(not theirs.shown, "target gone: bar gone")
G.combat = false
K:GetDB("UnitFrames").units.player.castbar = false
K:RefreshStyle()
cast("player", "START", { name = "Heal", id = 6, locked = false })
check(not mine.shown, "switched off")

-- ---- effects ----------------------------------------------------------------------------------------------------
local harm, help = G.containers[1], G.containers[2]
check(harm.unit == "target" and help.unit == "target" and harm.on and help.on, "two rows for the target")
check(harm.groups[1].filter == "HARMFUL|PLAYER" and harm.groups[2].filter == "HARMFUL|!PLAYER", "your own first")
check(harm.groups[1].buttons[1].width == 36 and harm.groups[2].buttons[1].width == 26, "and bigger")
check(harm.groups[1].options.maxFrameCount + harm.groups[2].options.maxFrameCount == 16
	and help.groups[1].options.maxFrameCount == 16 and help.groups[1].filter == "HELPFUL", "at most 16 a row")
check(harm.groups[1].buttons[1].icon and harm.groups[1].buttons[1].time and harm.groups[1].buttons[1].count, "icon, time and stacks")
check(harm.groups[1].buttons[1].time.point[1] == "TOP" and harm.groups[1].buttons[1].time.point[3] == "BOTTOM"
	and harm.groups[1].options.layout.elementHeight > 36, "the time stands under the icon, with room for it")
local before = harm.refreshed
G.target({ health = 1, max = 1, name = "C", reaction = 2 })
check(harm.refreshed == before + 1, "a new target: read again")
K:GetDB("UnitFrames").units.target.auras = false
K:RefreshStyle()
check(not harm.shown and not harm.on and not help.on, "switched off")
for _, file in ipairs(H.allFiles()) do
	-- (Needs.lua and Others.lua, the reminder, read outside fights only and say nothing where they are secret: remind_test, others_test;
	-- RadarReach.lua goes by buffs coming and going, names only where they are not secret: radar_test;
	-- Fishing/Gear.lua asks for the fishing food's time, outside fights only and quiet where it is secret: fishing_test;
	-- Group/Meals.lua sees who eats or drinks, outside fights only and quiet where it is secret: group_test)
	check(file:find("Needs.lua", 1, true) or file:find("Buffs/Others.lua", 1, true) or file:find("RadarReach.lua", 1, true) or file:find("Fishing/Gear.lua", 1, true) or file:find("Group/Meals.lua", 1, true) or not H.read(H.root .. "/" .. file):find("C_UnitAuras", 1, true), "doesn't read effects itself: " .. file)
end
check(#G.errors == 0, "no errors (" .. table.concat(G.errors, "; ") .. ")")
G.finish()
