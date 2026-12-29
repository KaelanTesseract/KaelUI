-- The cheapest way to a higher skill: reckoned from the prices of now, and its window.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
local L, bags, spells, side, led = K.L, {}, {}, "Horde", nil
C_Item.GetItemCount = function(id) return bags[id] or 0 end
C_Item.GetItemNameByID = function(id) return "Item " .. id end
C_Item.GetItemIconByID = function(id) return id end
C_Spell.GetSpellName = function(id) return "Spell " .. id end
C_Map.GetMapInfo = function(map) return { name = "Map " .. map } end
C_Map.GetBestMapForUnit = function() return 1454 end
UnitFactionGroup = function() return side end
IsPlayerSpell = function(id) return spells[id] or false end
function K:LeadTo(_, name, map, x, y) led = { name, map, x, y } end
local LINEN, WOOL, BOLT, THREAD = 2589, 2592, 2996, 2320
local data = M.PlanData()

-- ---- the data
local people, bad = {}, {}
for line, list in pairs(data.recipes) do
	for _, r in ipairs(list) do
		if not (r[3] <= r[4] and #r[5] > 0 and #r[5] % 2 == 0) then bad[#bad + 1] = r[1] end
		if r[6] > 0 and not data.goods[r[6]] then bad[#bad + 1] = r[1] end
		for _, way in ipairs({ r.t or false, r.v or false }) do
			for i = 2, way and #way or 0 do people[way[i]] = true end
			if way and #way < 2 then bad[#bad + 1] = r[1] end
		end
	end
	check(#list >= 15, "recipes of " .. line)
end
for n in pairs(people) do if not data.people[n] then bad[#bad + 1] = "npc" .. n end end
check(#bad == 0, "every recipe is whole, and who has it is known " .. table.concat(bad, " ", 1, math.min(5, #bad)))

-- ---- the way
G.jobs = { { "Tailoring", 1, 1, 75, 197, spells = {} } }
local function Plan(line, from, to, way) return M.PlanWay(M.PlanBook(line), from, to, way) end
local function Whole(plan)
	local at, cost, back = plan.from, 0, 0
	for _, step in ipairs(plan.steps) do
		if step.from ~= at then return false end
		at, cost, back = step.to, cost + (step.cost or 0), back + (step.back or 0)
	end
	return at == plan.to and math.abs(cost - plan.spent - plan.learned) < 0.01 and math.abs(back - plan.back) < 0.01
end
local none = Plan(197, 1, 75, "best")
check(none.gap == 74 and none.left > 0, "without prices there is no way, and it says so")
M.KeepPrice(LINEN, 20)
M.KeepPrice(WOOL, 60)
local first = Plan(197, 1, 75, "vendor")
check(first.gap == 0 and Whole(first), "with prices there is one, whole and without gaps")
check(first.steps[1].recipe.id == 2963, "it starts with bolts " .. tostring(first.steps[1].recipe.id))
local function Buys(plan, item) for _, own in ipairs(plan.shop) do if own.item == item then return own.count end end return 0 end
check(Buys(first, LINEN) > 0 and Buys(first, BOLT) == 0, "bolts are made of linen, for nobody sells them")
for _, own in ipairs(first.shop) do if own.item == THREAD then check(own.vendor, "thread is a vendor's") end end
M.KeepPrice(BOLT, 10)
local bought = Plan(197, 1, 75, "vendor")
check(Buys(bought, BOLT) > 0 and bought.total < first.total, "bolts cheaper than their linen are bought: every price counts anew")
KaelUIDB.Prices.auctions[GetRealmName()][BOLT] = nil
M.KeepPrice(LINEN, 2000)
local dear = Plan(197, 1, 75, "vendor")
check(dear.total > first.total * 5, "dear linen makes a dear way")
M.KeepPrice(LINEN, 20)
local wants = M.PlanBook(197)
local costs = {}
for _, way in ipairs(M.PLAN_WAYS) do
	local plan = M.PlanWay(wants, 1, 75, way)
	costs[way] = plan.total
	check(Whole(plan), "whole: " .. way)
end
check(costs.best <= costs.vendor and costs.best <= costs.auction and costs.best <= costs.keep and costs.keep >= costs.vendor, "the best way is never dearer than the others")

-- What things bring
local gear
for item, own in pairs(data.goods) do if own[4] == 4 and own[2] == 2 and own[3] > 15 and own[3] <= 20 and own[5] == 0 and (not gear or item < gear) then gear = item end end
check(M.PlanWorth(gear, "dust") == data.goods[gear][1], "nothing known of the dust: the vendor takes it")
M.KeepPrice(10940, 100) M.KeepPrice(10939, 400) M.KeepPrice(10978, 1000)
local dust = 0.95 * (0.75 * 2.5 * 100 + 0.2 * 1.5 * 400 + 0.05 * 1000)
check(math.abs(M.PlanDust(gear) - dust) < 0.01, "armor of level 20: mostly dust " .. tostring(M.PlanDust(gear)))
check(select(2, M.PlanWorth(gear, "dust")) == "dust" and select(2, M.PlanWorth(gear, "best", false)) == "vendor", "it counts for the best way only with an enchanter")
M.KeepPrice(gear, 90000)
check(select(2, M.PlanWorth(gear, "best", true)) == "auction" and M.PlanWorth(gear, "keep") == 0, "or the auction house takes it")

-- Who may learn what
local fees = {}
for _, own in ipairs({ "Horde", "Alliance" }) do
	side = own
	fees[own] = #M.PlanBook(197).list
end
check(fees.Horde > 60 and fees.Alliance > 60 and fees.Horde ~= fees.Alliance, "each side has its own vendors")
side = "Horde"
local learned = Plan(197, 1, 75, "vendor").learned
for _, r in ipairs(data.recipes[197]) do spells[r[1]] = true end
check(learned > 0 and Plan(197, 1, 75, "vendor").learned == 0, "what is known costs nothing to learn")
spells = {}
check(M.PlanChance({ low = 50, high = 100 }, 49) == 1 and M.PlanChance({ low = 50, high = 100 }, 75) == 0.5 and M.PlanChance({ low = 50, high = 100 }, 100) == 0, "orange always, then less and less")

-- ---- the window
KaelUIDB.Prices.auctions[GetRealmName()][gear] = nil
G.jobs = { { "Tailoring", 1, 60, 75, 197, spells = {} }, { "Skinning", 2, 10, 75, 393, spells = {} }, { "Cooking", 3, 300, 300, 185, spells = {} } }
local function Wait() for _ = 1, 20 do G.tick() end end
local window = M.plan
check(not window:IsShown(), "closed at first")
K.RunCommand("plan")
check(window:IsShown() and window.busy:IsShown(), "/kui plan opens it")
Wait()
check(#G.errors == 0 and not window.busy:IsShown() and window.stepRows[1]:IsShown(), "and it shows the way " .. tostring(G.errors[1]))
check(window.jobs[2]:IsShown() and not (window.jobs[3] and window.jobs[3]:IsShown()), "only professions that make things")
check(window.shopRows[1]:IsShown() and window.open:GetText():find(L["Still to pay: %s"]:sub(1, 8), 1, true), "and what to buy")
local marks = 0
for _, tile in pairs(window.tiles) do if tile.mark:IsShown() then marks = marks + 1 end end
check(marks == 1, "one way is marked as the cheapest")
window.tiles.vendor:Click()
check(M.DB().planWay == "vendor", "a click chooses what becomes of the things")
window.goals[2]:Click()
Wait()
local ranks, lead = 0, nil
for _, row in ipairs(window.stepRows) do
	if row:IsShown() and row.rank then ranks = ranks + 1 end
	if row:IsShown() and row.step and row.step.learn[1] and not lead then lead = row end
end
check(ranks == 1, "up to 150 the next rank has to be learned " .. ranks)
check(lead ~= nil, "something has to be learned")
lead:Click()
check(led and led[2] and led[3] > 0 and led[3] < 1, "a click leads to who teaches it")
local need = window.shopRows[1].own
bags[need.item] = need.count
W.fireEvent("BAG_UPDATE_DELAYED")
Wait()
for _, row in ipairs(window.shopRows) do if row:IsShown() and row.own.item == need.item then check(row.price:GetText() == L["there"], "what is in the bags needn't be bought") end end
local before = window.tiles.vendor.sum:GetText()
M.KeepPrice(LINEN, 500)
M.KeepPrice(WOOL, 900)
W.fireEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
Wait()
check(window.tiles.vendor.sum:GetText() ~= before, "new prices, another reckoning")
window.jobs[2]:Click()
Wait()
check(window.done:IsShown() and not window.tiles.best:IsShown(), "at 300 there is nothing left to do")
window.jobs[1]:Click()

-- At the auction house
check(not window.ask:IsShown(), "prices can only be asked for there")
W.fireEvent("AUCTION_HOUSE_SHOW")
Wait()
check(window.ask:IsShown() and window.keep:IsShown(), "at the auction house they can")
local asked, full = {}, true
C_AuctionHouse.SearchForItemKeys = function(keys) asked[#asked + 1] = #keys end
C_AuctionHouse.HasFullBrowseResults = function() return full end
C_AuctionHouse.IsThrottledMessageSystemReady = function() return true end
window.ask:Click()
local _, all = M.PlanAsking()
check(#asked == 1 and asked[1] <= 100 and all and all > 1, "it asks in parts " .. tostring(all))
for _ = 1, all do W.fireEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end
check(#asked == all and not M.PlanAsking(), "one after the other, until all is known " .. #asked)
Wait()
window.keep:Click()
local any = false
for _, own in ipairs(M.Favorites()) do if own.item == LINEN then any = own.want > 1 end end
check(any, "the shopping list goes onto the favorites, with how many")
window:GetScript("OnKeyDown")(window, "ESCAPE")
check(not window:IsShown() and #G.errors == 0, "Escape closes it " .. tostring(G.errors[1]))
G.finish()
