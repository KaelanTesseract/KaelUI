-- The reminder: what is missing, what ends soon, what a click does, and silence where nothing can be known.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "units", "bags", "supplies", "remind" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local B = {}
for _, file in ipairs({ "Needs", "Others", "Choose", "Fight", "Remind" }) do assert(loadfile("KaelUI_Buffs/" .. file .. ".lua"))("KaelUI_Buffs", B) end
local function class(name, spells)
	G.class = name
	G.known = spells
	B.ReadBook()
	B.Look()
end
G.class = "PRIEST"
G.start()
G.tick()
local db = K:GetDB("Remind")
local function seen() B.Look() local n = {} for _, b in ipairs(B.buttons) do if b:IsShown() then n[#n + 1] = b.name.text end end return table.concat(n, ",") end
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
check(seen() == "Power Word: Fortitude,Inner Fire", "what a priest lacks, not what is off by itself: " .. seen())
local first = B.buttons[1]
check(first.attrs.type == "spell" and first.attrs.spell == "Power Word: Fortitude" and first.attrs.unit == "player", "a click casts it on oneself")
check(B.remind.driver == "[combat]hide;show", "the game hides it in a fight")
G.effects = { { "Prayer of Fortitude", 3000, 3600 }, { "Inner Fire", 500, 600 } }
check(seen() == "", "somebody's prayer counts as well: " .. seen())
G.effects[2][2] = 70
check(seen() == "Inner Fire" and B.buttons[1].state.text == "1:10" and B.buttons[1].need.left == 70, "it ends soon")
db.warn = 0
check(seen() == "", "no warning wanted")
db.warn = 2
G.effects = { { "Prayer of Fortitude", 3000, 3600 }, { "Inner Fire", 20, 30 } }
check(seen() == "", "a short one is always about to end")
G.effects, G.hidden = { { "Something", 5, 5 } }, true
check(seen() == "" and #G.errors == 0, "secret: nothing is claimed: " .. tostring(G.errors[1]))
G.hidden = nil

-- Food
for _, key in ipairs({ "food", "flask", "elixir" }) do db[key .. "Where"] = "always" end
G.effects = { { "Power Word: Fortitude" }, { "Inner Fire" } }
G.bag = { 100, 200 }
check(seen() == "thing 200" and B.buttons[1].attrs.item == "item:200" and B.buttons[1].attrs.type == "item" and not B.buttons[1].attrs.spell, "food that makes well fed: " .. seen())
G.effects[3] = { "Food", 20, 30 }
check(seen() == "", "already eating")
G.effects[3] = { "Well Fed", 900, 900 }
check(seen() == "", "well fed")

-- Flasks and elixirs, each only where it is wanted
G.bag = { 203, 204, 205, 5996 }
check(seen() == "thing 203,thing 204,thing 205", "a flask, and every elixir (not the one for breathing), the best first: " .. seen())
G.effects[4] = { "Mighty Agility", 3000, 3600 }
check(seen() == "thing 203,thing 205", "one is drunk: the other is still asked for: " .. seen())
G.effects[5] = { "Mongoose", 3000, 3600 }
check(seen() == "thing 203", "both are: " .. seen())
G.effects[4], G.effects[5] = { "Mighty Agility", 60, 3600 }, { "Mongoose", 3000, 3600 }
check(seen() == "thing 203,thing 204", "one ends soon: that one: " .. seen())
G.effects[4], G.effects[5] = { "Mighty Agility", 3000, 3600 }, nil
seen()
G.effects[4] = { "Mongoose", 3600, 3600 }
check(seen() == "thing 203" and db.rivals["Mighty Agility|Mongoose"], "one drove out the other: no going back and forth: " .. seen())
G.effects[4] = nil
check(seen() == "thing 203,thing 204", "and of the two only the better: " .. seen())
db.rivals = {}
db.elixirs = "one"
check(seen() == "thing 203,thing 204", "a flask, and the best elixir (not the one for breathing): " .. seen())
G.effects[4] = { "Distilled Wisdom", 7000, 7200 }
check(seen() == "", "a flask is enough: " .. seen())
G.effects[4] = nil
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 40205)
check(seen() == "thing 203,thing 205", "the elixir drunk last is offered again: " .. seen())
G.effects[4] = { "Mighty Agility", 3000, 3600 }
check(seen() == "thing 203", "any elixir will do: " .. seen())
G.effects[4] = nil
db.flaskWhere, db.elixirWhere = "raid", "dungeon"
check(seen() == "", "outside: neither")
G.inside = "party"
check(seen() == "thing 205", "in a dungeon: the elixir: " .. seen())
G.inside = "raid"
check(seen() == "thing 203", "in a raid: the flask: " .. seen())
db.flaskWhere, db.elixirWhere = "instance", "instance"
check(seen() == "thing 203,thing 205", "in both: " .. seen())
db.elixirs = "each"
check(seen() == "thing 203,thing 204,thing 205", "each again: " .. seen())
db.elixirs = "one"
G.inside = "pvp"
check(seen() == "", "a battleground is neither")
G.inside, G.bag = nil, {}

-- The weapon
G.bag, G.worn = { 201, 3239 }, { [16] = 300 }
check(seen() == "thing 201" and B.buttons[1].attrs["target-slot"] == 16, "an oil, for a sword no weightstone: " .. seen())
G.worn = { [16] = 301, [17] = 300 }
check(seen() == "thing 3239,thing 201" and B.buttons[2].attrs["target-slot"] == 17, "each hand its own: " .. seen())
G.enchants = { [0] = { hasEnchant = true, enchantType = 2, timeLeft = 1200000 }, [1] = { hasEnchant = true, enchantType = 2, timeLeft = 60000 } }
check(seen() == "thing 201" and B.buttons[1].need.left == 60, "one is fine, one ends soon")
G.worn = { [16] = 302 }
G.enchants = {}
check(seen() == "", "a fishing pole wants no oil")

-- Shaman: one of several
G.effects, G.bag, G.worn = {}, { 201 }, { [16] = 301 }
class("SHAMAN", { 324, 408510, 974, 8232, 8024 })
check(seen() == "Lightning Shield,Windfury Weapon", "a shield and the weapon, by spell: " .. seen())
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 408510)
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 8024)
check(seen() == "Water Shield,Flametongue Weapon", "the one cast last is offered again: " .. seen())
G.effects = { { "Lightning Shield", 500, 600 } }
G.enchants = { [0] = { hasEnchant = true, enchantType = 3, timeLeft = 1200000 } }
check(seen() == "", "any of them will do: " .. seen())

