-- Party and raid: the game's headers make the buttons, we draw on them, in combat too.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "units.lua")(G)
dofile(lib .. "group.lua")(G)
dofile(lib .. "clicks.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local GR = {}
ClickCastFrames = {} -- (another addon's)
H.loadModule("KaelUI_Group", GR)
G.start()
G.tick()
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db = K:GetDB("Group")
local party, raid = GR.holders.party, GR.holders.raid
check(#G.headers == 11 and not party:IsShown() and not raid:IsShown(), "nine headers, nothing to see alone")
check(PartyFrame.parent ~= UIParent and CompactRaidFrameContainer.parent ~= UIParent, "Blizzard's are away")
local function cells(header) local t = {} local n = 1 while header:GetAttribute("child" .. n) do local b = header:GetAttribute("child" .. n) if b:IsShown() then t[#t + 1] = b.kaelCell end n = n + 1 end return t end
local function seen(v) return H.reveal(v) end

local five = { { "Kael", "DRUID" }, { "Brogar", "WARRIOR", health = 46, coming = 22, threat = 3 }, { "Mira", "PRIEST", far = true }, { "Tarok", "HUNTER", dead = true, health = 0 }, { "Lis", "MAGE", offline = true } }
G.join(five)
local list = cells(G.headers[1])
check(party:IsShown() and not raid:IsShown() and #list == 5, "a party of five: " .. #list)
check(#G.errors == 0, "no errors yet: " .. tostring(G.errors[1]))
local me, brogar, mira, tarok, lis = unpack(list)
check(brogar.unit == "party1" and seen(brogar.name.text) == "Brogar" and seen(brogar.health.value) == 46 and seen(brogar.heal.value) == 22, "health and the heal on its way")
check(brogar.health.orientation == "VERTICAL" and brogar.holder.width == 104 and brogar.holder.height == 66, "as a tile")
check(seen(brogar.value.textColor[1]) == (K.Style.Color("bad")) and seen(me.value.textColor[4]) == 0, "red below half, no number while full")
check(brogar.threat:IsShown() and not mira.threat:IsShown(), "who is attacked")
check(seen(mira.body.alpha) == 0.4 and seen(brogar.body.alpha) == 1 and me.body.alpha == 1, "pale when too far")
check(tarok.value.text == K.L["Dead"] and tarok.health.value == 0 and lis.value.text == K.L["Offline"], "dead and offline")
do -- the spirit let go, and summons
	local L, dead, alive = K.L, tarok.unit, brogar.unit
	local function told(unit, key, value, event)
		G.units[unit][key] = value
		W.fireEvent(event, unit)
		G.tick()
	end
	told(dead, "ghost", true, "UNIT_FLAGS")
	check(tarok.value.text == L["Ghost"] and tarok.value.textColor[1] == (K.Style.Color("air")), "has let the spirit go")
	G.units[dead].raised = true
	W.fireEvent("INCOMING_RESURRECT_CHANGED", dead) G.tick()
	check(tarok.value.text == L["Rez"], "a ghost can be brought back too")
	G.units[dead].raised = nil
	W.fireEvent("INCOMING_RESURRECT_CHANGED", dead) G.tick()
	told(dead, "ghost", nil, "UNIT_FLAGS")
	check(tarok.value.text == L["Dead"], "still in the body")
	told(alive, "summon", 1, "INCOMING_SUMMON_CHANGED")
	check(brogar.value.text == L["Summoning"] and brogar.summon:IsShown() and not mira.summon:IsShown(), "is being summoned")
	G.enterCombat() G.tick()
	check(brogar.summon:IsShown() and brogar.value.text ~= L["Summoning"], "in a fight only the sign")
	G.leaveCombat() G.tick()
	told(alive, "summon", 2, "INCOMING_SUMMON_CHANGED")
	check(brogar.value.text == L["Summoned"], "has said yes")
	told(alive, "summon", 3, "INCOMING_SUMMON_CHANGED")
	check(brogar.value.text == L["Declined"], "has said no")
	told(alive, "summon", nil, "INCOMING_SUMMON_CHANGED")
	check(not brogar.summon:IsShown() and brogar.value.text ~= L["Declined"], "over")
	told(dead, "summon", 1, "INCOMING_SUMMON_CHANGED")
	check(tarok.value.text == L["Dead"] and tarok.summon:IsShown(), "dead stays dead, with the sign")
	told(dead, "summon", nil, "INCOMING_SUMMON_CHANGED")
end
do -- eating and drinking
	local L, was, unit = K.L, C_Spell and C_Spell.GetSpellName, brogar.unit
	C_Spell = C_Spell or {}
	C_Spell.GetSpellName = function(id) return ({ [430] = "Drink", [433] = "Food", [167152] = "Refreshment" })[id] end
	C_Spell.GetSpellTexture = function(id) return id end
	local function buffs(list)
		G.units[unit].buffs = list
		W.fireEvent("UNIT_AURA", unit, {})
		G.tick()
	end
	buffs({ Drink = true })
	check(brogar.value.text == L["Drinking"] and not brogar.meal:IsShown() and mira.value.text ~= L["Drinking"], "drinks: the word, no picture")
	buffs({ Food = true })
	check(brogar.value.text == L["Eating"], "eats")
	buffs({ Food = true, Drink = true })
	check(brogar.value.text == L["Eating, drinking"], "both")
	buffs({ Refreshment = true })
	check(brogar.value.text == L["Eating, drinking"], "both in one")
	G.units[unit].summon = 1
	W.fireEvent("INCOMING_SUMMON_CHANGED", unit) G.tick()
	check(brogar.value.text == L["Summoning"], "a summon comes first")
	G.units[unit].summon = nil
	W.fireEvent("INCOMING_SUMMON_CHANGED", unit) G.tick()
	check(brogar.value.text == L["Eating, drinking"], "and then the meal again")
	G.enterCombat() G.tick()
	check(brogar.value.text ~= L["Eating, drinking"], "not in a fight")
	G.leaveCombat() G.tick()
	check(brogar.value.text == L["Eating, drinking"], "afterwards again")
	G.hidden = true
	buffs({ Food = true })
	check(brogar.value.text ~= L["Eating"] and #G.errors == 0, "where buffs are secret: nothing, and no error")
	G.hidden = nil
	local look = brogar.look
	brogar.look = "bars"
	buffs({ Drink = true })
	check(brogar.meal:IsShown() and brogar.meal.texture == 430 and brogar.value.text ~= L["Drinking"], "in a narrow look the picture, no word")
	buffs(nil)
	check(not brogar.meal:IsShown(), "has got up")
	brogar.look = look
	C_Spell.GetSpellName = was
end
do -- being brought back
	local name = C_Spell and C_Spell.GetSpellName
	C_Spell = C_Spell or {}
	C_Spell.GetSpellName = function(id) return ({ [2008] = "Ancestral Spirit", [2006] = "Resurrection", [331] = "Healing Wave" })[id] or name and name(id) end
	local L, tarokUnit = K.L, tarok.unit
	local function raise(on)
		G.units[tarokUnit].raised = on
		W.fireEvent("INCOMING_RESURRECT_CHANGED", tarokUnit)
		G.tick()
	end
	local function cast(id) W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "party2", "x", id) G.tick() end
	
	check(not tarok.rez:IsShown(), "dead: no sign yet")
	raise(true)
	check(tarok.value.text == L["Rez"] and tarok.rez:IsShown() and not mira.rez:IsShown(), "somebody is bringing him back")
	raise(false)
	check(tarok.value.text == L["Dead"] and not tarok.rez:IsShown(), "broken off: dead again")
	G.now = G.now + 5
	cast(2008)
	check(tarok.value.text == L["Dead"], "somebody else was brought back")
	G.now = G.now + 5
	raise(true)
	cast(331)
	raise(false)
	check(tarok.value.text == L["Dead"], "another spell doesn't count")
	G.now = G.now + 5
	raise(true)
	cast(2008)
	raise(false)
	check(tarok.value.text == L["Rezzed"] and tarok.rez:IsShown(), "finished: he only has to say yes")
	W.fireEvent("GROUP_ROSTER_UPDATE")
	G.tick()
	check(tarok.value.text == L["Rezzed"], "the group changed, he didn't")
	G.now = G.now + 61
	W.fireEvent("UNIT_HEALTH", tarokUnit)
	G.tick()
	check(tarok.value.text == L["Dead"] and not tarok.rez:IsShown(), "after a minute it has run out")
	raise(true)
	raise(false)
	cast(2006)
	check(tarok.value.text == L["Rezzed"], "whichever is told first")
	G.units[tarokUnit].dead, G.units[tarokUnit].health = nil, 40
	W.fireEvent("UNIT_HEALTH", tarokUnit)
	G.tick()
	check(not tarok.rez:IsShown() and tarok.value.text ~= L["Rezzed"], "alive")
	G.units[tarokUnit].dead, G.units[tarokUnit].health = true, 0
	W.fireEvent("UNIT_HEALTH", tarokUnit)
	G.tick()
	check(tarok.value.text == L["Dead"], "dead once more: nothing left over")
	-- In a raid: told of by another unit, or not at all, and without the cast.
	local function quiet(on, event)
		G.units[tarokUnit].raised = on
		if event then W.fireEvent("INCOMING_RESURRECT_CHANGED", event) else W.fireEvent("UNIT_HEALTH", tarokUnit) end
		G.tick()
	end
	quiet(true, "raid33")
	check(tarok.value.text == L["Rez"] and tarok.rez:IsShown(), "told of by another unit of the same player")
	G.now = G.now + 4
	quiet(false, "raid33")
	check(tarok.value.text == L["Dead"], "broken off after four seconds")
	quiet(true)
	check(tarok.value.text == L["Rez"], "no event at all: seen when he is drawn next")
	G.now = G.now + 10
	quiet(false)
	check(tarok.value.text == L["Rezzed"] and tarok.rez:IsShown(), "stayed as long as the spell takes: finished, though nobody told of the cast")
	G.now = G.now + 61
	quiet(false)
	check(tarok.value.text == L["Dead"], "and runs out too")
	if name then C_Spell.GetSpellName = name end
end
check(brogar.holder:GetAttribute("type1") == "target" and brogar.holder:GetAttribute("type2") == "togglemenu" and ClickCastFrames[brogar.holder], "a click targets")
local short = brogar.effects.heals.groups[2]
check(short.filter == "HELPFUL|PLAYER|!RAID_IN_COMBAT" and short.options.candidateFilters.maxDuration == 30, "every short heal of our own, marked by the game or not (Riptide)")
local shields = brogar.effects.heals.groups[3]
check(shields.filter == "HELPFUL|PLAYER|!RAID_IN_COMBAT" and shields.options.candidateFilters.includeSpellIDs[408510] and shields.options.candidateFilters.includeSpellIDs[974] and shields.options.candidateFilters.includeSpellIDs[324]
	and shields.options.maxFrameCount == 2, "the shaman's own shields too, long as they are; Earth Shield beside another")
check(brogar.effects.heals.unit == "party1" and brogar.effects.harm.on and brogar.effects.harm.enabled.group2 == true, "effects: heals, and all that harms")
do
	local harm = brogar.effects.harm
	check(harm.groups[1].filter == "HARMFUL|RAID" and harm.groups[2].filter == "HARMFUL|!RAID" and harm.groups[2].options.maxFrameCount == 2, "what can't be removed is asked for too")
	check(harm.groups[2].buttons[1].count and harm.groups[1].buttons[1].count and not brogar.effects.heals.groups[1].buttons[1].count, "with its stacks")
	check(harm.line < 3 * GR.ICON and harm.scale > 1, "larger, and two by two on a tile")
end
-- Mana
check(mira.mana:IsShown() and seen(mira.mana.value) == 200 and not brogar.mana:IsShown(), "mana for those who have any")
G.units.party2.mana = 50
W.fireEvent("UNIT_POWER_UPDATE", "party2", "MANA")
G.tick()
check(seen(mira.mana.value) == 50, "it follows")
G.hiddenMana = true
W.fireEvent("UNIT_MAXPOWER", "party1") W.fireEvent("UNIT_MAXPOWER", "party2")
G.tick()
check(mira.mana:IsShown() and not brogar.mana:IsShown() and #G.errors == 0, "also when the most is secret: " .. tostring(G.errors[1]))
G.hiddenMana = nil
db.partyMana = "healer"
K:RedrawGroup() G.tick()
check(not mira.mana:IsShown(), "only the healers'")
G.units.party2.role = "HEALER"
W.fireEvent("PLAYER_ROLES_ASSIGNED") G.tick()
check(mira.mana:IsShown(), "one becomes the healer")
db.partyMana = "off"
K:RedrawGroup() G.tick()
check(not mira.mana:IsShown(), "or none")
db.partyMana = "all"
G.units.party2.role = nil
K:RedrawGroup() G.tick()
-- The game keeps secret whom the range is about: every player's own listener has to know it.
G.units.party2.far = nil
local tickers = G.timers
G.timers = {}
for _, t in ipairs(tickers) do if t.once then G.timers[#G.timers + 1] = t end end -- (what is about to be drawn still is)
G.tick()
W.fireEvent("UNIT_IN_RANGE_UPDATE", H.secret("party2"), H.secret(true))
G.tick()
check(seen(mira.body.alpha) == 1 and #G.errors == 0, "bright again when back in range: " .. tostring(G.errors[1]))
G.timers = tickers
G.units.party2.far = true
G.tick()
G.tick()
check(seen(mira.body.alpha) == 0.4, "and looked at again by itself, should the game say nothing")
G.targeted = "party1"
W.fireEvent("PLAYER_TARGET_CHANGED")
G.tick()
check(seen(brogar.target[1].alpha) == 1 and seen(mira.target[1].alpha) == 0, "the target has an edge")

-- Events reach only the one they're about; several at once are drawn once.
local before = mira.health.sets
five[2].health = 80
W.fireEvent("UNIT_HEALTH", "party1")
W.fireEvent("UNIT_HEALTH", "party1")
local sets = brogar.health.sets
G.tick()
check(seen(brogar.health.value) == 80 and brogar.health.sets == sets + 1 and mira.health.sets == before, "one redraw, for that one")
W.fireEvent("UNIT_HEALTH", "nameplate3")
five[3].ready = "ready"
W.fireEvent("READY_CHECK")
G.tick()
check(mira.check:IsShown() and not brogar.check:IsShown(), "ready check")
W.fireEvent("READY_CHECK_FINISHED")
G.tick() G.tick() G.tick()
check(not mira.check:IsShown(), "gone afterwards")
W.fireEvent("READY_CHECK")
W.fireEvent("READY_CHECK_FINISHED")
W.fireEvent("READY_CHECK")
G.tick() G.tick() G.tick()
check(mira.check:IsShown(), "a second one right after the first keeps its signs")
W.fireEvent("READY_CHECK_FINISHED")
G.tick() G.tick() G.tick()

-- In combat: people come and go.
G.combat = true
G.join({ five[1], five[2], five[3] })
check(#cells(G.headers[1]) == 3 and tarok.unit == nil and not tarok.effects.heals.on, "two left during the fight")
G.join({ five[1], { "Neu", "ROGUE" }, five[3] })
check(seen(brogar.name.text) == "Neu", "another one behind the same unit")
G.combat = false
check((W.blockedMessages or 0) == 0 and #G.errors == 0, "nothing blocked: " .. tostring(G.errors[1]))

-- A raid: three groups, in combat from the start.
local many = {}
for i = 1, 13 do many[i] = { "R" .. i, "MAGE", group = i <= 5 and 1 or i <= 9 and 2 or 4 } end
G.combat = true
G.join(many, true)
check(raid:IsShown() and not party:IsShown(), "the raid's frames instead of the party's")
check(#cells(G.headers[2]) == 5 and #cells(G.headers[3]) == 4 and #cells(G.headers[4]) == 0 and #cells(G.headers[5]) == 4, "everyone in their group")
check(cells(G.headers[3])[1].holder.width == 88 and seen(cells(G.headers[5])[4].name.text) == "R13", "raid size, made in the fight")
db.raid = "bars"
K:RedrawGroup()
check(cells(G.headers[2])[1].look == "tiles", "the look waits for the end of the fight")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
G.tick()
local one = cells(G.headers[2])[1]
check(one.look == "bars" and one.holder.width == 134 and one.health.orientation == "HORIZONTAL", "then it changes")
db.raid = "tiles"
db.raidFill = "side"
K:RedrawGroup()
check(one.look == "tiles" and one.health.orientation == "HORIZONTAL" and one.heal.orientation == "HORIZONTAL" and one.heal.points[1][3] == "TOPRIGHT", "a tile filled from the left, the coming heal to its right")
check(brogar.health.orientation == "VERTICAL", "the party's own choice stays")
db.raidFill = "up"
K:RedrawGroup()
check(one.health.orientation == "VERTICAL" and one.heal.points[1][3] == "TOPLEFT", "and from below again")
db.raid = "lines"
db.harm, db.heals = "mine", false
K:RedrawGroup()
G.tick()
check(one.look == "lines" and one.clip.height == K.Style.Size("thin") and one.effects.harm.enabled.group2 == false and not one.effects.heals.on, "thin lines, only what can be removed, no heals")
G.join({ five[1], five[2] })
db.party = "bars"
K:RedrawGroup()
check(me.holder.point[1] == "TOP" and brogar.holder.point[1] == "TOP", "tiles stand side by side, bars below each other")

-- Roles.
five[2].role, five[1].role = "TANK", "HEALER"
W.fireEvent("PLAYER_ROLES_ASSIGNED")
G.tick()
check(brogar.roles.TANK:IsShown() and not brogar.roles.HEALER:IsShown() and me.roles.HEALER:IsShown(), "a shield for the tank, a cross for the healer")
check(brogar.look == "bars" and brogar.name.points[#brogar.name.points][4] == 23, "the name makes room")
five[2].role, five[1].role = nil, "DAMAGER"
five[2].main = true
W.fireEvent("PLAYER_ROLES_ASSIGNED")
G.tick()
check(brogar.roles.TANK:IsShown() and not me.roles.HEALER:IsShown(), "the main tank too, nothing for the rest")
five[2].main = nil
G.hiddenRoles = true
W.fireEvent("PLAYER_ROLES_ASSIGNED")
G.tick()
check(not brogar.roles.TANK:IsShown(), "nothing when the game keeps it to itself")
G.hiddenRoles = nil

-- The party's direction, and how many of the raid's groups stand side by side.
db.partyWay = "row"
K:RedrawGroup()
check(brogar.holder.point[1] == "LEFT" and party.width > party.height, "bars side by side too")
db.party, db.partyWay = "tiles", "column"
K:RedrawGroup()
check(brogar.holder.point[1] == "TOP" and party.height > party.width, "tiles below each other")
local function at(group) local p = G.headers[group + 1].point return p[4], p[5] end
check(select(2, at(8)) == 0 and at(8) > at(7), "eight groups in a line")
db.raidColumns = 3
K:RedrawGroup()
check(at(4) == at(1) and at(5) == at(2) and select(2, at(3)) == 0 and select(2, at(4)) < 0 and select(2, at(7)) == 2 * select(2, at(4)), "three side by side, the rest below")
G.join(many, true)
check(#cells(G.headers[5]) == 4 and raid:IsShown(), "the fourth group is there")
G.join({ five[1], five[2] })

-- Healing by click.
local press, b = G.press, brogar.holder
check(press(b, 1) == "target party1" and press(b, 2) == "togglemenu party1" and press(b, 1, "shift-") == "nothing", "without anything set: target and menu")
K:SetClick("1", "spell:5187")
check(press(b, 1, "shift-") == "target party1", "the target moved to shift")
K:SetClick("shift-1", "rank:5185")
K:SetClick("2", "spell:774")
check(press(b, 2, "shift-") == "togglemenu party1", "and the menu to shift and right")
K:SetClick("ctrl-1", "target")
K:SetClick("ctrl-3", "menu")
K:SetClick("alt-shift-3", "macro:Dispel")
check(press(b, 1) == "spell Healing Touch party1", "left: the highest rank, by name")
check(press(b, 1, "shift-") == "spell 5185 party1", "shift: exactly this rank")
check(press(b, 2) == "spell Rejuvenation party1", "right: a heal instead of the menu")
check(press(b, 1, "ctrl-") == "target party1" and press(b, 3, "ctrl-") == "togglemenu party1" and press(b, 3, "alt-shift-") == "macro Dispel", "target and macro")
check(press(b, 1, "alt-") == "nothing", "nothing where nothing is set")
G.combat = true
K:SetClick("2", "menu")
check(press(b, 2) == "spell Rejuvenation party1", "in combat it stays")
local crowd = {}
for i = 1, 40 do crowd[i] = { "C" .. i, "MAGE", group = math.ceil(i / 5) } end
G.join(crowd, true)
local late = cells(G.headers[9])[5].holder
check(press(late, 1) == "spell Healing Touch " .. late.attrs.unit and press(late, 1, "shift-") == "spell 5185 " .. late.attrs.unit, "whoever is new in the fight can be healed too")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
G.tick()
check(press(b, 2) == "togglemenu party1" and press(late, 2) == "togglemenu " .. late.attrs.unit, "after it the menu is back, on the late ones too")
G.join({ five[1], five[2] })
local function texts(click) local t = {} for _, c in ipairs(K:ClickChoices(click)) do t[#t + 1] = c.text:gsub("|T.-|t ", "") .. (c.more and " (" .. c.more .. ")" or "") .. "=" .. c.value end return table.concat(t, ";") end
check(texts("1") == K.L["Take as target"] .. "=target;" .. K.L["Menu"] .. "=menu;Ancestral Spirit=spell:20609;Cure Poison=spell:8946;Healing Touch=spell:5187;Rejuvenation=spell:774;Remove Curse=spell:2782;"
	.. K.L["Macro: %s"]:format("Dispel") .. "=macro:Dispel;" .. K.L["Macro: %s"]:format("Rebirth") .. "=macro:Rebirth", "what can be chosen: " .. texts("1"))
check(texts("shift-1"):find("Healing Touch (Rank 1)=rank:5185", 1, true), "the chosen low rank is there though ranks are hidden")
db.ranks = true
local all = texts("1")
check(all:find("Ancestral Spirit=spell:20609;Ancestral Spirit (Rank 1)=rank:2008", 1, true) and all:find("Healing Touch=spell:5187;Healing Touch (Rank 2)=rank:5186;Healing Touch (Rank 1)=rank:5185", 1, true), "all ranks, the highest first")
db.ranks = false
G.book[2][2][3].low = true
table.insert(G.book[2][2], { "Healing Touch", 5188, "Rank 4" })
local _, times = texts("1"):gsub("Healing Touch", "")
table.insert(G.book[2][2], { "Dispel Magic", 527, "Rank 1", harm = true })
check(texts("1"):find("Dispel Magic=spell:527", 1, true) and not texts("1"):find("Wrath"), "what helps friends and harms enemies is there too, what only harms isn't")
check(times == 1 and press(b, 1) == "spell Healing Touch party1", "a new rank learned: still one entry, and cast by itself")
local class = G.class
G.class = "DRUID"
check(K:GetClick("1") == "target" and K:CountClicks(1) == 0, "another class has its own")
G.class = class
check(K:CountClicks(1) == 3, "three on the left button")

-- Alone, off, and the example.
G.join({})
check(not party:IsShown(), "alone: nothing")
db.solo = true
K:RedrawGroup()
check(party:IsShown() and #cells(G.headers[1]) == 1, "or only oneself")
K:ShowGroupExample("raid")
local shown = 0
for _, cell in ipairs(GR.cells) do if cell.holder.parent.cells and cell.holder.parent:IsShown() then shown = shown + 1 end end
check(shown == 40 and not party:IsShown(), "forty made-up players")
W.fireEvent("PLAYER_REGEN_DISABLED")
check(K:GroupExample() == nil and party:IsShown(), "a fight ends the example")
db.on = false
K:RedrawGroup()
check(not party:IsShown() and not raid:IsShown(), "off")
-- The pets of hunters and warlocks.
db.on, db.solo, db.party, db.raid, db.partyWay = true, false, "tiles", "tiles", "auto"
do
	local pets, raidPets = GR.holders.partypet, GR.holders.raidpet
	local crew = { { "Kael", "DRUID", role = "HEALER", mana = 150 }, { "Tarok", "HUNTER", pet = { name = "Humar", class = "WARRIOR", health = 40 } }, { "Selma", "WARLOCK", pet = { name = "Zhaphyr", class = "PALADIN", health = 90 } },
		{ "Ruk", "SHAMAN", pet = { name = "Wolf", class = "WARRIOR", health = 90 } }, { "Mira", "PRIEST", role = "HEALER", mana = 60 } }
	G.join(crew)
	K:RedrawGroup() G.tick()
	check(party:IsShown() and not pets:IsShown(), "no pets unless wanted")
	db.partyPets = "both"
	K:RedrawGroup() G.tick()
	local list = cells(G.headers[10])
	check(pets:IsShown() and #list == 2 and seen(list[1].name.text) == "Humar" and seen(list[2].name.text) == "Zhaphyr", "the hunter's and the warlock's, not the shaman's")
	check(list[1].class == "HUNTER" and list[2].class == "WARLOCK", "in their masters' colours")
	check(seen(list[1].health.value) == 40 and not list[1].mana:IsShown() and list[1].holder.height < 66, "with their health, smaller")
	check(list[1].holder:GetAttribute("useOnKeyDown") == false, "buttons like the others")
	local a, b = K:PlaceOf("party"), K:PlaceOf("partypet")
	check(b[3] == a[3] and b[4] < a[4] - 40, "below the party")
	K:NudgePosition("party", 10, 0)
	check(K:PlaceOf("partypet")[3] == b[3] + 10, "and goes with it")
	db.partyWay = "column"
	K:RedrawGroup() G.tick()
	check(K:PlaceOf("partypet")[4] == K:PlaceOf("party")[4] and K:PlaceOf("partypet")[3] < K:PlaceOf("party")[3], "beside a party that goes downwards")
	K:NudgePosition("partypet", 0, 5)
	local own = K:PlaceOf("partypet")[4]
	K:NudgePosition("party", 0, 50)
	check(K:PlaceOf("partypet")[4] == own, "moved by itself it stays")
	db.partyWay = "auto"
	crew[2].pet.name = "Echo"
	W.fireEvent("UNIT_PET", "party1") G.tick()
	check(seen(list[1].name.text) == "Echo", "another pet of the same hunter")
	db.partyPets = "warlock"
	K:RedrawGroup() G.tick()
	check(#cells(G.headers[10]) == 1 and seen(cells(G.headers[10])[1].name.text) == "Zhaphyr", "only warlocks")
	db.raidPets = "hunter"
	for i, m in ipairs(crew) do m.group = i < 4 and 1 or 2 end
	G.join(crew, true)
	K:RedrawGroup() G.tick()
	check(raidPets:IsShown() and not pets:IsShown() and #cells(G.headers[11]) == 1 and cells(G.headers[11])[1].unit == "raidpet2", "in the raid its own choice")

	-- The healers' mana.
	local window, rows = GR.healerWindow, GR.healerRows
	local function count() local n = 0 for _, row in ipairs(rows) do if row:IsShown() then n = n + 1 end end return n end
	check(not window:IsShown(), "no window unless wanted")
	db.healers = "raid"
	K:RedrawGroup() G.tick()
	check(window:IsShown() and count() == 2 and seen(rows[1].name.text) == "Kael" and seen(rows[2].name.text) == "Mira", "both healers")
	check(seen(rows[2].bar.value) == 60 and rows[2].value:IsShown(), "with their mana")
	crew[5].mana = 20
	W.fireEvent("UNIT_POWER_UPDATE", "raid5", "MANA")
	check(seen(rows[2].bar.value) == 20, "which goes down")
	crew[5].dead, crew[5].health = true, 0
	W.fireEvent("UNIT_FLAGS", "raid5")
	check(rows[2].value.text == K.L["Dead"], "dead")
	crew[5].dead, crew[5].health = nil, 100
	W.fireEvent("UNIT_FLAGS", "raid5")
	check(rows[2].value.text ~= K.L["Dead"], "alive again")
	db.healersMe = false
	K:RedrawGroup() G.tick()
	check(count() == 1 and seen(rows[1].name.text) == "Mira", "without oneself")
	db.healersMe, db.healersWho = true, "class"
	K:RedrawGroup() G.tick()
	check(count() == 3, "all classes that heal")
	db.healersWho = "role"
	crew[1].role, crew[5].role = nil, nil
	G.join(crew, true) G.tick()
	check(count() == 3, "nobody has taken the role: likewise")
	G.join(crew) G.tick()
	check(not window:IsShown(), "in a party only if wanted")
	db.healers = "both"
	K:RedrawGroup() G.tick()
	check(window:IsShown(), "wanted")
	G.enterCombat()
	G.join({ crew[1], crew[2] }) G.tick()
	check(count() == 1 and #G.errors == 0 and (W.blockedMessages or 0) == 0, "somebody leaves in a fight: " .. tostring(G.errors[1]))
	db.partyPets = "both"
	K:NudgePosition("healers", 5, 0)
	check((W.blockedMessages or 0) == 0, "the healers' window can be moved in a fight, the pets stay untouched")
	G.leaveCombat()
	G.join({}) G.tick()
	check(not window:IsShown(), "alone: nothing")
	db.raidPets = "both"
	K:ShowGroupExample("raid") G.tick()
	local seenPets = 0
	for _, cell in ipairs(GR.cells) do if cell.pet and cell.holder.parent.cells and cell.holder.parent:IsShown() then seenPets = seenPets + 1 end end
	check(count() == 4 and seenPets == 7, "both in the example")
	K:ShowGroupExample(nil) G.tick()
	check(not window:IsShown(), "and gone with it")
	db.partyPets, db.raidPets, db.healers = "off", "off", "off"
end
db.on = false
K:RedrawGroup() G.tick()
local O = {}
H.loadModule("KaelUI_Options", O)
O.window:Show()
O.Show("group")
check(O.tabs.group.page.drops, "the page")
for _, look in ipairs({ "tiles", "lines", "bars" }) do
	db.party = look
	O.tabs.group.page.examples[1]:Click()
	O.tabs.group.page.examples[1]:Click()
end
O.Show("crew")
check(#O.tabs.crew.page.drops == 6, "the page for healers and pets")
O.tabs.crew.page.drops[1]:Click()
O.menu.list.rows[2]:Click()
check(db.healers == "raid", "switched on there")
O.Show("clicks")
local page = O.tabs.clicks.page
check(#page.drops == 12 and page.drops[1].text.text:find("(3)", 1, true) and page.drops[2].text.text:find("Healing Touch"), "the page for clicks")
K:SetClick("ctrl-1", "spell:20609")
check(press(b, 1, "ctrl-"):find("spell Ancestral Spirit"), "a click brings back the dead")
K:SetClick("ctrl-1", "rank:5185")
page.Refresh()
check(page.drops[4].more.text == "Rank 1" and not page.drops[4].text.text:find("Rank"), "the rank stands by itself at the right")
page.drops[4]:Click()
local rank
for _, row in ipairs(O.menu.list.rows) do if row.shown and row.item.value == "rank:5185" then rank = row.more.text end end
check(rank == "Rank 1" and O.menu.width > 240, "in the list too")
page.drops[5]:Click()
O.menu.pick("spell:774")
check(K:GetClick("alt-1") == "spell:774" and page.drops[1].text.text:find("(4)", 1, true), "choosing one")
page.drops[1]:Click()
O.menu.pick(2)
check(page.drops[2].text.text == K.L["Menu"], "the right button")
page.clear:Click()
check(K:CountClicks(1) == 4, "clearing asks first")
page.clear:Click()
check(K:CountClicks(1) == 0 and press(b, 1):find("^target") and press(b, 1, "shift-") == "nothing", "then all are gone")
K:SetClick("shift-1", "spell:774")
K:SetClick("1", "spell:5187")
check(press(b, 1, "shift-"):find("Rejuv") and press(b, 1, "ctrl-"):find("^target"), "shift is taken: ctrl")
K:SetClick("1", "target")
check(press(b, 1):find("^target"), "and back")
-- The card with the clicks.
K:ClearClicks()
K:SetClick("shift-1", "spell:774")
K:SetClick("shift-2", "rank:5185")
K:SetClick("alt-ctrl-1", "macro:Dispel")
local GR_card
for _, f in ipairs(W.frames) do if f.events and f.events.MODIFIER_STATE_CHANGED and f.events.UPDATE_MACROS then GR_card = f end end
local function said() local t = {} for _, x in ipairs(W.frames) do if x.kind == "FontString" and x.parent == GR_card and x:IsShown() and (x.text or "") ~= "" then t[x.text] = x end end return t end
db.on = true
check(not GR_card:IsShown(), "not there by itself")
G.combat = true
K:ToggleClickCard()
check(GR_card:IsShown() and (W.blockedMessages or 0) == 0, "the key shows it, in a fight too")
local words = said()
check(words["Rejuvenation"] and words["Healing Touch 1"] and words["Dispel"] and words[K.L["Take as target"]] and words[K.L["Ctrl + Alt"]] and not words[K.L["Middle"]] and words[K.L["Left"]] and not words[K.L["Alt"]], "all clicks in use, nothing empty")
G.held.shift = true
W.fireEvent("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
check(words["Rejuvenation"].alpha == 1 and words["Dispel"].alpha == 0.4, "the held key's line stands out")
G.held.shift, G.held.ctrl, G.held.alt = nil, true, true
W.fireEvent("MODIFIER_STATE_CHANGED", "LALT", 1)
check(words["Rejuvenation"].alpha == 0.4 and words["Dispel"].alpha == 1, "two keys")
G.held = {}
W.fireEvent("MODIFIER_STATE_CHANGED", "LALT", 0)
check(words["Rejuvenation"].alpha == 1 and words["Dispel"].alpha == 1, "none: all alike")
K:ToggleClickCard()
check(not GR_card:IsShown(), "and away again")
G.combat = false
db.card = "fight"
K:RedrawClickCard()
check(not GR_card:IsShown(), "in combat only")
W.fireEvent("PLAYER_REGEN_DISABLED")
G.combat = true
G.tick()
check(GR_card:IsShown(), "there as the fight begins")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check(not GR_card:IsShown(), "gone after it")
db.card, db.cardLook = "always", "icons"
K:RedrawClickCard()
local grip
for _, f in ipairs(W.frames) do if f.parent == GR_card and f.scripts and f.scripts.OnDragStart then grip = f end end
local mouse, x, y = GetCursorPosition, 100, 100
function GetCursorPosition() return x, y end
G.combat = true
grip.scripts.OnDragStart(grip)
x, y = 100 + 76.8, 100 - 76.8
grip.scripts.OnUpdate(grip, 0.1)
grip.scripts.OnDragStop(grip)
local kept = K:GetDB("Mover").clicks
check(kept and math.abs(kept[3] - 308) < 0.1 and math.abs(kept[4] + 258) < 0.1 and not grip.scripts.OnUpdate, "its upper edge moves it, in a fight too")
GetCursorPosition, G.combat = mouse, false
check(GR_card:IsShown() and not said()["Rejuvenation"] and said()[K.L["Menu"]], "only symbols, words where there is none")
db.card = "key"
K:RedrawClickCard()
check((W.blockedMessages or 0) == 0 and #G.errors == 0, "nothing blocked, no errors: " .. tostring(G.errors[1]))
G.finish()
