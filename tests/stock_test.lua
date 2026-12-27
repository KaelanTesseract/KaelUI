-- What every character has: written down, shown in its own window, searched, counted for the tooltips; and the guild bank.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
local H, W, check = G.H, G.W, G.check
local K, B = G.load(), {}
H.loadModule("KaelUI_Bags", B)
G.put(0, 1, 6948)
G.put(0, 2, 1, { count = 5 })
G.wears[1] = 7
local saved = dofile(lib .. "stock.lua")(G)
saved.version = 1
G.start(saved)
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
G.tick()
G.tick()
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local me = UnitGUID("player")
local own = KaelUIDB.Stock.chars[me]
check(own and own.name == "Kael" and own.bags[1].items[2].count == 5 and own.worn[1].items[1].id == 7, "one's own things are written down")
local list, total = K:WhoHas(1)
check(#list == 3 and list[1].mine and list[1].bags == 5 and list[2].name == "Bea Moonleaf" and list[2].bags == 4 and list[2].bank == 20 and list[3].name == "Friends" and list[3].bank == 50 and total == 79, "who has it, with the surname, and how many: " .. total)
G.put(0, 2, 1, { count = 7 })
W.fireEvent("BAG_UPDATE_DELAYED")
G.combat = true
G.tick()
check(K:WhoHas(1)[1].bags == 5, "not in a fight")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
G.tick()
check(K:WhoHas(1)[1].bags == 7, "but after it")
G.put(0, 2, 1, { count = 9 })
W.fireEvent("BAG_UPDATE_DELAYED")
W.fireEvent("PLAYER_LOGOUT")
check(K:WhoHas(1)[1].bags == 9, "the last change is kept at logout")
local bags = G.bags
G.bags = setmetatable({}, { __index = function(_, bag) return { size = bags[bag].size } end })
B.SaveStock()
check(K:WhoHas(1)[1].bags == 9, "bags not there yet don't wipe what is known")
G.bags = bags

ToggleAllBags()
B.window.people:Click()
local window = B.other
local function chip(pool, name) for _, own in ipairs(pool) do if own:IsShown() and own.text.text == name then return own end end end
local function shown() local n, by = 0, {} for _, f in ipairs(W.frames) do if f.parent == window and f.icon and f:IsShown() and type(f.icon.texture) == "number" and f.icon:IsShown() and f.scripts.OnEnter then n = n + 1 by[f.icon.texture - 1000] = f end end return n, by end
check(#G.errors == 0 and window:IsShown() and chip(window.owners, "Bea Moonleaf").on, "opens with the next character " .. tostring(G.errors[1]))
local n, by = shown()
check(n == 3 and by[1] and by[5] and by[4], "her bags: " .. n)
check(window.note.text:find("2 h") and window.note.text:find("12"), "when it was seen, and her gold: " .. window.note.text)
by[1].scripts.OnEnter(by[1])
chip(window.parts, "Bank"):Click()
n, by = shown()
check(n == 2 and by[2] and window.note.text:find("9 h"), "her bank " .. n .. window.note.text)
chip(window.parts, "Worn"):Click()
n, by = shown()
check(n == 1 and by[7], "what she wears " .. n)
chip(window.owners, "Friends"):Click()
n = shown()
check(n >= 1 and not chip(window.parts, "Worn"), "the guild bank")
chip(window.owners, "Search everywhere"):Click()
check(window.search:IsShown() and window.empty.text:find("Type"), "search")
window.search:SetText("heil")
window.search:GetScript("OnTextChanged")(window.search)
n, by = shown()
check(n == 1 and by[1], "each thing once " .. n)
window.search:SetText("zzz")
window.search:GetScript("OnTextChanged")(window.search)
check(shown() == 0 and window.empty.text == "Nothing found.", "nothing")
local cid = chip(window.owners, "Cid")
cid:GetScript("OnClick")(cid, "RightButton")
check(KaelUIDB.Stock.chars["Player-1-C"] and window.note.text:find("Forget Cid"), "forgetting asks")
cid:GetScript("OnClick")(cid, "RightButton")
check(not KaelUIDB.Stock.chars["Player-1-C"] and not chip(window.owners, "Cid"), "and forgets")
B.window.vault:Click()
check(B.bank:IsShown() and not window:IsShown(), "the bank takes its place")
B.window.people:Click()
check(window:IsShown() and not B.bank:IsShown(), "and the other way round")
ToggleAllBags()
check(not window:IsShown(), "closes with the bags")

-- The guild bank
local known, queried = {}, 0
local vault = { { "Potions", true, { [1] = { 1, 33 } } }, { "Empty", true, {} }, { "Secret", false, {} } }
function GetGuildInfo() return "Friends", "Rank", 1 end
function GetNumGuildBankTabs() return #vault end
function GetGuildBankTabInfo(i) return vault[i][1], 1, vault[i][2] end
function GetGuildBankItemInfo(tab, slot) local own = known[tab] and vault[tab][3][slot] if own then return 1000 + own[1], own[2], false, false, 1 end end
function GetGuildBankItemLink(tab, slot) local own = known[tab] and vault[tab][3][slot] return own and "item:" .. own[1] .. ":[Heiltrank]" end
local instant = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(id) return instant(tonumber(tostring(id):match("%d+"))) end
function QueryGuildBankTab(tab) known[tab], queried = true, queried + 1 W.fireEvent("GUILDBANKBAGSLOTS_CHANGED") end
W.fireEvent("GUILDBANKBAGSLOTS_CHANGED")
G.tick()
check(K:WhoHas(1)[3].bank == 50, "a tab not asked for is no empty tab")
W.fireEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 10)
for _ = 1, 5 do G.tick() end
check(queried == 2 and K:WhoHas(1)[3].bank == 33 and #KaelUIDB.Stock.guilds["Friends-Realm"].bags == 2, "every tab one may see is read " .. queried)
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
