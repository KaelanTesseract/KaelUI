-- The character in a window of our own.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
function UnitName() return "Kael", "Stone" end
G.gear = { [1] = { "Wolfshelm", 2, 58, 50, 100 }, [5] = { "Hemd des Sturms", 3, 63, 10, 100 }, [4] = { "Leinenhemd", 1, 1 }, [16] = { "Stab der Mitte", 4, 66, 100, 100 } }
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, me = K:GetDB("Windows"), M.character
local L_ = function(word) return K.L[word] end
local function last() return G.calls[#G.calls] end
local function shown(list) local n = 0 for _, f in ipairs(list) do if f:IsShown() then n = n + 1 end end return n end
local function slot(id) for _, s in ipairs(me.slots) do if s:IsShown() and s.own.id == id then return s end end end
local function row(name) for key, r in pairs(me.figures) do if r:IsShown() and key:find(name) then return r end end end

check(not me:IsShown(), "closed")
G.character("PaperDollFrame")
check(me:IsShown() and CharacterFrame.alpha == 0 and CharacterFrame.scale < 0.1, "ours, the game's unseen")
check(me.name.text == "Kael Stone", "both names")
check(shown(me.slots) == 18 and me.model:IsShown(), "every place but the unused ones: " .. shown(me.slots))
check(slot(1).level.text == 58 and slot(4).level.text == "" and slot(2).own.link == nil, "levels, none for a shirt")
check(slot(5).icon.vertexColor[2] < 0.5 and slot(1).icon.vertexColor[2] == 1, "red when about to break")
check(row("whole").Value.text == "53 %" and row("level").Value.text == "59.5", "durability and level together")
check(row("HEALTH").Label.text == "HEALTH" and row("HEALTH").Value.text == 4615 and not row("SPELLPOWER"), "figures, without empty ones")
row("ARMOR"):GetScript("OnEnter")(row("ARMOR"))
check(G.tip[1] == "ARMOR", "explained")

do -- the gear score, worked out by hand after the known formula
	local function One(place, quality, level, slot)
		G.places.Probe = place
		return { slot = slot or "ChestSlot", link = "[Probe]", quality = quality, level = level }
	end
	check(M.GearScore({ One("INVTYPE_CHEST", 3, 63) }) == 64, "blue chest, 63: (63 - 0.75) / 1.8 * 1.8618")
	check(M.GearScore({ One("INVTYPE_CHEST", 4, 66) }) == 75, "epic, 66: (66 - 0.25) / 1.6275 * 1.8618")
	check(M.GearScore({ One("INVTYPE_TRINKET", 2, 58) }) == 26, "green trinket, 58: (58 - 8) / 2 * 0.5625 * 1.8618")
	check(M.GearScore({ One("INVTYPE_CHEST", 5, 80) }) == 118, "legendary: as an epic, a third more")
	check(M.GearScore({ One("INVTYPE_CHEST", 1, 60) }) == 0, "white: next to nothing")
	local staff = One("INVTYPE_2HWEAPON", 4, 66, "MainHandSlot")
	check(M.GearScore({ staff }) == 150 and M.GearScore({ staff }, "HUNTER") == 150, "two hands count double")
	local all = {}
	for _ = 1, 8 do all[#all + 1] = One("INVTYPE_CHEST", 4, 66) end
	local score, quality = M.GearScore(all)
	check(score == 600 and quality == 3, "all together, with the colour of its step: " .. tostring(score))
	G.places.Bow = "INVTYPE_RANGED"
	local bow = { slot = "RangedSlot", link = "[Bow]", quality = 3, level = 63 }
	local blade = One("INVTYPE_WEAPON", 3, 63, "MainHandSlot")
	check(M.GearScore({ blade, bow }, "HUNTER") == 126 and M.GearScore({ blade, bow }, "WARRIOR") == 84, "a hunter lives by the bow: " .. M.GearScore({ blade, bow }, "HUNTER"))
	check(M.GearScore({ { slot = "ShirtSlot", link = "[Probe]", quality = 1, showy = true }, { slot = "HeadSlot" } }) == 0, "shirt and empty places: nothing")
	check(M.GearScore({ { slot = "HeadSlot", link = "[Probe]", quality = 3 } }) == nil, "not known yet: no wrong number")
	check(row("score") and row("score").Label.text == K.L["Gear score"] and row("score").Value.text == M.GearScore((M.Worn())), "it stands among the figures")
end

-- In a fight a figure may be kept from us.
G.figures.HEALTH = function() error("secret") end
W.fireEvent("UNIT_AURA", "player")
G.tick()
check(#G.errors == 0 and row("HEALTH").Value.text == 4615, "then the last one stays")
G.figures.HEALTH = 5000
W.fireEvent("UNIT_AURA", "player")
G.tick()
check(row("HEALTH").Value.text == 5000, "and is new afterwards")

do -- in a raid the range is secret, as some of the figures are
	local scroll = me.stats.scroll
	local seen = scroll.seen
	scroll.seen, scroll.hiddenRange = 60, H.secret(500)
	scroll.scripts.OnMouseWheel(scroll, -1)
	check(scroll:GetVerticalScroll() == 36 and #G.errors == 0, "the figures can be scrolled all the same")
	for _ = 1, 99 do scroll.scripts.OnMouseWheel(scroll, -1) end
	check(scroll:GetVerticalScroll() == scroll.all - 60, "down to their end")
	for _ = 1, 99 do scroll.scripts.OnMouseWheel(scroll, 1) end
	local all = scroll.all
	scroll.all = nil
	scroll.To(36)
	check(scroll:GetVerticalScroll() >= 0 and #G.errors == 0, "nor does a window without numbers of its own fail")
	scroll:SetVerticalScroll(0)
	scroll.seen, scroll.all, scroll.hiddenRange = seen, all, nil
end

-- Places.
slot(1):Click()
check(last() == "slot 1", "taken off")
do -- an oil waits for a weapon
	local weapon, calls = slot(1), #G.calls
	function weapon:GetLeft() return 40 end
	function weapon:GetBottom() return 300 end
	weapon:GetScript("OnEnter")(weapon)
	check(not M.giver or not M.giver:IsShown(), "nothing waits: the slot itself is there")
	G.oil = true
	weapon:GetScript("OnEnter")(weapon)
	local giver = M.giver
	check(giver and giver:IsShown() and giver:GetAttribute("target-slot") == weapon.own.id and giver:GetAttribute("type") == nil, "an oil waits: the game's button lies over the slot and only gives it that")
	function giver:IsMouseOver() return true end
	giver:GetScript("OnEnter")(giver)
	check(weapon.hover, "the slot still looks touched")
	giver:GetScript("OnUpdate")(giver)
	check(giver:IsShown(), "it stays while the oil waits")
	G.oil = false
	giver:GetScript("OnUpdate")(giver)
	check(not giver:IsShown() and not weapon.hover, "and goes when it is used")
	G.oil = true
	weapon:Click()
	check(giver:IsShown() and #G.calls == calls, "it began under the mouse: the first click only brings the button")
	G.enterCombat()
	check(not giver:IsShown(), "away before a fight")
	weapon:Click()
	check(#G.calls == calls and G.said(K.L["Not possible in a fight."]), "in a fight nothing is tried that would be blocked")
	G.leaveCombat()
	G.oil = false
end
slot(2):GetScript("OnEnter")(slot(2))
check(G.tip[1] == "NeckSlot", "an empty place says what it is")
G.modified = true
slot(1):Click()
check(last():find("link"), "linked")
G.modified = false
G.bags[1][2] = { id = 4, n = 1 }
G.fits[1] = { [1] = "worn", [202] = "bag" }
slot(1):Click("RightButton")
check(me.fits:IsShown() and shown(me.fits.tiles) == 1, "what fits, not what is worn")
me.fits.tiles[1]:Click()
check(last() == "slot 1" and G.calls[#G.calls - 1] == "pickup 1 2" and not me.fits:IsShown(), "put on")
do
	local before = #G.calls
	M.PutOn({ bag = 1, slot = 2, link = "something else" }, 1)
	check(#G.calls == before, "the bags changed since: nothing is touched")
end
slot(3):Click("RightButton")
check(me.fits:IsShown() and me.fits.none:IsShown(), "nothing fits")
slot(3):Click("RightButton")
check(not me.fits:IsShown(), "and away")

-- The other pages.
G.factions = { { name = "Horde", isHeader = true }, { name = "Orgrimmar", factionID = 1, reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 6000 },
	{ name = "Donnerfels", factionID = 2, reaction = 8, currentReactionThreshold = 42000, nextReactionThreshold = 42000, currentStanding = 42999, isWatched = true } }
me.tabs[2]:Click()
check(shown(me.lines) == 3 and shown(me.slots) == 0 and not me.model:IsShown(), "standings")
check(me.lines[2].bar.value == 0.5 and me.lines[2].says.text:find("3000 / 6000") and me.lines[3].bar.value == 1, "how far")
me.lines[1]:Click()
check(last() == "collapse 1", "folded")
me.lines[2]:Click()
check(last() == "watch 2", "watched")
me.lines[3]:Click()
check(last() == "watch 0", "no longer")
G.skills = { { name = "Berufe", isHeader = true, skillID = 11, parentSkillLineID = 0 }, { name = "Alchemie", rank = 150, maxRank = 300, modifier = 5, parentSkillLineID = 0, skillLineCategoryID = 11 },
	{ name = "Klasse", isHeader = true, skillID = 7, parentSkillLineID = 0 }, { name = "Kind", rank = 1, maxRank = 1, modifier = 0, parentSkillLineID = 3, skillLineCategoryID = 11 } }
G.character("SkillsFrame")
check(shown(me.lines) == 2 and me.lines[2].says.text == "150 (+5) / 300" and me.tabs[3].on, "the game's key opens the page")

-- Currencies.
G.tokens = { { name = "Ehre", isHeader = true, isHeaderExpanded = true }, { name = "Marken", iconFileID = 7, quantity = 40, maxQuantity = 100 }, { name = "Splitter", iconFileID = 8, quantity = 0, maxQuantity = 0 } }
me.tabs[4]:Click()
check(shown(me.lines) == 3 and me.lines[2].says.text == "40 / 100" and me.lines[2].bar.value == 0.4 and me.lines[2].icon.texture == 7, "currencies")
check(not me.lines[3].bar:IsShown() and me.lines[3].says.text == "0" and not me.lines[1].icon:IsShown(), "without a limit no line")
me.lines[1]:Click()
check(last() == "tokens 1 false", "folded")
me.lines[2]:GetScript("OnEnter")(me.lines[2])
check(G.tip[1] == "token 2", "explained")
CharacterFrame:Hide()
G.character("PaperDollFrame")
G.character("TokenFrame")
check(me:IsShown() and me.tabs[4].on, "the game's own key opens it here")

-- Statistics.
G.character("StatisticsFrame")
check(me:IsShown() and me.tabs[5].on and shown(me.lines) == 6, "the first group open, the others folded: " .. shown(me.lines))
check(me.lines[2].says.text == "12" and me.lines[3].says.text == "3g" and me.lines[4].says.text == "0", "numbers, money, nothing")
me.lines[5]:Click()
check(shown(me.lines) == 7 and me.lines[6].name.text == "Siege", "a group within")
me.lines[1]:Click()
check(shown(me.lines) == 2, "all folded")
check(not me.wear:IsShown(), "no sets here")

-- Enchantments.
G.character("PaperDollFrame")
check(not slot(1).charm:IsShown(), "nothing enchanted")
G.gear[1].charm, G.gear[1].says = 1503, "Enchanted: Healing Spells +11, Damage Spells +4"
G.gear[10] = { "Handschuhe", 2, 50 }
G.gear[10].charm, G.gear[10].says = 5, "Enchanted: Haste +1%"
G.gear[5].charm, G.gear[5].says, G.gear[5].typed = 928, "+3 All Stats", true
G.gear[16].charm, G.gear[16].says = 1900, "Enchanted: Crusader"
M.DrawCharacter()
check(slot(1).charm:IsShown() and not slot(4).charm:IsShown(), "beside the things")
check(slot(1).charm.text == "Healing +11\nSpell damage +4" and slot(1).charm.point[1] == "LEFT" and slot(1).charm.point[3] == "RIGHT", "to the right of those on the left, each bonus on its own line")
check(slot(10).charm.text == "Haste +1%" and slot(10).charm.point[1] == "RIGHT" and slot(10).charm.justifyH == "RIGHT", "to the left of those on the right")
check(slot(16).charm.text == "Crusader", "and at the hands")
G.gear[10] = nil
slot(16).scripts.OnEnter(slot(16))
check(table.concat(G.tip, " "):find("Often heals you."), "a mere name is explained")
G.gear[16].charm = 803
M.DrawCharacter()
check(slot(16).own.charm == "Crusader" and not slot(16).own.spell, "but only by the spell of that name")
G.gear[1].charm, G.gear[1].says = 77, nil
M.DrawCharacter()
check(slot(1).own.charm == L_("Enchanted"), "its words not here yet")
G.gear[1].says = "Enchanted: +5"
M.DrawCharacter()
check(slot(1).own.charm == "+5", "now they are")
G.gear[1].charm, G.gear[1].says = 78, H.secret("x")
M.DrawCharacter()
check(slot(1).own.charm == L_("Enchanted") and #G.errors == 0, "kept secret: " .. tostring(G.errors[1]))
db.character = "haze"
K:RedrawWindows()
check(slot(5).charm:IsShown() and slot(5).charm.text == "+3 All Stats" and not slot(4).charm:IsShown(), "below the name in a list")
db.character = "card"
K:RedrawWindows()

-- Titles.
G.titles = { { "Zwerg ", true, true }, { " Ahnenrufer", true, true }, { "Fremd", true, false }, { "Unsichtbar", false, true } }
me.tabs[6]:Click()
check(shown(me.lines) == 3 and me.lines[1].name.text == "No Title" and me.lines[1].says.text == L_("Worn") and me.lines[2].name.text == "Ahnenrufer", "the ones known, by name")
me.lines[2]:Click()
G.tick()
check(G.title == 2 and me.lines[2].says.text == L_("Worn") and me.lines[1].says.text == "", "worn")
me.lines[1]:Click()
check(G.title == -1, "and none")

-- The rank among players, also when the game's page is asked for.
G.character("PVPRankFrame")
check(me:IsShown() and me.tabs[7].on and shown(me.lines) == 1 and CharacterFrame.alpha == 0, "not known yet, but ours")
G.rank = { renownLevel = 3, renownReputationEarned = 200, renownLevelThreshold = 1000, currentWeekProgressiveMaxLevel = 4, previousWeekProgressiveMaxLevel = 3, maxLevel = 14 }
M.DrawCharacter()
check(me.lines[1].name.text == "Rank 3: PVP_RANK_7_0" and me.lines[1].bar.value == 0.2, "rank: " .. me.lines[1].name.text)
check(shown(me.lines) == 6 and me.lines[5].name.text == L_("For rank %d"):format(5) and me.lines[5].says.text == "" and me.lines[6].name.text == "Ein Umhang", "what comes next")
G.rank.renownLevel, G.rank.renownLevelThreshold = 0, 0
M.DrawCharacter()
check(me.lines[1].name.text == "Unranked" and #G.errors == 0, "no rank")

-- Sets: a panel beside the window.
G.character("PaperDollFrame")
G.items = { [201] = { "Helm der Flut", 3 }, [202] = { "Brust der Flut", 4 }, [203] = { "Ring der Flut", 2 }, [204] = { "Stab der Flut", 3 } }
G.bags[1] = G.bags[1] or {}
G.sets = { [1] = { "Heilung", true, ignored = { [4] = true }, parts = { [1] = { 201, 100001 } } },
	[2] = { "Kampf", false, 10, 7, 2, ignored = { [4] = true }, parts = { [1] = { 201, 100001 }, [5] = { 202, -1 }, [11] = { 203, 202 }, [16] = { 204, 10003 }, [15] = { 205, nil } } } }
me.wear:Click()
local sets = me.sets
local function tile(id) for _, t in ipairs(sets.tiles) do if t:IsShown() and t.own.id == id then return t end end end
local function parts() local t = {} for _, p in ipairs(sets.parts) do if p:IsShown() then t[#t + 1] = p end end return t end
check(sets:IsShown() and shown(sets.tiles) == 2 and sets.head.name.text == "Heilung" and sets.head.says.text == L_("Worn"), "the one worn is shown first")
check(sets.point[2] == me and sets.point[3] == "TOPRIGHT" and sets.height == me.height, "beside the window, as high")
check(not sets.head.wear:IsEnabled(), "it is on already")
tile(2):Click()
local p = parts()
local states = {}
for i, row in ipairs(p) do states[i] = row.own.state end
local text = table.concat(states, " ")
check(text:find("^missing missing bank bags") and text:find("worn") and p[1].own.id == 15 and p[2].name.text == "Brust der Flut" and p[2].says.text == L_("Missing"), "what is not on comes first: " .. text)
check(p[1].name.text == p[1].own.label, "a thing not known yet: its place")
for _, row in ipairs(p) do row.scripts.OnEnter(row) row.scripts.OnLeave(row) end
check(#G.errors == 0, tostring(G.errors[1]))
p[4]:Click()
check(last() == "slot 11", "one thing put on: " .. last())
p[3]:Click()
check(last() == "slot 11", "not from the bank")
local before = p[1].own
sets.area.scripts.OnMouseWheel(sets.area, -1)
check(sets.parts[1].own ~= before or not sets.rail:IsShown(), "further down")
sets.area.scripts.OnMouseWheel(sets.area, 9)
check(sets.parts[1].own.id == 15, "and up")
sets.head.wear:Click()
check(last() == "wear 2", "all of it put on")
G.locked = true
sets.head.wear:Click()
check(last() == "wear 2", "not while something is moving")
G.locked = nil

-- The symbol.
sets.head.icon:Click()
check(sets.pictures[1]:IsShown() and #parts() == 0 and sets.kinds.own.on, "pictures instead of things")
sets.kinds.things:Click()
check(#sets.pictures < 100 and sets.pictures[1].icon.texture == "Interface\\Icons\\Loose_Thing" and sets.pictures[2].icon.texture == 20001, "only what fits is made: " .. #sets.pictures)
sets.area.scripts.OnMouseWheel(sets.area, -1)
local picture = sets.pictures[1].own
check(picture == 20016, "two lines on: " .. tostring(picture))
sets.area.scripts.OnMouseWheel(sets.area, -10000)
check(sets.pictures[1]:IsShown(), "not past the end")
sets.area.scripts.OnMouseWheel(sets.area, 10000)
sets.pictures[3]:Click()
check(last() == "change 2 Kampf 20002" and tile(2).icon.texture == 20002 and #parts() > 0 and shown(sets.pictures) == 0, "taken: " .. last())

-- Names.
sets.head.rename:Click()
check(sets.field:GetText() == "Kampf", "its name to change")
sets.field:SetText("Heilung")
sets.add:Click()
check(last() == "change 2 Kampf 20002", "not one that is taken")
sets.field:SetText("Sturm")
sets.add:Click()
check(last() == "change 2 Sturm nil" and sets.head.name.text == "Sturm" and G.sets[2].icon == 20002 and sets.field:GetText() == "", "renamed: " .. last())

-- Saving and deleting.
tile(1):Click()
sets.head.save:Click()
check(last() == "change 2 Sturm nil" and sets.head.save.on, "asked first")
sets.head.save:Click()
check(last() == "save 1 true", "saved, the shirt still left alone")
sets.head.delete:Click()
check(last() == "save 1 true" and sets.head.delete.on, "asked")
tile(2):Click()
check(not sets.head.delete.on, "not for another one")
tile(1):Click()
sets.head.delete:Click()
sets.head.delete:Click()
check(last() == "delete 1", "deleted")
G.tick()
check(shown(sets.tiles) == 1 and sets.head.name.text == "Sturm", "the other one is shown")
sets.add:Click()
check(last() == "delete 1", "not without a name")
sets.field:SetText("Neu")
sets.add:Click()
G.tick()
check(last() == "create Neu 516" and shown(sets.tiles) == 2 and sets.head.name.text == "Neu", "a new one")
sets.field:SetText("Neu")
sets.add:Click()
local calls = #G.calls
sets.field:SetText("Ne")
sets.field:SetText("Neu")
sets.add:Click()
check(#G.calls == calls, "the name was changed in between: asked again")
check(last() == "create Neu 516", "the same name: asked")
sets.add:Click()
check(last() == "save 9 nil", "then saved over")
G.sets[3] = { "Drei" }
sets.field:SetText("Vier")
sets.add:Click()
check(last() == "save 9 nil", "no room")
G.sets = {}
M.DrawSets()
check(sets.none:IsShown() and not sets.head:IsShown() and shown(sets.tiles) == 0 and #G.errors == 0, "no sets: " .. tostring(G.errors[1]))
function UIParent:GetRight() return 700 end
function me:GetRight() return 900 end
M.DrawSets()
check(sets.point[1] == "TOPRIGHT" and sets.point[3] == "TOPLEFT", "no room on the right: on the left")
me.GetRight, UIParent.GetRight = nil, nil
me.tabs[2]:Click()
check(not sets:IsShown(), "closed with the page")
check(not me.more, "nothing left to go to the game's window for")
G.character("ReputationFrame") -- (the game shows its page anew each time it opens)
CharacterFrame:Hide()
G.tick()

-- Closing, also in a fight.
G.character("PaperDollFrame")
me.cross:Click()
check(last() == "hide" and not me:IsShown(), "closed")
G.character("PaperDollFrame")
G.enterCombat()
me.cross:Click()
check(not me:IsShown() and CharacterFrame:IsShown() and #G.errors == 0, "in a fight only ours goes")
CharacterFrame:Hide()
check(me:IsShown(), "the key opens it again")
me.cross:Click()
check(not me:IsShown(), "and it closes")
CharacterFrame:Show()
check(me:IsShown(), "then as ever")
me.cross:Click()
G.leaveCombat()
check(not CharacterFrame:IsShown() and not me:IsShown(), "after the fight both are closed")

-- Looks.
for _, look in ipairs({ "side", "haze", "card" }) do
	db.character = look
	K:RedrawWindows()
	G.character("PaperDollFrame")
	check(me.ground[look]:IsShown() and me.model:IsShown() == (look == "card") and #G.errors == 0, look .. " " .. tostring(G.errors[1]))
	if look == "side" then
		check(shown(me.slots) == 17 and slot(5).name.text == "Hemd des Sturms  10 %" and not me.stats.scroll:IsShown(), "a list, no empty tabard: " .. shown(me.slots))
		db.talk = "side"
		G.says = { text = "Hallo", active = {}, available = {}, options = {} }
		G.gossip()
		check(me.points[1][4] == M.talk:GetWidth(), "beside the talk")
		GossipFrame:Hide()
		G.tick()
		check(me.points[1][4] == 0, "and back")
	end
	CharacterFrame:Hide()
end
db.character = "game"
K:RedrawWindows()
G.character("PaperDollFrame")
check(not me:IsShown() and CharacterFrame.alpha == 1, "the game's own")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
