-- Fishing: the mode with its one key, pole and weapons, lure, sound, the quiet screen, the log and the guide.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
dofile(lib .. "supplies.lua")(G)
dofile(lib .. "fishing.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local F = {}
H.loadModule("KaelUI_Fishing", F)
G.start(nil)
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local f, cast = G.fish, KaelUI_FishCast
local function db() return K:GetDB("Fishing") end
local function wait(seconds) W.update(seconds or 0.3) end

-- Without skill or pole nothing begins.
f.skill = nil
SlashCmdList.KAELUI("fish")
check(not F.on and f.told:find("haven't learned"), "never learned: said")
f.skill = { 60, 75, 0 }
f.bags[6256], f.bags[6365], f.bags[6367] = nil, nil, nil
SlashCmdList.KAELUI("fish")
check(not F.on and f.told:find("no fishing pole"), "no pole: said")

-- On: the best pole one can hold, sound, key, bar.
f.bags[6256], f.bags[6365], f.bags[6367] = 1, 1, 1
SlashCmdList.KAELUI("fish")
G.tick()
wait()
check(F.on and f.worn[16] == 6365 and not f.worn[17], "the best pole for the skill: " .. tostring(f.worn[16]))
check(f.cvars.Sound_MusicVolume == "0" and f.cvars.Sound_SFXVolume == "1" and f.cvars.SoftTargetInteract == "3", "sound and the interact key set")
check(F.bar:IsShown() and f.bound.SPACE == "CLICK KaelUI_FishCast", "the bar, and the key casts: " .. tostring(f.bound.SPACE))
check(cast.attrs.type == "spell" and cast.attrs.spell == 7731, "with the spell that casts, not the one that opens the window: " .. tostring(cast.attrs.spell))
for _ = 1, 5 do wait() end
check(UIParent.alpha == 0 and Minimap.ignoreParentAlpha and ChatFrame1.ignoreParentAlpha and F.bar.ignoreParentAlpha, "all else is hidden; map, chat and bar stay")

-- A cast, and what was caught.
f.channel = 7731
W.fireEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
check(f.bound.SPACE == "INTERACTTARGET", "while the bobber floats the key reels in")
f.channel = nil
W.fireEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
check(f.bound.SPACE == "CLICK KaelUI_FishCast", "then it casts again")
f.loot = { { 6303, 2 } }
W.fireEvent("LOOT_READY")
W.fireEvent("LOOT_OPENED")
local log = KaelUIDB.FishLog[1411]
check(log.casts == 1 and log.seen == 1 and log.items[6303] == 1 and F.session.items[6303] == 2 and F.session.seen == 1, "caught once, though told twice")
f.isFish = false
f.channel = 7731
W.fireEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
f.channel = nil
W.fireEvent("LOOT_OPENED")
check(log.casts == 2 and log.seen == 1, "other loot is no catch")
f.isFish = true

-- The strip: how long the line stays out.
f.channel, f.out = 7731, GetTime() - 15
wait()
local full = F.bar:GetWidth() - 24
check(F.bar.done:IsShown() and math.abs(F.bar.done:GetWidth() / full - 0.5) < 0.05, "half of the time is over: " .. F.bar.done:GetWidth() .. " of " .. full)
f.out = GetTime() - 27
wait()
check(F.bar.done:GetWidth() / full < 0.12, "soon it comes in")
f.channel, f.out = nil, nil
wait()
check(not F.bar.done:IsShown(), "not out: empty")

-- Lures and food: one's own choice, by a click.
local function bags() W.fireEvent("BAG_UPDATE_DELAYED") end
local bar = F.bar
check(bar.noLure:IsShown() and not bar.tiles.lures[1], "no lure: said")
local narrow = bar:GetWidth()
f.bags[6529], f.bags[6530], f.bags[6533], f.bags[5476], f.bags[8957] = 3, 2, 1, 4, 1
bags()
local lures, foods = bar.tiles.lures, bar.tiles.foods
check(lures[1].word.text == "+50" and lures[2].word.text == "+25" and not lures[3] and lures[1].count.text == 2, "every lure one can use, the strongest first, with what it adds")
check(foods[1].word.text == "+18" and foods[2].word.text == "+5" and not bar.noLure:IsShown() and bar:GetWidth() > narrow, "and the food")
check(lures[1].use.attrs.item == "item:6530" and lures[1].use.attrs["target-slot"] == "16" and foods[1].use.attrs.item == "item:8957" and not foods[1].use.attrs["target-slot"], "a click puts it on, or eats")
check(cast.attrs.type == "spell", "the key never puts on a lure by itself")
check(bar.lure.text == "No lure on" and bar.food.text == "Not fed", "nothing on yet")
f.lure, f.fed = 600, 90
wait()
check(bar.lure.text == "Lure 10:00" and bar.food.text == "Food 1:30", "how long both last: " .. bar.food.text)
do -- the skill: all of it, pole and lure, food
	local was = f.skill
	f.skill = { 286, 300, 93 }
	W.fireEvent("SKILL_LINES_CHANGED")
	wait()
	check(bar.skill.text == "Fishing 379 (+75/+18)/300", "with lure and food: " .. bar.skill.text)
	local fed = f.fed
	f.fed, f.skill = nil, { 286, 300, 75 }
	W.fireEvent("SKILL_LINES_CHANGED")
	wait()
	check(bar.skill.text == "Fishing 361 (+75)/300", "without food: " .. bar.skill.text)
	f.skill = { 286, 300, 0 }
	W.fireEvent("SKILL_LINES_CHANGED")
	wait()
	check(bar.skill.text == "Fishing 286/300", "with nothing: " .. bar.skill.text)
	f.fed, f.skill = fed, was
	W.fireEvent("SKILL_LINES_CHANGED")
	wait()
end
do -- the food's effect: never read in a fight, and quiet where the game says nothing
	local read, lock, secret = C_UnitAuras.GetPlayerAuraBySpellID, InCombatLockdown, issecretvalue
	local asked = 0
	C_UnitAuras.GetPlayerAuraBySpellID = function(id) asked = asked + 1 return read(id) end
	InCombatLockdown = function() return true end
	check(F.FoodLeft() == 0 and asked == 0, "in a fight the food isn't asked for")
	InCombatLockdown = lock
	issecretvalue = function() return true end
	check(F.FoodLeft() == 0 and asked == 1, "secret: nothing said")
	issecretvalue = secret
	C_UnitAuras.GetPlayerAuraBySpellID = function() error("secret") end
	check(F.FoodLeft() == 0, "refused: nothing said, no error")
	C_UnitAuras.GetPlayerAuraBySpellID = read
	check(F.FoodLeft() > 0, "else its time")
end
for _, tile in ipairs({ lures[1], foods[1], bar.guide, bar.cast, bar.stop, bar.noLure }) do tile.scripts.OnEnter(tile) end
f.lure, f.fed = 0, nil
f.bags[6530] = 0
bags()
check(lures[1].word.text == "+25" and lures[1].use.attrs.item == "item:6529" and not lures[2]:IsShown(), "used up: gone")
f.bags[6530] = 2
bags()

-- What can be opened.
local function open() return bar.tiles.opens[1] end
check(not open(), "nothing to open: no button")
f.loots[21113], f.loots[7973], f.loots[4632] = true, true, "locked"
f.bags[4632] = 1
bags()
check(not open(), "a lockbox: neither")
f.bags[21113], f.bags[7973] = 1, 3
bags()
local wide = bar:GetWidth()
check(open():IsShown() and open().count.text == 4 and open().word.text == "Open it", "clams and trunk: one button, how many there are")
local at = open().use.attrs.item
local bag, slot = at:match("^(%d+) (%d+)$")
check(C_Container.GetContainerItemInfo(tonumber(bag), tonumber(slot)).itemID == 7973 and not open().use.attrs["target-slot"], "a click opens the first, by its place in the bag: " .. at)
open().scripts.OnEnter(open())
f.bags[7973] = 0
bags()
bag, slot = open().use.attrs.item:match("^(%d+) (%d+)$")
check(F.opens[1].count == 1 and C_Container.GetContainerItemInfo(tonumber(bag), tonumber(slot)).itemID == 21113, "then the next")
f.bags[21113], f.bags[4632] = 0, 0
bags()
check(not open():IsShown() and bar:GetWidth() < wide, "all open: gone")

-- By the key, if the settings say so.
db().lure = "best"
wait()
check(cast.attrs.type == "item" and cast.attrs.item == "item:6530" and cast.attrs["target-slot"] == "16", "the best first")
f.lure = 600
wait()
check(cast.attrs.type == "spell" and not cast.attrs.item, "one is on: cast")
f.lure = 0
db().lure = "weak"
wait()
check(cast.attrs.item == "item:6529", "or the weakest")
db().lure = "need"
wait()
check(cast.attrs.type == "spell" and bar.fits.text == "Nothing gets away", "none where nothing gets away anyway")
f.map = 1440
wait()
check(cast.attrs.item == "item:6530" and bar.fits.text == "Some get away", "but where it helps")
db().lure, f.map = "click", 1411

-- The key is only borrowed.
f.moving = true
W.fireEvent("PLAYER_STARTED_MOVING")
check(not f.bound.SPACE, "walking: the key does its usual work")
f.moving = false
W.fireEvent("PLAYER_STOPPED_MOVING")
check(f.bound.SPACE, "standing: ours again")
WorldMapFrame:Show()
for _ = 1, 5 do wait() end
check(not f.bound.SPACE and UIParent.alpha == 1 and not Minimap.ignoreParentAlpha, "a window: the key and the whole interface are back")
WorldMapFrame:Hide()
for _ = 1, 5 do wait() end
check(UIParent.alpha == 0, "closed: quiet again")

-- A fight.
G.enterCombat()
check(not F.on and not f.bound.SPACE and UIParent.alpha == 1 and not F.bar:IsShown(), "a fight ends it at once")
check(f.cvars.Sound_MusicVolume == "0.4" and f.cvars.Sound_SFXVolume == "0.7" and f.cvars.SoftTargetInteract == "1" and not next(KaelUIDB.FishGame), "the game's settings are as before")
G.leaveCombat()
for _ = 1, 4 do G.tick() end
check(f.worn[16] == 900 and f.worn[17] == 901 and not KaelUIDB.FishHands["Player-1-A"], "weapon and shield are back")
check((W.blockedMessages or 0) == 0, "nothing the fight forbids")

-- By the pole alone; taken off by hand.
f.equip(6365)
G.tick()
check(F.on, "a pole put on: it begins")
f.equip(900)
G.tick()
check(not F.on and not KaelUIDB.FishHands["Player-1-A"], "taken off: it ends, and nothing is put on")
f.equip(901)
for _ = 1, 3 do G.tick() end
db().auto = false
f.equip(6365)
G.tick()
check(not F.on, "not if switched off")
f.equip(900)
f.equip(901)
for _ = 1, 3 do G.tick() end

-- Dead: weapons once alive.
K:ToggleFishing()
G.tick()
f.dead = true
W.fireEvent("PLAYER_DEAD")
for _ = 1, 3 do G.tick() end
check(not F.on and f.worn[16] == 6365, "dead: the pole stays for now")
f.dead = false
W.fireEvent("PLAYER_UNGHOST")
for _ = 1, 4 do G.tick() end
check(f.worn[16] == 900 and f.worn[17] == 901, "alive: the weapons are back")

-- A fishing time in which the game crashed.
KaelUIDB.FishGame.Sound_MusicVolume = "0.4"
f.cvars.Sound_MusicVolume = "0"
F.ResetGame()
check(f.cvars.Sound_MusicVolume == "0.4", "the sound comes back at the next login")

-- The guide.
f.skill = { 130, 150, 25 }
K:ToggleFishGuide()
local guide = F.guide
check(guide:IsShown() and guide.place.text == "Map 1411" and guide.based.text:find("50 catches, 1 of them"), "where one stands: " .. tostring(guide.based.text))
check(guide.fishRows[1].share.text == "94 %" and guide.fishRows[1].own.text == "yours: 1", "how often, and how many oneself caught: " .. tostring(guide.fishRows[1].share.text))
check(#guide.rows == 46 and guide.step.text:find("Booty Bay"), "all waters, and where the next rank is")
local function shown() local n = 0 for _, row in ipairs(guide.rows) do if row:IsShown() then n = n + 1 end end return n end
guide.suit:Click()
check(shown() == 14, "only those that suit: " .. shown())
for _, row in ipairs(guide.rows) do if row:IsShown() and row.zone.map == 1440 then row:Click() end end
check(guide.place.text == "Map 1440" and guide.based.text:find("Nobody"), "a water nobody told of")
-- What it brings
check(guide.worth.text == "" and guide.priced.text == "", "no list, no prices")
local prices, vendor = {}, {}
C_Item.GetItemInfo = function(id) return "thing", nil, 1, 1, 1, "", "", 1, "", 1, vendor[id] end
local function pick(map) for _, row in ipairs(guide.rows) do if row:IsShown() and row.zone.map == map then row:Click() end end end
guide.all:Click()
pick(1411)
check(guide.priced.text:find("full scan") and guide.fishRows[1].price.text == "", "nothing known: what to do")
function K:AuctionPrice(id) if prices[id] then return prices[id], time() - 7200 end end
local first, second = guide.fishRows[1].id, guide.fishRows[2].id
prices[first], prices[second], vendor[second] = 1000, 10, 50
F.DrawGuide()
check(guide.fishRows[1].price.text == K.UI.Coins(1000) and guide.fishRows[2].price.text:find(K.L["Vendor"]), "the auction's price, or the vendor's where that is more")
check(guide.priced.text:find("2 hours ago"), "how old: " .. guide.priced.text)
local shares = {}
for _, one in ipairs((F.Catches(1411))) do shares[one.id] = one.share end
check(math.abs(F.WaterWorth(1411) - (950 * shares[first] + 50 * shares[second])) < 1e-6 and guide.worth.text ~= "", "a catch on average, after the auction house's cut")
guide.dear:Click()
local last, wasRough = math.huge, false
for _, row in ipairs(guide.rows) do if row:IsShown() then
	local worth, all = F.WaterWorth(row.zone.map)
	if all < 30 and not wasRough then wasRough, last = true, math.huge end
	check(worth <= last and (all < 30) == wasRough, "the best paid first, rough ones after them")
	last = worth
end end
guide.dear:Click()
check(guide.rows[1].need.text:find("–") and guide.rows[1].need.text:find("%d"), "and back to the skill")
guide:GetScript("OnKeyDown")(guide, "ESCAPE")
check(not guide:IsShown(), "escape closes it")
K:PickFish(nil, "RightButton")
check(F.on, "the button at the map: right starts")
G.tick()
K:PickFish(nil, "LeftButton")
check(guide:IsShown(), "left opens the guide")
F.bar.stop:Click()
for _ = 1, 4 do G.tick() end
check(not F.on and f.worn[16] == 900, "the weapons on the bar end it")
F.bar.caught.scripts.OnEnter(F.bar.caught)

-- The settings.
local O = H.loadModule("KaelUI_Options", {})
O.Show("fishing")
check(#G.errors == 0, "the settings page: " .. tostring(G.errors[1]))
G.finish()