-- A healing shaman
G.effects, G.enchants, G.talents = { { "Lightning Shield", 500, 600 } }, {}, { 5, 3, 31 }
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 324)
W.fireEvent("PLAYER_TALENT_UPDATE")
check(seen() == "Water Shield,thing 201", "Water Shield, whatever else is on; no Windfury, but an oil: " .. seen())
G.known[#G.known + 1] = 51730
W.fireEvent("SPELLS_CHANGED")
check(seen() == "Water Shield,Earthliving Weapon", "or Earthliving, once known: " .. seen())
G.effects = { { "Water Shield", 500, 600 } }
check(seen() == "Earthliving Weapon", "there it is: " .. seen())
G.known[#G.known] = nil
db.shield = "lightning"
W.fireEvent("SPELLS_CHANGED")
check(seen() == "Lightning Shield,thing 201", "or always the one that is set: " .. seen())
db.shield, G.talents = "talents", { 31, 3, 5 }
W.fireEvent("ACTIVE_TALENT_GROUP_CHANGED")
check(seen() == "Flametongue Weapon", "other talents: any shield again: " .. seen())

G.bag, G.worn = {}, {}

-- Pets
G.effects = { { "Aspect of the Hawk" } }
class("HUNTER", { 883, 982, 13165 })
check(seen() == "Call Pet" and B.buttons[1].attrs.unit == nil, "the pet is missing: " .. seen())
G.pet = true
check(seen() == "", "there it is")
G.petDead = true
check(seen() == "Revive Pet", "dead")
G.pet, G.petDead = nil, nil

-- When
for _, one in ipairs({ { "away", "resting", false, true }, { "group", "group", true, false }, { "instance", "inside", true, false } }) do
	db.when = one[1]
	G[one[2]] = one[3]
	local wanted = seen() ~= ""
	G[one[2]] = not one[3]
	check(wanted and seen() == "", "only when: " .. one[1])
	G[one[2]] = nil
end
db.when = "always"
G.mounted = true
check(seen() == "", "not on a mount")
G.mounted = nil

-- The choice
class("PRIEST", { 1243, 588, 976, 139 })
G.effects = { { "Inner Fire" } }
K:ChooseReminders()
local row = {}
for _, r in ipairs(B.rows) do if r:IsShown() then row[r.kind.key] = r end end
check(row.fortitude.on and not row.shadow.on and row["spell:Renew"] and not row["spell:Renew"].on, "the class's own, then the rest")
row["spell:Renew"]:Click()
row.fortitude:Click()
check(seen() == "Renew" and not row.fortitude.on, "another one instead: " .. seen())
row.fortitude:Click()
row["spell:Renew"]:Click()

-- Looks, example, combat
for _, look in ipairs({ "words", "card", "icons" }) do
	db.look = look
	K:RedrawRemind()
	check(seen() == "Power Word: Fortitude" and B.remindGround:IsShown() == (look == "card") and #G.errors == 0, "look: " .. look .. " " .. tostring(G.errors[1]))
end
db.names = false
K:RedrawRemind()
check(seen() == "Power Word: Fortitude" and not B.buttons[1].name:IsShown() and B.buttons[1]:GetWidth() == 42, "close together without names")
db.names = true
K:RedrawRemind()
check(B.buttons[1].name:IsShown() and B.buttons[1]:GetWidth() == 68, "with names")
K:ShowRemindExample()
check(B.buttons[1]:IsShown() and B.buttons[3]:IsShown() and B.buttons[1].attrs.type == nil, "the example does nothing")
K:ShowRemindExample()

-- A shaman's shield in a fight: the game's container finds it and pushes the button away while it is there
B.Look()
check(not B.fight or B.fight.driver == "hide", "nothing of the kind for a priest")
G.effects = {}
db.shield = "talents"
class("SHAMAN", { 324, 408510, 974 })
local fight, finder = B.fight, G.containers[#G.containers]
check(fight and #G.errors == 0, "a shaman has one: " .. tostring(G.errors[1]))
check(fight.driver == "[combat,nomounted]show;hide", "only in a fight, the game shows it")
check(fight.attrs.type == "spell" and fight.attrs.unit == "player" and fight.attrs.spell == B.buttons[1].attrs.spell, "a click casts the same shield as out of combat: " .. tostring(fight.attrs.spell))
local point = fight.points[#fight.points]
check(point[2] == finder and point[3] == "RIGHT" and finder.unit == "player" and finder.on, "it hangs on the far edge of the container")
local group = finder.groups[1]
check(group.options.layout.elementWidth >= 6000 and group.options.maxFrameCount == 1 and group.filter == "HELPFUL", "the shield makes that wider than a screen")
local function only() return group.options.candidateFilters.includeSpellIDs end
db.shield = "water"
B.Look()
check(fight.attrs.spell == "Water Shield" and only()[408510] and not only()[324] and not only()[974], "water wanted: only water will do")
db.shield = "lightning"
B.Look()
check(fight.attrs.spell == "Lightning Shield" and only()[324] and only()[10432] and not only()[408510], "lightning wanted, any rank")
db.shield = "last"
B.Look()
check(only()[324] and only()[408510], "a matter of taste: either will do")
db.look = "card"
B.Look()
check(fight.icon:IsShown() and #G.errors == 0, "the card shows a picture in a fight")
db.look = "icons"
fight.scripts.OnEnter(fight)
fight.scripts.PostClick(fight, "LeftButton", true)
fight.scripts.OnLeave(fight)
check(#G.errors == 0, "the mouse on it asks for nothing: " .. tostring(G.errors[1]))
db.shieldFight = false
B.Look()
check(fight.driver == "hide", "not wanted")
db.shieldFight = true
db.on = false
K:RedrawRemind()
check(fight.driver == "hide", "the whole reminder is off")
db.on = true
B.Look()
check(fight.driver == "[combat,nomounted]show;hide", "and on again")
class("SHAMAN", { 8232 })
check(fight.driver == "hide", "no shield learnt yet")
class("PRIEST", { 1243, 588 })
G.combat = true
W.combat = true
B.Look()
check(#G.errors == 0, "nothing is touched in a fight: " .. tostring(G.errors[1]))
G.finish()
