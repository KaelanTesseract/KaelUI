-- The panel beside the professions: what is missing to the highest skill.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
local L, window = K.L, M.crafts
local worn, bags = {}, {}
GetInventoryItemID = function(_, slot) return worn[slot] and worn[slot][1] end
GetInventoryItemLink = function(_, slot) return worn[slot] and ("|Hitem:%d:%s:::::|h[x]|h"):format(worn[slot][1], worn[slot][2] or "") end
C_Item.GetItemCount = function(id) return bags[id] or 0 end
C_Item.GetItemNameByID = function(id) return "Item " .. id end
C_Item.GetItemIconByID = function(id) return id end
C_Item.RequestLoadItemDataByID = function() end
C_Spell.GetSpellName = function(id) return "Spell " .. id end
C_Map.GetMapInfo = function(map) return { name = "Map " .. map } end
local side = "Horde"
UnitFactionGroup = function() return side end
local led
function K:LeadTo(key, name, map, x, y) led = { name, map, x, y } end

G.jobs = { { "Skinning", 1, 289, 300, 393, spells = {} }, { "Alchemy", 2, 210, 225, 171, spells = { { 21, "Alchemy", 6, true } } } }
G.openCrafts()
G.tick() G.tick()
local panel = M.mostPanel
check(#G.errors == 0 and window:IsShown() and not panel:IsShown(), "closed at first " .. tostring(G.errors[1]))
window.most:Click()
check(panel:IsShown() and panel.sum.text == "210 of 300", "opens with the window's profession: " .. tostring(panel.sum.text))
check(panel.rows[1].name.text == "Learn Artisan now" and panel.rows[1].words.text:find("Rogvar (Map 1435)", 1, true) and panel.rows[1].words.text:find("35"), "who teaches the Horde: " .. panel.rows[1].words.text)
panel.way:Click()
check(led and led[1] == "Rogvar" and led[2] == 1435, "the way there")
side = "Alliance"
M.DrawMost()
check(panel.rows[1].words.text:find("Kylanna"), "and the Alliance")
check(panel.heads[3].text == L["No gear is known that adds to this skill."], "alchemy has no gear")

for _, chip in ipairs(panel.chips) do if chip:IsShown() and chip.line == 393 then chip:Click() end end
check(panel.sum.text == "289 of 324" and not panel.way:IsShown(), "skinning: " .. panel.sum.text)
check(panel.rows[1].name.text == "11 more points to 300" and panel.rows[2].name.text == "Item 12709" and panel.rows[2].plus.text == "+10", "points and gear")
check(panel.rows[2].words.text:find(L["Not certain:"], 1, true), "what isn't certain is said")
worn[16], worn[10], bags[273054] = { 269716 }, { 1, 8210 }, 1
M.DrawMost()
check(panel.sum.text == "302 of 324", "the small knife and the enchantment count: " .. panel.sum.text)
check(panel.rows[2].plus.text == "3 of 10" and panel.rows[3].words.text == L["In your bags: put it on."], "part of it, and what lies in the bags")
check(panel.heads[5].text == L["No food or drink is known that adds to this skill."] and panel.rows[4].name.text == "Spell 1248528" and panel.rows[4].words.text == L["Hands"], "what is there comes under it")

-- Mining: the engineers' helmet only for them, the lamp for the Alliance.
local function gear(line)
	local most, ids = M.MostOf({ line = line, rank = 300, most = 300 }), {}
	for _, list in ipairs({ most.missing, most.got }) do for _, entry in ipairs(list) do ids[entry.gear.worn or entry.gear.spell] = true end end
	return ids, most
end
local ids, most = gear(186)
check(ids[275028] and not ids[10542] and most.top == 311, "the Alliance's lamp")
G.jobs[2] = { "Engineering", 2, 300, 300, 202, spells = {} }
ids, most = gear(186)
check(ids[10542] and not ids[275028] and most.top == 312, "the engineer's helmet")
ids, most = gear(356)
check(most.top == 352 and #most.brief == 3, "fishing: lure, food and coin are apart")
local function food() local _, m = gear(356) return m.brief[2].gear.worn, m.brief[2].gear.plus, m.brief[2].bag end
for _, t in ipairs({ { 1, 5476 }, { 20, 4593 }, { 30, 4594 }, { 40, 13930 }, { 60, 8957 } }) do
	UnitLevel = function() return t[1] end
	check(food() == t[2], "the food at level " .. t[1] .. ": " .. tostring(food()))
end
bags[13930] = 3
check(food() == 13930 and select(3, food()), "one as good in the bags goes first")
check(gear(186) and #select(2, gear(186)).brief == 0, "none for mining")
worn[16] = { 19970, 2603 }
ids, most = gear(356)
check(most.plus == 40 and #most.got == 2, "pole and line")
ids, most = gear(182)
check(most.top == 310, "herbs")
for _, line in ipairs({ 164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 129, 393 }) do for _, top in ipairs({ 75, 150, 225 }) do for _, s in ipairs({ "Horde", "Alliance" }) do
	side = s
	local step = M.NextRank({ line = line, rank = top, most = top })
	check(step and step.ready and #step.from > 5, line .. " after " .. top .. " for the " .. s)
end end end
check(M.NextRank({ line = 171, rank = 300, most = 300 }) == nil, "nothing after the last")
K:SetLanguage("deDE")
ids, most = gear(393)
check(most.missing[1].gear.from():find("Schwarzfelsspitze"), "the places follow the chosen language")
K:SetLanguage("enUS")
window.most:Click()
check(not panel:IsShown() and #G.errors == 0, "folds in again " .. tostring(G.errors[1]))
G.finish()
