-- The transmog window: outfits, slots, looks, sets, one's own looks, situations; nothing is paid before "Save".
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "mog" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, mog = G.H, G.W, G.mog
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
check("it starts", #G.errors == 0, G.errors[1])
local window = M.mog
local money = 100000
function GetMoney() return money end
local function click(button, mouse) button:GetScript("OnClick")(button, mouse or "LeftButton") G.tick() end
local function shown(pool) local n = 0 for _, one in ipairs(pool) do if one:IsShown() then n = n + 1 end end return n end
local function slot(name, light) for _, own in ipairs(window.slots) do if own:IsShown() and own.own.name == name and own.own.light == (light or false) and not own.own.second then return own end end end
local function look(id) for _, card in ipairs(window.looks) do if card:IsShown() and card.look.visualID == id then return card end end end
local function outfit(name) for _, row in ipairs(window.outfits) do if row:IsShown() and row.name.text == name then return row end end end
local function pending(n) return mog.slots[n].old ~= nil end

G.openMog()
check("ours opens, the game's unseen", window:IsShown() and TransmogFrame.alpha == 0 and #G.errors == 0, G.errors[1])
check("the outfits, the one looked at and the one worn", shown(window.outfits) == 2 and outfit("Shaman green").on and outfit("Shaman green").mark:IsShown() and not outfit("City").mark:IsShown())
check("the first slot's looks", shown(window.looks) == 3 and not look(13), shown(window.looks))
check("what is worn is marked", look(11).on == "mana" and not look(12).on)
check("the figure wears it", window.figure.put[1].appearanceID == 101 and window.figure.put[16].appearanceID == 401 and window.figure.put[16].secondaryAppearanceID == -1)
check("nothing to pay", window.cost.text == "" and not window.undo:IsShown() and not window.save:IsEnabled())
C_TransmogCollection.SetSearchAndFilterCategory(2)
K:RedrawWindows()
check("the unseen window asked for another kind: ours asks again", mog.asked == 1 and shown(window.looks) == 3 and #G.errors == 0, G.errors[1])
click(look(12))
check("a look is put on, the one had, not the better one", mog.slots[0][1] == 102 and pending(0) and window.figure.put[1].appearanceID == 102, mog.slots[0][1])
check("what it costs", window.cost.text:find("Costs", 1, true) and window.save:IsEnabled() and #mog.saved == 0, window.cost.text)
check("marked as not kept yet", look(12).on == "xp")
click(outfit("City"))
check("another outfit asks first", mog.viewed == 1 and window.cost.text:find("lost", 1, true), window.cost.text)
click(slot("HEADSLOT"), "RightButton")
check("right click: as it was", mog.slots[0][1] == 101 and not pending(0) and window.cost.text == "")
click(outfit("City"))
check("without changes at once", mog.viewed == 2)
click(outfit("Shaman green"))
click(look(12))
money = 10
K:RedrawWindows()
check("too dear", not window.save:IsEnabled() and window.cost.text:find("not enough", 1, true))
money = 100000
K:RedrawWindows()
window.save:Click()
check("saved once, with gold", #mog.saved == 1 and mog.saved[1] == false and not window.undo:IsShown())
click(look(19))
check("hidden", mog.slots[0][2] == 3)
window.undo:Click()
check("all undone", mog.slots[0][1] == 102 and not pending(0))
mog.free = true
click(look(11))
window.save:Click()
check("a free change asks", #mog.saved == 1 and window.menu:IsShown())
window.menu.chips[1]:Click()
check("and is used", mog.saved[2] == true)
mog.free = false
window.real:Click()
check("the real gear", mog.slots[0][2] == 2 and mog.slots[0][1] == 0)
window.asIs:Click()
check("left as it is", mog.slots[0][2] == 0)
window.undo:Click()

window.search:SetText("old")
window.search:GetScript("OnTextChanged")(window.search, true)
G.tick()
check("search is the game's", mog.search == "old" and shown(window.looks) == 1 and look(12), tostring(mog.search))
click(slot("SHOULDERSLOT"))
check("another slot: no search left", mog.search == nil and look(21) and mog.asked == 2, tostring(mog.search))
check("one shoulder, or each", window.split:IsShown() and slot("SHOULDERSLOT"))
window.split:Click()
G.tick()
check("each by itself", mog.split and #G.errors == 0, G.errors[1])
window.split:Click()
click(slot("MAINHANDSLOT"))
check("a weapon stands alone", look(41) and look(41).model.alone[1] == 41 and window.option:IsShown())
window.option:Click()
window.menu.chips[2]:Click()
check("two hands", look(51) and mog.asked == 21)
window.option:Click()
window.menu.chips[1]:Click()
click(slot("MAINHANDSLOT", true))
check("enchantments on the weapon", look(61) and look(61).model.alone[2] == 61 and not window.search:IsShown())
click(look(61))
check("put on", mog.slots[112][1] == 601 and window.figure.put[16].illusionID == 601 and look(61).on == "xp")
window.undo:Click()

window.tabs.sets:Click()
check("sets, whole ones first", shown(window.sets) == 2 and window.sets[1].own.id == 7 and shown(window.looks) == 0)
click(window.sets[1])
check("a set is put on", mog.called[#mog.called] == "set:7", mog.called[#mog.called])
window.tabs.kept:Click()
check("one's own looks", shown(window.sets) == 1 and window.sets[1].name.text == "Evening")
click(window.sets[1])
check("put on too", mog.called[#mog.called] == "custom:3")
window.call:SetText("Forest")
window.keep:Click()
check("kept", shown(window.sets) == 2 and #G.errors == 0, G.errors[1])
window.keep:Click()
check("no name, no look", window.cost.text:find("allowed", 1, true))
click(window.sets[1], "RightButton")
check("deleting asks", mog.kept[3] and window.cost.text:find("Delete", 1, true))
click(window.sets[1], "RightButton")
check("and deletes", not mog.kept[3] and shown(window.sets) == 1)

window.tabs.times:Click()
check("situations", shown(window.choices) == 4 and not window.set:IsEnabled())
window.choices[4]:Click()
check("one of them only", mog.chosen[4] and not mog.chosen[3] and window.set:IsEnabled())
window.choices[1]:Click()
check("none chosen: can't be kept", not mog.chosen[1] and not window.set:IsEnabled())
window.choices[2]:Click()
window.set:Click()
check("kept too", mog.called[#mog.called] == "situations")

click(outfit("City"), "RightButton")
check("naming", window.field:IsShown() and window.field:GetText() == "City" and not window.buy:IsShown())
window.field:SetText("Town")
window.icons[2]:Click()
window.done:Click()
check("named", mog.outfits[2].name == "Town" and mog.outfits[2].icon ~= 1002 and not window.field:IsShown())
window.buy:Click()
window.field:SetText("New 1")
window.done:Click()
check("a bad name buys nothing", #mog.outfits == 2)
window.field:SetText("Third")
window.done:Click()
check("bought", #mog.outfits == 3 and outfit("Third"))
window.plain:Click()
check("the real gear is shown", mog.plain)

for _, style in ipairs({ "side", "haze", "card" }) do
	M.DB().mog = style
	K:RedrawWindows()
	check("look " .. style, window:IsShown() and #G.errors == 0, G.errors[1])
end
W.combat = true
G.combat = true
window.cross:Click()
check("closed in a fight: only ours", not window:IsShown() and #G.errors == 0, G.errors[1])
W.combat = false
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
G.tick()
check("after it the game's too", not TransmogFrame:IsShown())
G.openMog()
window.game:Click()
check("the game's window", not window:IsShown() and TransmogFrame.alpha == 1)
TransmogFrame:Hide()
G.openMog()
check("ours again next time", window:IsShown() and #G.errors == 0, G.errors[1])
G.finish()
