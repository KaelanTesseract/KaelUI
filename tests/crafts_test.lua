-- Professions: what is read, the list and its filters, the prices, the making, and how our window follows the game's.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
check(#G.errors == 0, "starts without errors " .. tostring(G.errors[1]))
local window, L, db = M.crafts, K.L, K:GetDB("Windows")
G.jobs = { { "Mining", 1, 80, 150, 186, spells = { { 11, "Find Minerals", 5 } } }, { "Alchemy", 2, 274, 300, 171, spells = { { 21, "Alchemy", 6, true } } },
	{ "Enchanting", 3, 100, 150, 333, spells = { { 31, "Enchanting", 7, true }, { 32, "Disenchant", 8 } } } }
G.categories = { "Potions", "Elixirs" }
for id, t in pairs({ [501] = { "Mana Potion", 1 }, [502] = { "Giants", 2 }, [503] = { "Hood", 3, "INVTYPE_HEAD" }, [504] = { "Robe", 1, "INVTYPE_CHEST" }, [601] = { "Sungrass", 1 }, [602] = { "Vial", 1 } }) do G.goods2[id] = t end
G.crafts = { { id = 1, name = "Mana Potion", hard = 1, category = 1, item = 501, needs = { { 601, 2 }, { 602, 1 } }, count = 4, text = "Restores mana." },
	{ id = 2, name = "Old Potion", hard = 3, category = 1, item = 504, needs = { { 602, 1 } }, count = 9 },
	{ id = 3, name = "Giants", hard = 0, category = 2, item = 502, needs = { { 501, 1 } }, count = 0, points = 2 },
	{ id = 4, name = "Hood", hard = 2, category = 2, item = 503, needs = { { 602, 3 } }, count = 1, tool = { "Lab", false } },
	{ id = 5, name = "Unknown", hard = 0, category = 1, item = 502, needs = {}, unknown = true } }
G.have = { [601] = 9, [602] = 11, bank = 3 }
local function names() local t = {} for _, r in ipairs(window.rows) do if r:IsShown() then t[#t + 1] = r.name.text end end return table.concat(t, ", ") end
local function row(name) for _, r in ipairs(window.rows) do if r:IsShown() and r.name.text == name then return r end end error("no row " .. name .. ": " .. names()) end
local function last() return G.calls[#G.calls] end
local function fresh() G.tick() G.tick() end
local about = window.about

-- Opening: the game's window unseen, the first profession with recipes by itself.
check(not window:IsShown(), "closed at first")
G.openCrafts()
check(window:IsShown() and ProfessionsFrame.alpha == 0, "the game's window opens unseen, ours shows")
fresh()
check(G.openLine == 171 and window.name.text == "Alchemy" and window.skill.text == "274 / 300", "goes on to the first profession that has recipes")
check(window.tabs[1].text.text == "Alchemy" and window.tabs[2].text.text == "Enchanting" and not (window.tabs[3] and window.tabs[3]:IsShown()), "professions without recipes have no word")
check(#window.abilities == 2 and window.abilities[1].spell == 11 and window.abilities[2].spell == 32, "their other spells are pictures")
check(names() == "Potions, Mana Potion, Old Potion, Elixirs, Giants, Hood", "by kind, the hard ones first, only learned ones: " .. names())
check(row("Mana Potion").count.text == 4 and row("Giants").count.text == "", "how many can be made")

-- The chosen one.
check(about.name.text == "Mana Potion" and about.chance.text:find(L["Often a skill point"], 1, true) and about.chance.text:find("290", 1, true), "the first is chosen, with its chance")
check(about.materials[1].count.text == "9 / 2" and about.materials[1].name.text == "Sungrass" and about.words.text == "Restores mana.", "materials and words")
row("Giants"):Click("LeftButton")
check(about.name.text == "Giants" and about.note.text == L["Materials are missing."], "says why it can't be made")
local before = #G.calls
about.make:Click()
check(#G.calls == before, "and makes nothing")
about.materials[1]:Click()
check(about.name.text == "Mana Potion", "a material that can be made leads to its recipe")
row("Hood"):Click("LeftButton")
check(about.note.text == L["You need: %s"]:format("Lab"), "a missing tool")

-- Filters.
window.chips.make:Click()
check(names() == "Potions, Mana Potion, Old Potion, Elixirs, Hood", "what can be made: " .. names())
window.chips.points:Click()
check(names() == "Potions, Mana Potion, Elixirs, Hood", "and brings points: " .. names())
window.chips.make:Click()
window.chips.points:Click()
window.search:SetText("sungrass")
check(names() == "Potions, Mana Potion", "search also by material: " .. names())
window.search:SetText("")
window.chips.slot:Click()
row("Potions"):Click("LeftButton")
check(names() == "Potions, Elixirs, Giants, Hood", "a kind folds up: " .. names())
row("Potions"):Click("LeftButton")

-- Not learned yet: from the data addon, with where they come from.
G.recipeData = { Recipes = { [1] = { 171, { 1, 2, 3, 4 }, {}, false, false }, [70] = { 171, { 250, 265, 280, 295 }, { 601, 2 }, { 502, 1 }, 900 }, [71] = { 171, { 290, 300, 310, 320 }, { 602, 1 }, { 501, 2 }, false },
		[72] = { 171, { 10, 20, 30, 40 }, {}, false, false }, [73] = { 164, { 1, 2, 3, 4 }, {}, false, false } },
	RecipeNames = { [70] = "Giant Elixir", [71] = "Great Potion", [72] = "Lost Brew", [73] = "Axe" }, RecipeMeta = {}, Trainers = { [71] = { { 5, 2000, 290 }, { 6, 2000, 290 } } },
	Npcs = { [5] = { "Whuut", "H", { "Orgrimmar", 1454, 50, 60 } }, [6] = { "Tel'Athir", "A", { "Stormwind", 1453, 1, 2 } }, [7] = { "Ogre", false, { "Felwood", 1448, 10, 20 } } },
	Drops = { [900] = { { 7, 1.5 } } }, PolestarSources = { [900] = { { "w", 40, 50 } } }, CorrectionSources = {} }
window.chips.missing:Click()
check(names() == L["You can learn these now"] .. ", Giant Elixir, " .. L["Your skill is too low yet"] .. ", Great Potion, " .. L["Nobody knows where from"] .. ", Lost Brew", "what is missing: " .. names())
check(row("Great Potion").count.text == 290 and not window.chips.profit:IsShown(), "with the skill it takes")
check(about.name.text == "Giant Elixir" and not about.make:IsShown() and not about.favorite:IsShown(), "the first is shown, without making")
check(about.sources[1].name.text == "Ogre" and about.sources[1].more.text == "1.5 %" and about.sources[2]:IsShown(), "dropped by, near ones first")
about.sources[1]:Click()
check(G.pin and G.pin.uiMapID == 1448 and G.pin.position.x == 0.1 and last() == "follow pin true", "a click marks it on the map")
row("Great Potion"):Click("LeftButton")
check(about.sources[1].name.text == "Whuut" and not about.sources[2]:IsShown(), "only trainers of our side")
window.search:SetText("lost")
check(names() == L["Nobody knows where from"] .. ", Lost Brew", "search")
window.search:SetText("")
window.chips.missing:Click()
check(about.name.text ~= "Great Potion" and about.make:IsShown(), "and back to the learned ones")

-- Prices: from the vendor and the auction house.
G.auctions = { { itemKey = { itemID = 501 }, minPrice = 1000 }, { itemKey = { itemID = 601 }, minPrice = 100 }, { itemKey = { itemID = 602, itemSuffix = 7 }, minPrice = 1 } }
W.fireEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
check((K:AuctionPrice(601)) == 100, "other modules can ask")
check(M.PriceOf(601) == 100 and M.PriceOf(602) == nil, "auctions are remembered, things with a suffix are not")
W.fireEvent("COMMODITY_SEARCH_RESULTS_UPDATED", 602)
check(M.PriceOf(602) == 77, "materials too")
KaelUIDB.Prices.vendors[602] = 50
check(M.PriceOf(602) == 50, "the vendor's price counts first")
local worth = M.CraftWorth(M.FindCraft(1))
check(worth.cost == 250 and worth.sale == 950 and worth.profit == 700, "cost, sale and profit")
check(M.CraftWorth(M.FindCraft(3)).lacks == 502, "says what has no price")
window.chips.profit:Click()
check(names():find("^" .. L["Most profit first"] .. ", Mana Potion"), "most profit first: " .. names())
window.chips.profit:Click()

-- Favorites and the quest list.
row("Hood"):Click("RightButton")
fresh()
check(names() == L["Favorites"] .. ", Hood, Potions, Mana Potion, Old Potion, Elixirs, Giants", "favorites on top: " .. names())
row("Mana Potion"):Click("LeftButton")
about.track:Click()
check(G.tracked[1] == true and about.track.on, "on the quest list")

-- Making.
about.count:SetText("3")
about.make:Click()
check(last() == "craft 1 3 {}", "makes three: " .. tostring(last()))
G.recasts = 2
local now = GetTime()
UnitCastingInfo = function() return "x", "x", 1, now * 1000, now * 1000 + 3000 end
W.fireEvent("UNIT_SPELLCAST_START", "player")
local at, all, rest = M.CraftRun()
check(at == 1 and all == 3 and math.abs(rest - 9) < 0.01, "one of three, nine seconds left " .. tostring(rest))
W.fireEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
check(M.CraftRun() == nil, "stopped by moving")
about.count:SetText("99")
about.make:Click()
check(last() == "craft 1 4 {}", "never more than there is material for")
about.all:Click()
check(last() == "craft 1 4 {}", "all of them")

-- Enchanting.
G.crafts = { { id = 8, name = "Enchant Chest", hard = 0, category = 1, enchant = true, needs = { { 602, 1 } }, count = 5 } }
G.wearables = { "Robe", "Scroll" }
window.tabs[2]:Click()
fresh()
check(window.name.text == "Enchanting" and about.name.text == "Enchant Chest" and about.enchant:IsShown(), "another profession by its word")
about.make:Click()
check(last() == "craft 8 1 {}", "without a thing the game asks for a click on it")
about.enchant:Click()
window.menuChips[2]:Click()
about.make:Click()
check(last() == "enchant 8 1 {} {}", "or straight onto the chosen thing: " .. last())
window.abilities[2].GetLeft, window.abilities[2].GetBottom = function() return 10 end, function() return 10 end
window.abilities[2]:GetScript("OnEnter")(window.abilities[2])
check(window.caster:IsShown() and window.caster:GetAttribute("spell") == 32, "disenchanting by the secure button")

-- Closing, also in a fight, the game's own window and other people's recipes.
W.fireEvent("PLAYER_REGEN_DISABLED") -- (comes just before the lock)
G.combat = true
check(not window.caster:IsShown(), "the secure button leaves before a fight")
window.cross:Click()
check(not window:IsShown() and ProfessionsFrame:IsShown(), "in a fight only ours closes")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check(not ProfessionsFrame:IsShown(), "the game's follows after it")
G.openCrafts()
fresh()
window.game:Click()
check(not window:IsShown() and ProfessionsFrame.alpha == 1, "the game's own window")
ProfessionsFrame:Hide()
G.linked = true
G.openCrafts()
fresh()
check(not window:IsShown() and ProfessionsFrame.alpha == 1, "other people's recipes stay in the game's")
ProfessionsFrame:Hide()
G.linked = false
-- a link in the chat: the game's window, also while the game does not know yet whose it is
SetItemRef("trade:Player-1:7411:333", "[Enchanting]", "LeftButton")
G.openLine = nil
W.fireEvent("TRADE_SKILL_SHOW")
G.openCrafts()
check(not window:IsShown() and ProfessionsFrame.alpha == 1 and M.craftLink ~= nil and M.craftLink.came, "a clicked link opens in the game's window") G.linked = true -- (now the game knows)
G.tick()
check(G.openLine == nil, "and our own profession is not put over it")
fresh() fresh()
check(M.craftLink == nil and #G.asked == 0, "then it is over, not asked again")
G.linked = false ProfessionsFrame:Hide()
SetItemRef("trade:Player-1:7411:333", "[Enchanting]", "LeftButton")
fresh() fresh()
check(#G.asked == 0 and M.craftLink == nil and not window:IsShown(), "no answer: said")
local noted = K:GetShared("CraftLinks")
check(#noted == 2 and noted[1] == "7411:333 came yes shown yes: _G.SetItemRef=OtherAddon" and noted[2]:find("came no"), "and noted, without whose it was: " .. tostring(noted[1]))
SetItemRef("item:5", "[Thing]", "LeftButton")
check(M.craftLink == nil, "other links are not ours")
db.crafts = "game"
G.openCrafts()
fresh()
check(not window:IsShown() and ProfessionsFrame.alpha == 1, "the game's by choice")
check(#G.errors == 0, "no errors " .. tostring(G.errors[1]))
G.finish()
