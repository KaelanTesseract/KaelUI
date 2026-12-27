-- The bar of consumables: kinds, what comes by itself, combat.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
dofile(lib .. "supplies.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local S = H.loadModule("KaelUI_Supplies", {})
G.uncached[107] = true
G.start(nil)
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local function shown() local n = {} for _, b in ipairs(S.buttons) do if b:IsShown() then n[#n + 1] = b.attrs.item:gsub("item:", "") end end return table.concat(n, ",") end
check(shown() == "100,101,106,102,5512,105,108", "by itself: food, drink, healing, mana, elixirs; the best first; no gear, nothing too high: " .. shown())
check(table.concat(G.calls, " "):find("load 107") and not shown():find("107"), "a thing the game does not know yet is asked for")
G.uncached[107] = nil
W.fireEvent("ITEM_DATA_LOAD_RESULT", 107, true)
G.tick()
check(shown() == "100,101,106,102,5512,105,108,107", "and comes when it does")
local one = S.buttons[1]
check(one.attrs.type == "item" and one.count.text == 12 and S.buttons[2].count.text == "", "how many; one alone needs no number")

-- The kinds.
S.plus.scripts.OnClick(S.plus)
local row = {}
for i, kind in ipairs(S.KINDS) do row[kind.key] = S.rows[i] end
check(row.heal.on and row.heal.count.text == 3 and not row.use.on and row.use.count.text == 1 and row.scroll.count.text == "", "each kind with what the bags hold of it")
row.heal:Click()
check(shown() == "100,101,105,108,107" and not row.heal.on, "a kind off: all of it is gone")
row.use:Click()
check(shown() == "100,101,105,108,107,104", "another on")
local kept = K:GetDB("Supplies").kinds[UnitGUID("player")]
check(kept.heal == false and kept.use == true and kept.food == nil, "kept for this character")

-- In a fight: counts go on, the buttons stay as they are.
G.enterCombat()
G.goods[100][5] = 0
table.remove(G.bag, 1)
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()
check(one.icon.alpha == 0.4 and one:IsShown() and one.attrs.item == "item:100", "used up in a fight: pale")
G.bag[#G.bag + 1] = 110
row.heal:Click()
check((W.blockedMessages or 0) == 0 and #S.buttons == 8, "chosen in a fight: waits")
G.leaveCombat()
G.tick()
check(shown() == "101,106,102,5512,105,110,108,107,104", "after it: the used up is gone, the new is there: " .. shown())
K:GetDB("Supplies").across = 1
K:RedrawSupplies()
check(S.holder.width == 32 and S.holder.height == 9 * 36 - 4, "one below the other")
G.bag = {}
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()
check(shown() == "" and #G.errors == 0, "empty bags: " .. tostring(G.errors[1]))
local O = H.loadModule("KaelUI_Options", {})
O.Show("supplies")
check(#G.errors == 0, "the settings page: " .. tostring(G.errors[1]))
G.finish()
