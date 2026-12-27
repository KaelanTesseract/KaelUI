-- Procs: what counts as one, and the light around the character.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "procs.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local P = H.loadModule("KaelUI_Procs", {})
G.start(nil)
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, light = K:GetDB("Procs"), P.holder
local bolt, wave, chain, shock, over = unpack(G.spells)
local function look() W.fireEvent("SPELL_UPDATE_USABLE") G.tick() end
local function pass(seconds) for _ = 1, seconds * 10 do if light:IsShown() then light.scripts.OnUpdate(light, 0.1) end end end
local function names() local n = {} for _, spell in ipairs((P.Spells(9))) do n[#n + 1] = spell.name end table.sort(n) return table.concat(n, ",") end
local function kind() return (select(2, P.Spells(9))) end
look()
check(not light:IsShown() and names() == "", "nothing ready: no light")
check(SpellActivationOverlayFrame.alpha == 0, "the game's own pictures are away")

-- Free, cheaper, instant, faster
G.enterCombat()
for _, spell in ipairs(G.spells) do spell.cost, spell.cast = spell[4], spell[5] spell[4] = 0 end
look()
check(light:IsShown() and kind() == "free", "all free: the light is on")
pass(1)
check(math.abs(light.alpha - db.strength) < 0.001, "fully there")
local function reset() for _, spell in ipairs(G.spells) do spell[4], spell[5] = spell.cost, spell.cast end look() end
reset()
check(light:IsShown(), "it fades")
pass(1)
check(not light:IsShown(), "and is gone")
bolt[4] = "none"
look()
check(names() == "Lightning Bolt", "no cost at all is free as well")
bolt[4] = 27
look()
check(names() == "", "ten percent off is not a proc")
chain[4] = chain[4] * 0.6
look()
check(names() == "Chain Heal", "forty percent off is")
reset()
wave[5] = 0
look()
check(kind() == "instant" and names() == "Healing Wave", "instant for once; the one that always is doesn't count")
reset()
for _, spell in ipairs(G.spells) do spell[5] = spell[5] * 0.7 end
look()
check(names() == "", "haste for all is not a proc")
chain[5] = chain[5] * 0.6
look()
check(kind() == "faster" and names() == "Chain Heal", "faster than haste explains: " .. names())
reset()

-- Maelstrom Weapon: a fifth of the cast time less with each stack
for stacks = 1, 5 do
	bolt[5], bolt[4] = bolt.cast * (5 - stacks) / 5, stacks < 5 and bolt.cost * (5 - stacks) / 5 or bolt.cost
	look()
	check(names() == (stacks == 5 and "Lightning Bolt" or ""), "Maelstrom Weapon, stacks: " .. stacks)
end
check(kind() == "instant" and light:IsShown(), "all five: the light is on")
reset()

-- One's own cooldowns
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 16188)
wave[5], bolt[5] = 0, 0
look()
check(names() == "", "Nature's Swiftness is no luck")
G.now = G.now + 5
look()
check(names() == "", "however long it waits")
reset()
wave[5] = 0
look()
check(names() == "Healing Wave", "the next one counts again")
reset()

-- Usable just now
G.usable[7384] = "poor"
look()
check(names() == "", "only the rage is missing: that alone says nothing")
G.usable[7384], G.cooling[7384] = true, "all"
look()
check(kind() == "usable" and names() == "Overpower", "usable, also during the global cooldown")
G.usable[7384] = "poor"
look()
check(names() == "Overpower", "it doesn't flicker with the rage")
G.usable[7384], G.cooling[7384] = true, true
look()
check(names() == "", "not while it cools down")
G.usable, G.cooling = {}, {}
look()

-- The game's own alerts
W.fireEvent("SPELL_ACTIVATION_OVERLAY_SHOW", 16246)
G.tick()
check(kind() == "alert" and names() == "Clearcasting" and light:IsShown(), "the game says so")
bolt[4], shock[4] = 0, 0
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 8042)
G.tick()
check(kind() == "free" and P.icons[1].picture.texture == 14 and P.icons[2].picture.texture == 11 and P.icons[3].picture.texture == 900, "the spell cast last comes first")
db.icons = false
K:RedrawProcs()
G.tick()
check(not P.icons[1]:IsShown(), "without the spells")
db.free = false
look()
check(kind() == "alert", "a kind that isn't wanted")
db.free, db.icons = true, true
reset()
W.fireEvent("SPELL_ACTIVATION_OVERLAY_HIDE", nil)
look()
pass(1)
check(not light:IsShown(), "all over")

-- Sound, and only in a fight
db.sound = "game"
wave[5] = 0
look() look()
check(#G.sounds == 1, "one sound for one proc")
G.leaveCombat()
db.when = "fight"
look()
pass(1)
check(not light:IsShown(), "only in a fight")
reset()
P.Forget()
look()
G.enterCombat()
wave[5] = 0
look()
check(light:IsShown() and kind() == "instant", "only in a fight: what is usual was learned before it")
G.leaveCombat()
db.when = "always"
look()
check(light:IsShown(), "or always")
reset()
pass(1)

-- The films: two neighbouring pictures share the light, always within the sheet, and the files are there
for key, look in pairs(P.LOOKS) do
	local parts, share, fine = look.Make(light), {}, true
	for _, part in ipairs(parts) do
		part.SetTexCoord = function(_, a, b, c, d) for _, v in ipairs({ a, b, c, d }) do fine = fine and v >= 0 and v <= 1 end fine = fine and a ~= b and c < d end
		part.SetAlpha = function(own, a) own.lit = a fine = fine and a >= 0 and a <= 1 end
	end
	for t = 0, 12, 0.37 do
		look.Draw(parts, t)
		if key ~= "runes" then
			local sum = 0
			for _, part in ipairs(parts) do if not part.hot and part.side == 1 then sum = sum + part.lit end end
			fine = fine and sum > 0.99 and sum < 2.01
		end
	end
	check(fine, "the film of " .. key)
end

-- Every look, moved for a while
for key in pairs(P.LOOKS) do
	db.look = key
	K:ShowProcExample(true)
	pass(3)
	check(light:IsShown() and #G.errors == 0 and P.stage.look == P.LOOKS[key], "look " .. key .. ": " .. tostring(G.errors[1]))
end
G.enterCombat()
pass(1)
check(not light:IsShown(), "a fight ends the example")
G.leaveCombat()
db.on = false
K:RedrawProcs()
check(SpellActivationOverlayFrame.alpha == 0.65, "off: the game's pictures are back as they were")
wave[5] = 0
look()
check(not light:IsShown(), "off is off")
W.fireEvent("PLAYER_LEVEL_UP")
check(next(P.usual) == nil, "another level: what is usual is learned anew")
G.finish()
