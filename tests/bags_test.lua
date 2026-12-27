-- All bags in one window: groups, the other two orders, search, bag slots, keys, vendors, and opening with the game's.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local B = {}
H.loadModule("KaelUI_Bags", B)
function UnitXP() return 0 end
function UnitXPMax() return 100 end
wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
function GetZoneText() return "" end
function GetSubZoneText() return "" end
IsInInstance = IsInInstance or function() return true, "party" end
H.loadModule("KaelUI_QoL", {})
for _, name in ipairs({ "UnitAffectingCombat", "UnitOnTaxi", "UnitIsDeadOrGhost", "IsInInstance", "UnitPosition" }) do _G[name] = _G[name] or function() end end
G.put(0, 1, 6948)
G.put(0, 2, 1, { count = 5 })
G.put(0, 3, 2, { count = 3 })
G.put(0, 4, 3)
G.put(0, 7, 4)
G.put(1, 1, 7)
G.put(1, 2, 6)
G.put(1, 3, 5, { count = 20 })
G.put(2, 1, 5)
G.put(-1, 1, 8)
G.sets[7] = true
G.start(nil)
G.fresh["1.1"] = true
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
G.tick()
G.fresh["0.7"] = true
W.fireEvent("BAG_UPDATE_DELAYED")
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local window, db = B.window, K:GetDB("Bags")
db.together = false -- (first every stack by itself)
local function last() return G.calls[#G.calls] end
-- What stands in the window, by its place: the shown slot buttons of W.frames.
local function slots()
	local list = {}
	for _, f in ipairs(W.frames) do if f.where and f:IsShown() then list[#list + 1] = f end end
	return list
end
local function at(bag, slot) for _, f in ipairs(slots()) do local b, s = f:where() if b == bag and s == slot then return f end end end
local function heads()
	local list = {}
	for _, f in ipairs(W.frames) do if f.kind == "Button" and f.key and f.text and f:IsShown() then list[#list + 1] = f.key end end
	return table.concat(list, " ")
end

local function glows(f)
	for _, r in ipairs({ f:GetRegions() }) do if r:IsShown() and tostring(r.texture):find("bag_glow") then return true end end
	return false
end

-- Opening
check(not window:IsShown() and ContainerFrameCombinedBags.parent ~= UIParent and not ContainerFrameCombinedBags.parent:IsShown(), "the game's windows are put away")
check(not KeyRingButton:IsVisible(), "and the bag bar's key button")
ToggleAllBags()
check(window:IsVisible() and #G.errors == 0, "the bag key opens ours " .. tostring(G.errors[1]))
ToggleAllBags()
check(not window:IsShown(), "and closes it")
OpenAllBags()
window.close:Click()
check(not window:IsShown() and not IsAnyBagOpen(), "closing ours closes the game's")
G.combat = true
ToggleAllBags()
check(window:IsVisible(), "in combat too")
G.combat = false

-- By kind
check(heads() == "new home use quest set weapon trade junk free", "groups in their order: " .. heads())
check(#slots() == 9 and window.free.args[1] == 16 and window.free.args[2] == 24, "nine things, free slots without the herb bag")
check(window.tiles[1]:IsShown() and window.tiles[1].text.text == 16, "one tile for the free ones")
local potion = at(0, 2)
check(potion.icon.texture == 1001 and potion.width == 36, "a thing's picture")
local junk = at(0, 3)
check(junk.icon.desaturated and junk.alpha == 0.45, "junk is pale")
check(window.points[1][1] == "BOTTOMRIGHT", "at the lower right")
check(at(0, 1).points[1][4] > at(0, 7).points[1][4] and at(0, 1).points[1][5] == at(0, 7).points[1][5], "small groups beside each other")
check(not potion.BattlepayItemTexture:IsShown() and not potion.NewItemTexture:IsShown(), "without the game's glows")
G.time = 100 + 14 * 60
B.Draw()
check(heads():find("new") and glows(at(0, 7)) and not glows(potion), "new for a while, and glowing")
G.time = 100 + 15 * 60
B.Draw()
check(not heads():find("new") and heads():find("armor") and not glows(at(0, 7)), "then in its group, without")
G.fresh["0.7"] = true
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()
check(heads():find("new"), "the next one is new again")
for _, f in ipairs(W.frames) do if f.key == "new" and f.text then f:Click() break end end
check(not heads():find("new"), "or until a click")
G.fresh["0.7"] = true
W.fireEvent("PLAYER_ENTERING_WORLD", false, false)
G.tick()
check(G.fresh["0.7"], "a new zone changes nothing")
W.fireEvent("PLAYER_ENTERING_WORLD", false, true)
G.tick()
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()
check(not heads():find("new") and not glows(at(0, 7)), "after a reload nothing is new")
G.cursor = true
window.tiles[1].scripts.OnReceiveDrag(window.tiles[1])
check(last() == "pickup 0 5", "dropped on the tile: into the first free slot")
G.cursor = false

-- Search
window.search:SetText("rüst")
window.search.scripts.OnTextChanged(window.search)
check(at(0, 7).alpha == 1 and potion.alpha == 0.15, "the search finds by kind")
window.search:SetText("")
window.search.scripts.OnTextChanged(window.search)
check(potion.alpha == 1, "nothing searched for")

-- The other orders
window.views:Click()
check(db.view == "bags" and heads() == "bag0 bag1 bag2" and #slots() == 30, "by bag, empty slots too")
check(not window.tiles[1]:IsShown() and not at(0, 5).icon:IsShown(), "an empty slot has no picture")
window.views:Click()
check(db.view == "all" and heads() == "" and #slots() == 30, "all together")
window.views:Click()
check(db.view == "groups", "and round again")

-- Things change
local before = window.height
G.put(1, 4, 1, { count = 2 })
W.fireEvent("BAG_UPDATE_DELAYED")
check(not at(1, 4), "not at once")
G.tick()
check(at(1, 4) and at(0, 2) == potion, "drawn once, with the same buttons")
G.bags[0][2].cooldown = 60
W.fireEvent("BAG_UPDATE_COOLDOWN")
check(potion.Cooldown.duration == 60, "a cooldown")
G.money = 99
W.fireEvent("PLAYER_MONEY")
check(window.money.text:find("99") and not window.money.text:find("D24A"), "copper only")
check(K.UI.Coins(5007577):find("500") and K.UI.Coins(5007577):find("75") and K.UI.Coins(5007577):find("77"), "gold, silver, copper")
window.sort:Click()
check(last() == "sort", "clean up")

-- Bag slots
check(not B.strip:IsShown(), "bag slots folded in")
window.slots:Click()
check(B.strip:IsShown() and #B.pockets == 5 and B.pockets[1].icon:IsShown() and not B.pockets[3].icon:IsShown(), "folded out")
check(B.strip.points[1][3] == "TOPRIGHT", "over the window")
B.pockets[1].scripts.OnDragStart(B.pockets[1])
check(last() == "take 31", "a bag is taken")
G.cursor = true
B.pockets[3].scripts.OnReceiveDrag(B.pockets[3])
check(last() == "put 33", "and put in")
G.cursor = false
B.pockets[1].scripts.OnEnter(B.pockets[1])
check(at(1, 1).alpha == 1 and at(0, 2).alpha == 0.15, "the mouse on a bag shows what's in it")
B.pockets[1].scripts.OnLeave(B.pockets[1])
check(at(0, 2).alpha == 1, "and all again")

-- Keys
check(window.keys:IsShown() and not at(-1, 1), "keys folded in")
window.keys:Click()
check(at(-1, 1) and at(-1, 4) and heads():find("keys"), "a click shows them")
window.keys:Click()
check(not at(-1, 1), "another hides them")
G.keyring = false
B.Draw()
check(not window.keys:IsShown() and window.money:IsShown(), "no keyring: no symbol")
G.keyring = true

-- The side panel
db.look = "side"
K:RedrawBags()
check(#window.points == 2 and window.panel:IsShown() and not window.card:IsShown(), "down the right edge")
check(at(0, 1).points[1][4] == at(0, 2).points[1][4], "a line for each group")
check(B.strip.points[1][3] == "TOPRIGHT" and B.strip.points[1][5] == -66, "bag slots inside")
db.look = "shelf"
db.columns = 8
K:RedrawBags()
check(window.width == 8 * 40 - 4 + 32, "slots in a row are a setting")

-- Vendors
local calls = #G.calls
G.junk = 1
W.fireEvent("MERCHANT_SHOW")
check(#G.calls == calls, "nothing is sold unless wanted")
local qol = K:GetDB("QoL")
qol.sell, qol.repair, G.money = true, true, 5000
W.fireEvent("MERCHANT_SHOW")
check(G.calls[calls + 1] == "sell" and G.calls[calls + 2] == "repair" and G.printed[#G.printed - 1]:find("36"), "junk sold, everything repaired")
G.money, G.junk = 10, 0
W.fireEvent("MERCHANT_SHOW")
check(#G.calls == calls + 2 and G.printed[#G.printed]:find("Not enough"), "too little money: it says so")

-- Stacks of the same thing
db.view, db.columns = "groups", 10
db.together = true
G.put(0, 8, 1, { count = 20 })
G.put(0, 9, 1, { count = 3 })
B.Draw()
local function counts(id)
	local list = {}
	for _, f in ipairs(slots()) do
		local b, s = f:where()
		if G.bags[b][s] and G.bags[b][s].id == id then
			for _, r in ipairs({ f:GetRegions() }) do if r.kind == "FontString" and r.text and r.text ~= "" then list[#list + 1] = tostring(r.text) end end
		end
	end
	table.sort(list)
	return table.concat(list, " ")
end
check(counts(1) == "30", "one picture with the total: " .. counts(1))
check(at(1, 4) and not at(0, 8), "it is the smallest stack, used up first")
G.bags[1][4].locked = true
B.Draw()
check(at(0, 9) and not at(1, 4), "but not one that is on its way")
G.bags[1][4].locked = nil
W.fireEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 17)
G.tick()
check(counts(1) == "2 20 3 5", "at the mailbox each by itself: " .. counts(1))
W.fireEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 17)
G.tick()
check(counts(1) == "30", "and together again")
W.fireEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
G.tick()
check(counts(1) == "30", "at the banker they stay together")
db.view = "bags"
B.Draw()
check(counts(1) == "2 20 3 5", "by bag everything is where it is")
db.view = "all"
B.Draw()
check(counts(1) == "30", "all together: one")
db.together, db.view = false, "groups"
B.Draw()
check(counts(1) == "2 20 3 5", "a setting")
db.together = true

-- The bank from afar, never visited
CloseAllBags()
OpenAllBags()
local bank = B.bank
check(not bank:IsShown(), "no bank by itself")
window.vault:Click()
check(bank:IsVisible() and bank.empty and bank.note.text:find("Visit a banker"), "it says how to fill it")
check(not bank.slots:IsShown() and not bank.sort:IsShown(), "nothing to do there")
window.vault:Click()
check(not bank:IsShown(), "and closes")

-- At a banker
G.put(6, 1, 1, { count = 7 })
G.put(6, 2, 1, { count = 20 })
G.put(6, 3, 4)
G.put(7, 1, 5, { count = 9 })
G.put(15, 1, 3)
G.put(-2, 2, 2)
G.account = true
CloseAllBags()
G.visitBank()
check(#G.errors == 0 and bank:IsVisible() and window:IsVisible(), "both open at the banker " .. tostring(G.errors[1]))
check(BankFrame:IsShown() and BankFrame.alpha == 0 and BankFrame.scale == 0.01, "the game's stays, unseen")
check(at(6, 1) and not at(6, 2) and at(15, 1) and at(6, 1):GetParent():GetID() == 6, "with the game's own buttons")
check(bank.free.args[1] == 23 and bank.free.args[2] == 28, "free places in the bank")
window.search:SetText("rüst")
window.search.scripts.OnTextChanged(window.search)
check(at(6, 3).alpha == 1 and at(6, 1).alpha == 0.15, "the search covers the bank")
window.search:SetText("")
window.search.scripts.OnTextChanged(window.search)
bank.sort:Click()
check(last() == "sortbank 0", "clean up the bank")
bank.slots:Click()
check(bank.strip:IsShown() and #bank.strip.pockets == 3 and bank.strip.pockets[1].icon:IsShown(), "its bags fold out")
bank.strip.pockets[1]:Click()
check(last() == "pickup -2 2", "one is taken")
check(bank.strip.pockets[2].plus:IsShown(), "not bought yet")
bank.strip.pockets[2]:Click()
check(BankFrame.alpha == 1 and BankFrame.scale == 1, "to buy, the game's window comes up")
G.put(6, 4, 7)
W.fireEvent("BAG_UPDATE_DELAYED")
G.tick()
check(at(6, 4), "a change is drawn")
bank.close:Click()
check(last() == "closebank" and not bank:IsShown() and not BankFrame:IsShown() and BankFrame.alpha == 0, "closing ends the visit")

-- From afar
G.now = G.now + 3 * 3600
ToggleAllBags()
window.vault:Click()
check(bank:IsVisible() and bank.note.text:find("3 h ago") and #G.errors == 0, "the bank as last seen " .. tostring(G.errors[1]))
check(not at(6, 1), "nothing there can be used")
local seen = {}
for _, f in ipairs(W.frames) do if f.parent == bank and f.icon and f.scripts.OnEnter and f:IsShown() and not f.icon.shape and f ~= bank.close and f.icon.texture and type(f.icon.texture) == "number" then seen[f.icon.texture] = f end end
check(seen[1001] and seen[1004] and seen[1007] and seen[1005] and seen[1003], "everything is there, the last change and the account's too")
seen[1001].scripts.OnEnter(seen[1001])
check(G.tip[1] == "Heiltrank", "with its tooltip")
G.modified = true
seen[1001]:Click()
check(last() == "link Heiltrank", "Shift-click links it")
G.modified = false
check(bank.free.args[1] == 22, "and the free places")
ToggleAllBags()
check(not bank:IsShown(), "closes with the bags")
K:ShowBank()
check(bank:IsVisible() and not window:IsShown() and #bank.points == 1, "/kui bank shows it alone")
bank.close:Click()
check(not bank:IsShown(), "closed")
db.look = "side"
ToggleAllBags()
window.vault:Click()
check(bank.points[1][1] == "TOPLEFT" and window.points[1][1] == "TOPRIGHT", "as side panels: bank left, bags right")
db.look = "shelf"
db.bank = false
-- BoE on what is bound only once worn, and not yet.
local function marked(bag, slot)
	for _, f in ipairs({ at(bag, slot):GetRegions() }) do if f.text == "BoE" then return true end end
	return false
end
OpenAllBags()
K:RedrawBags()
check(marked(0, 7) and not marked(1, 1) and not marked(0, 1), "BoE only on what is bound by wearing it")
G.bags[0][7].bound = true
K:RedrawBags()
check(not marked(0, 7), "worn once: no longer")
G.bags[0][7].bound = nil
db.binds = false
K:RedrawBags()
check(not marked(0, 7), "it is a setting")
db.binds = true

CloseAllBags()
G.visitBank()
check(not bank:IsShown() and BankFrame.alpha == 1, "the game's bank window is a setting")
G.leaveBank()
db.bank = true
K:RefreshStyle()
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
-- Disenchanting
db.dust = "one"
for _, item in pairs(G.bags[0]) do if type(item) == "table" then item.locked = nil end end
G.combat = false
if not window:IsShown() then ToggleAllBags() end
K:RedrawBags()
local dust = B.dust
local kind = getmetatable(dust.symbol).__index
if type(kind) == "table" then kind.GetLeft, kind.GetBottom = function() return 5 end, function() return 6 end end
check(not dust.symbol:IsShown(), "no symbol for whoever cannot disenchant")
G.disenchants = true
K:RedrawBags()
check(dust.symbol:IsShown(), "with the spell it is there")
for slot = 1, 16 do G.bags[0][slot] = nil end
for slot = 1, 8 do G.bags[1][slot] = nil end
G.things[20], G.things[21] = { "Dolch", 2, 2, "Waffe", 1 }, { "Epos", 4, 4, "Rüstung", 1 }
G.put(0, 1, 3) G.put(0, 2, 4) G.put(0, 3, 7) G.put(0, 4, 21) G.put(0, 5, 20, { solid = true }) G.put(0, 6, 1)
G.sets = { [7] = true }
dust.symbol.scripts.OnEnter(dust.symbol)
check(dust.one:IsShown() and dust.one:GetAttribute("type1") == "spell" and dust.one:GetAttribute("spell") == 13262 and not dust.one:GetAttribute("target-slot") and dust.one:GetAttribute("type2") == nil, "a click casts it, the next one chooses the thing")
dust.one:Click("RightButton")
local card, after = dust.card, dust.next
check(card and card:IsShown() and after:IsShown() and G.keys.SPACE == "KaelUI_DisenchantNext", "the right button opens the list; the space bar works too")
local function names() local t = {} for _, row in ipairs(dust.rows) do if row:IsShown() then t[#t + 1] = (row.item.ticked and "+" or "-") .. row.item.info.itemName end end return table.concat(t, " ") end
check(names() == "+Kolben -Helm +Robe -Epos", "what can be disenchanted; a set's things and epic ones are left out: " .. names())
local function press() after.scripts.PreClick(after) return after:GetAttribute("type1") and after:GetAttribute("target-bag") .. "." .. after:GetAttribute("target-slot") or "nothing" end
dust.rows[1]:Click()
check(names():find("-Kolben") and press() == "0.2", "a click leaves one out")
dust.rows[1]:Click()
G.bags[0][9], G.bags[0][1] = G.bags[0][1], nil
check(press() == "0.9", "it is looked up right before: moved meanwhile, still the right one")
W.fireEvent("UNIT_SPELLCAST_START", "player", "x", 13262)
check(press() == "nothing", "not while it is cast")
W.fireEvent("UNIT_SPELLCAST_INTERRUPTED", "player", "x", 13262)
check(press() == "0.9", "broken off: the same again")
W.fireEvent("UNIT_SPELLCAST_START", "player", "x", 13262)
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 13262)
G.time = G.time + 1
W.fireEvent("LOOT_OPENED")
check(press() == "nothing", "the loot first")
W.fireEvent("LOOT_CLOSED")
check(press() == "0.2", "then the next one, though the first is still seen for a moment")
W.fireEvent("UI_ERROR_MESSAGE", 1, "Skill too low")
check(press() == "nothing" and names() == "-Helm -Epos", "what the game refuses is passed over: " .. names())
G.put(0, 10, 20, { guid = "late" })
W.fireEvent("BAG_UPDATE_DELAYED")
check(names():find("-Dolch"), "what comes in meanwhile isn't taken by itself")
card.all:Click()
check(names() == "+Dolch -Helm +Epos", "all but the set's: " .. names())
card.all:Click()
check(names() == "-Dolch -Helm -Epos" and press() == "nothing", "none")
W.fireEvent("PLAYER_REGEN_DISABLED")
check(not card:IsShown() and not after:IsShown() and not G.keys.SPACE, "a fight closes it and gives the space bar back")
db.dust = "list"
dust.symbol.scripts.OnLeave(dust.symbol)
dust.one:Hide()
dust.symbol.scripts.OnEnter(dust.symbol)
check(dust.one:GetAttribute("type1") == nil and dust.one:GetAttribute("type2") == "spell", "the other way round, if set so")
dust.one:Click("LeftButton")
check(card:IsShown(), "then the left button opens the list")
window.close:Click()
check(not card:IsShown(), "it closes with the bags")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
