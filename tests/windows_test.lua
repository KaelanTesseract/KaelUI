-- Vendor, loot and rolling in windows of our own.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
dofile(lib .. "loot.lua")(G)
dofile(lib .. "talk.lua")(G)
dofile(lib .. "character.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
function UnitName() return "Rokhstrom" end
G.wares = { { 1, 4500, 1, 3 }, { 5, 100, 5 }, { 4, 42000, 1, 1 }, { 7, 31000, 1, nil, false }, { 3, 0, 1, cost = { { 77, 3 } } }, { 2, 90000000 }, { 6, 10, 1, 0 } }
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, vendor = K:GetDB("Windows"), M.vendor
local function last() return G.calls[#G.calls] end
local function shown(list) local n = 0 for _, f in ipairs(list) do if f:IsShown() then n = n + 1 end end return n end

-- The vendor.
check(not vendor:IsShown(), "nothing without a vendor")
MerchantFrame:Show()
check(vendor:IsShown() and MerchantFrame.alpha == 0 and MerchantFrame.scale < 0.1, "at a vendor: ours, the game's unseen")
check(shown(vendor.rows) == 7 and vendor.name.text == "Rokhstrom", "seven things")
local rows = vendor.rows
check(rows[1].more.text:find("3") and rows[7].more.text == "sold out" and rows[4].more.text == "not for you", "how many are left, sold out, not for you")
check(rows[2].count.text == 5 and rows[5].price.text:find("|T77") and rows[5].price.text:find("3"), "a lot of five, a price that isn't money")
check(rows[6].price.textColor[1] == (K.Style.Color("bad")), "too dear is red")
rows[1]:Click("RightButton")
check(last() == "buy 1", "a right click buys")
local before = #G.calls
rows[5]:Click("RightButton")
check(#G.calls == before and vendor.bar:IsShown(), "not at once what costs something else")
vendor.bar.yes:Click()
check(last() == "buy 5" and not vendor.bar:IsShown(), "after asking")
before = #G.calls
rows[7]:Click("RightButton")
check(#G.calls == before and not vendor.bar:IsShown(), "nothing with what is sold out")
rows[2]:Click("LeftButton")
check(vendor.bar:IsShown() and #G.calls == before, "a left click picks")
vendor.bar.much:Click()
vendor.bar.much:Click()
check(vendor.bar.text.text:find("^15x") and vendor.bar.yes.label.text:find("3"), "three lots of five: " .. tostring(vendor.bar.text.text))
for _ = 1, 9 do vendor.bar.much:Click() end
check(vendor.bar.text.text:find("^20x"), "no more than a stack")
vendor.bar.yes:Click()
check(last() == "buy 2 20", "bought in one go")
rows[1]:Click("LeftButton")
vendor.bar.most:Click()
check(vendor.bar.text.text:find("^3x"), "no more than there are")
vendor.bar.no:Click()
check(not vendor.bar:IsShown(), "cancelled")
rows[1]:GetScript("OnEnter")(rows[1])
check(G.tip[#G.tip] == "SetMerchantItem 1", "what it is")
vendor.mine:Click()
check(G.filter == LE_LOOT_FILTER_ALL and not vendor.mine.on, "everything, not only for the class")

check(vendor.repair:IsShown() and vendor.repair.label.text:find("12"), "repairing has a price")
vendor.repair:Click()
check(last() == "repair", "repaired")
vendor.single:Click()
check(G.repairing and vendor.single.on, "one by one")
check(not vendor.junk:IsShown(), "no junk, no button")
G.junk = 1
G.put(0, 1, 2, { count = 4 })
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()
check(vendor.junk:IsShown() and vendor.junk.label.text:find("48"), "junk with what it brings")
vendor.junk:Click()
check(last() == "sell", "junk sold")
G.cursor = true
vendor:GetScript("OnMouseUp")(vendor)
check(last() == "drop 0", "a thing dropped on it is sold")
G.refundable, before = true, #G.calls
vendor:GetScript("OnReceiveDrag")(vendor)
check(#G.calls == before and G.said("full price"), "not one that can be given back")
G.cursor, G.refundable = false, false
vendor.tabs.back:Click()
check(shown(rows) == 0 and vendor.empty:IsShown(), "nothing sold yet")
G.sold = { { 2, 48, 4 }, { 3, 900 } }
W.fireEvent("MERCHANT_UPDATE")
G.tick()
check(shown(rows) == 2 and rows[1].name.text == "Kolben", "the last one sold comes first")
rows[1]:Click("LeftButton")
check(last() == "buyback 2", "bought back")

-- All looks, more than fits, leaving.
for i = 8, 60 do G.wares[i] = { 1, i } end
for _, look in ipairs({ "side", "haze", "card" }) do
	db.vendor = look
	K:RedrawWindows()
	vendor.tabs.buy:Click()
	check(vendor.line:IsShown() and vendor.ground[look]:IsShown() and #G.errors == 0, look .. ": more than fits " .. tostring(G.errors[1]))
	local first = rows[1].ware.index
	vendor:GetScript("OnMouseWheel")(vendor, -1)
	check(rows[1].ware.index > first, look .. ": the wheel moves on")
	for _ = 1, 90 do vendor:GetScript("OnMouseWheel")(vendor, -1) end
	local found = false
	for _, row in ipairs(rows) do if row:IsShown() and row.ware.index == 60 then found = true end end
	check(found, look .. ": down to the last")
	rows[1]:Click("LeftButton")
	check(vendor.bar:IsShown(), look .. ": picking")
	vendor.bar.no:Click()
end
vendor.cross:Click()
check(last() == "leave" and not vendor:IsShown() and not G.repairing, "closing ends the visit")
db.vendor = "game"
K:RedrawWindows()
MerchantFrame:Show()
check(not vendor:IsShown() and MerchantFrame.alpha == 1 and MerchantFrame.scale == 1, "the game's own")
db.vendor = "card"
K:RedrawWindows()
check(vendor:IsShown(), "back to ours while there")
MerchantFrame:Hide()

-- Loot.
local loot = M.loot
G.loot({ { 4 }, { 5, 4 }, { money = "12 Silber\n40 Kupfer" }, { 6 } })
check(loot:IsShown() and LootFrame.alpha == 0 and shown(loot.rows) == 4, "four things")
check(loot.rows[2].count.text == 4 and loot.rows[3].name.text == "12 Silber 40 Kupfer", "number and money in one line")
loot.rows[1]:GetScript("OnEnter")(loot.rows[1])
check(G.tip[#G.tip] == "SetLootItem 1", "what it is")
loot.rows[2]:Click()
check(last() == "loot 2" and loot.rows[2].alpha == 0 and loot.rows[3].thing.slot == 3, "taken, the others keep their place")
before = #G.calls
loot.rows[2]:Click()
check(#G.calls == before, "not twice")
loot.all:Click()
check(not loot:IsShown() and #G.errors == 0, "all of it, then it closes " .. tostring(G.errors[1]))
G.loot({ { 4 } })
loot.cross:Click()
check(not loot:IsShown() and not LootFrame:IsShown(), "closed with the cross")
G.loot({ { 4 }, { 5 } }, true)
check(not loot:IsShown(), "taken by the game itself: no window")
LootSlot(1)
G.tick()
check(loot:IsShown(), "but for what stays")
CloseLoot()
db.loot = "side"
G.loot({ { 4 }, { 5 }, { 6 } })
check(loot.rows[1].under:IsShown() and not loot.rows[1].name:IsShown() and loot.ground.card:IsShown(), "only pictures")
CloseLoot()
db.loot = "haze"
G.loot({ { 4 }, { 5 }, { 7 } }, true)
check(loot:IsShown() and loot.ground.haze:IsShown(), "lines")
LootSlot(1)
LootSlot(2)
CloseLoot()
check(loot:IsShown() and shown(loot.rows) == 2 and loot.rows[1].alpha < 1, "what was taken stays a moment")
G.loot({ { 1 } })
G.tick()
check(loot:IsShown(), "the next one isn't cut short")
CloseLoot()
G.tick()
check(not loot:IsShown(), "then it goes")
db.loot = "game"
K:RedrawWindows()
G.loot({ { 1 } })
check(not loot:IsShown() and LootFrame.alpha == 1, "the game's own")
CloseLoot()

-- Rolling.
local place = M.rolls
check(GroupLootContainer.alpha == 0 and not place:IsShown(), "nothing to roll for")
check(GroupLootFrame1.alpha == 0 and GroupLootFrame4.alpha == 0 and GroupLootFrame4.scale < 0.1, "the game's own cards are unseen too")
G.roll(11, 4, true, true)
G.roll(12, 7, false, false, true)
check(place:IsShown() and shown(place.cards) == 2 and place.cards[1].name.text == "Robe", "two")
check(place.cards[1].need:IsEnabled() and not place.cards[2].need:IsEnabled() and place.cards[2].greed.label.text == "Transmog", "what is allowed")
place.cards[1].need:Click()
check(last() == "roll 11 1", "need")
place.cards[2].greed:Click()
check(last() == "roll 12 4", "transmog instead of greed")
place.cards[2].pass:Click()
check(last() == "roll 12 0", "pass")
G.drop = { itemHyperlink = "Robe", rollInfos = { { state = 0 }, { state = 3 }, { state = 2 }, { state = 4 } } }
W.fireEvent("LOOT_HISTORY_UPDATE_DROP", 5, 1)
check(place.cards[1].who.text == "Need 1, Greed 2" and place.cards[2].who.text == "", "who wants it")
place:GetScript("OnUpdate")(place, 1)
check(place.cards[1].time.value == 30000, "the time left")
W.fireEvent("MAIN_SPEC_NEED_ROLL", 11, 87, true)
G.rolling[11] = nil
W.fireEvent("CANCEL_LOOT_ROLL", 11)
check(place.cards[1].who.text:find("87") and place.cards[1].result.text == "Waiting for the others" and not place.cards[1].need:IsShown(), "after the choice the card waits, with the own number")
G.drop = { itemHyperlink = "Robe", rollInfos = { { state = 0, isSelf = true, roll = 87 } }, winner = { playerName = "Mira-Realm", playerClass = "MAGE", isSelf = false, state = 0, roll = 91 } }
W.fireEvent("LOOT_HISTORY_UPDATE_DROP", 5, 1)
check(place.cards[1].result.text:find("Mira") and place.cards[1].result.text:find("won: Need 91") and place.cards[1].who.text:find("87"), "who got it and with what number", place.cards[1].result.text)
G.tick()
check(shown(place.cards) == 1 and place.cards[1].id == 12, "then the next moves up")
-- What drops elsewhere is told by the chat alone.
local function Link(n) return "|cff1eff00|Hitem:" .. n .. "::::|h[Thing " .. n .. "]|h|r" end
local function Say(form, ...) W.fireEvent("CHAT_MSG_LOOT", form:format(...)) end
local function Card(id) for _, card in ipairs(place.cards) do if card:IsShown() and card.id == id then return card end end end
W.fireEvent("CANCEL_ALL_LOOT_ROLLS")
for id = 21, 24 do
	G.links = Link(id)
	G.roll(id, 3, true, true)
	W.fireEvent("CANCEL_LOOT_ROLL", id)
end
G.links = nil
Say(LOOT_ROLL_YOU_WON_NO_SPAM_NEED, 5, 66, Link(21))
check(Card(21).result.text == "You won: Need 66", "you, from the chat", Card(21).result.text)
W.fireEvent("CHAT_MSG_LOOT", "|HlootHistory:5|h[Loot]|h: Mira-Realm gets " .. Link(22) .. " (\"Greed\" - 12)")
check(Card(22).result.text:find("Mira") and Card(22).result.text:find("Greed 12"), "somebody else, in a language with another order", Card(22).result.text)
Say(LOOT_ROLL_ROLLED_NEED, 5, 44, Link(23), "Tom")
check(Card(23).result.text == "Waiting for the others", "a number alone decides nothing")
Say(LOOT_ROLL_WON, 5, "Tom", Link(23))
check(Card(23).result.text:find("Tom") and Card(23).result.text:find("Need 44"), "the number told before belongs to the winner", Card(23).result.text)
Say(LOOT_ROLL_ALL_PASSED, 5, Link(24))
check(Card(24).result.text == "Everyone passed", "nobody")
W.fireEvent("CHAT_MSG_LOOT", H.secret and H.secret("x") or "x")
Card(24):GetScript("OnMouseUp")(Card(24), "RightButton")
check(Card(24) == nil and shown(place.cards) == 3 and #G.errors == 0, "a right click closes it", G.errors[1])
G.tick()
check(not place:IsShown(), "after a few seconds they are gone")
for id = 13, 17 do G.roll(id, 3, true, true) end
check(shown(place.cards) == 4 and place.more.text:find("1"), "four at once, one waiting")
W.fireEvent("CANCEL_LOOT_ROLL", 13)
check(shown(place.cards) == 4 and not Card(13) and Card(17), "those still to decide come first")
for _, look in ipairs({ "side", "haze", "card" }) do
	db.rolls = look
	K:RedrawWindows()
	check(place.cards[1].ground[look]:IsShown() and #G.errors == 0, "rolls: " .. look)
end
W.fireEvent("CANCEL_ALL_LOOT_ROLLS")
check(not place:IsShown(), "all over")
db.rolls = "game"
K:RedrawWindows()
check(GroupLootContainer.alpha == 1 and GroupLootContainer.scale == 1 and GroupLootFrame1.alpha == 1 and GroupLootFrame4.scale == 1, "the game's own")
K:ResetWindows()
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
