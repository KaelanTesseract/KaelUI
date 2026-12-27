local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "mounts" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
local window, L, h = M.mounts, K.L, G.herd
local function settle() for _ = 1, 5 do G.tick() end end
local function names() local t = {} for _, row in ipairs(window.rows) do if row:IsShown() then t[#t + 1] = row.name:GetText() end end return table.concat(t, ",") end
local function row(name) for _, own in ipairs(window.rows) do if own:IsShown() and own.name:GetText() == name then return own end end end
local function last() return G.calls[#G.calls] end
local function part(word, n) return ("%s: %d"):format(L[word], n) end

h.mounts = { [1] = { name = "Brown Wolf", have = true, usable = true }, [2] = { name = "Grey Wolf", have = true, favorite = true, usable = true }, [3] = { name = "Black Kodo", have = true, usable = false },
	[4] = { name = "White Ram", hidden = true, have = false }, [5] = { name = "Raptor", have = false, source = "Drop: Zul" } }
h.pets = { a = { name = "Cat", species = 1, usable = true, active = true }, b = { name = "Frog", species = 2, usable = true, alias = "Hopper" }, c = { name = "Owl", species = 3, usable = false } }
h.lost = { [9] = "Whelp" }
SetCollectionsJournalShown(true) settle()
check("opens with the game's window, which is unseen", window:IsShown() and CollectionsJournal.alpha == 0)
check("favourites, yours, missing; not the other side's", names() == table.concat({ part("Favorites", 1), "Grey Wolf", part("Yours", 2), "Black Kodo", "Brown Wolf", part("Still missing", 1), "Raptor" }, ","), names())
check("the count", window.count:GetText() == L["You have %d of %d"]:format(3, 4), window.count:GetText())
check("a favourite is chosen first", window.view.name:GetText() == "Grey Wolf")
check("where it comes from, without colours", window.view.source:GetText() == "Vendor: Unger\nZone: Durotar", window.view.source:GetText())
window.use:Click()
check("mounts up", last() == "mount 2", last())
row("Black Kodo"):Click()
check("says why it can't", window.view.fault:GetText() == "You can't mount here.")
local before = #G.calls
window.use:Click()
check("and doesn't try", #G.calls == before)
row("Raptor"):Click()
check("a missing one has no button", not window.use:IsShown() and window.view.source:GetText():find(L["You don't have this one yet."], 1, true))
h.filtered = { [1] = true }
row("Brown Wolf").star:Click() settle()
check("a favourite even past the game's filter", h.mounts[1].favorite and names():find("Favorites: 2") or L["Favorites"] ~= "Favorites" and names():find(part("Favorites", 2), 1, true), names())
row("Brown Wolf"):GetScript("OnDragStart")(row("Brown Wolf"))
check("can be dragged to a bar", last() == "pick 1", last())
h.mounts[2].usable = false
W.fireEvent("MOUNT_JOURNAL_USABILITY_CHANGED") settle()
window.any:Click()
check("by chance only what can come", last() == "mount 1", last())
h.mounts[1].active = true
W.fireEvent("COMPANION_UPDATE") settle()
row("Brown Wolf"):Click()
window.use:Click()
check("dismounts", last() == "dismount", last())
h.mounts[1].active, h.mounts[1].new = nil, true
W.fireEvent("COMPANION_UPDATE") settle()
window.use:Click()
check("a present is unwrapped first", last() == "unwrap 1", last())
window.search:SetText("zul")
check("the search knows where they come from", names() == part("Still missing", 1) .. ",Raptor", names())
window.search:SetText("")
window.missing:Click()
check("missing ones can be left out", not row("Raptor"))
window.usable:Click()
check("only what can come here", not row("Black Kodo") and row("Brown Wolf"))
window.usable:Click()
window.missing:Click()

window.pages[2]:Click()
check("the pets, the one that is out chosen", names() == table.concat({ part("Yours", 3), "Cat", "Hopper", "Owl", part("Still missing", 1), "Whelp" }, ",") and window.view.name:GetText() == "Cat", names())
window.use:Click()
check("sent away", last() == "away a", last())
row("Hopper"):Click()
check("with its real name", window.view.source:GetText():find("Frog", 1, true) == 1)
window.use:Click()
check("called", last() == "call b", last())
row("Hopper"):Click("RightButton") settle()
check("a favourite by right click", h.pets.b.favorite)
h.only = true
W.fireEvent("PET_JOURNAL_LIST_UPDATE") settle()
check("only owned ones if the game wants it so", not row("Whelp") and not window.missing:IsShown())
h.only = false

HideUIPanel(CollectionsJournal)
SetCollectionsJournalShown(true, 4) settle()
check("heirlooms are the game's", not window:IsShown() and CollectionsJournal.alpha == 1)
HideUIPanel(CollectionsJournal)
SetCollectionsJournalShown(true, 1) settle()
check("mounts are ours again", window:IsShown() and row("Grey Wolf"))
G.combat = true
window.cross:Click()
check("in a fight only ours closes", not window:IsShown() and CollectionsJournal:IsShown())
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check("after it the game's too", not CollectionsJournal:IsShown())

-- toys
h.toys = { [21] = { name = "Kite", have = true, usable = true }, [22] = { name = "Orb", have = true, usable = true, cool = 600 }, [23] = { name = "Drum" } }
SetCollectionsJournalShown(true, 3) settle()
check("toys: ours, what one has and what is missing", window:IsShown() and names() == table.concat({ part("Yours", 2), "Kite", "Orb", part("Still missing", 1), "Drum" }, ","), names())
check("what it does", window.view.source:GetText() == "Toy\nUse: Fun.", window.view.source:GetText())
check("nothing by chance here", not window.any:IsShown())
window.use.GetLeft, window.use.GetBottom = function() return 10 end, function() return 10 end
window.use:GetScript("OnEnter")(window.use)
check("a secure button lies over ours", M.toyCaster:IsShown() and M.toyCaster:GetAttribute("type") == "toy" and M.toyCaster:GetAttribute("toy") == 21)
G.combat = true
G.combat = false
M.toyCaster:Hide()
row("Orb"):Click()
window.use.GetLeft, window.use.GetBottom = function() return 10 end, function() return 10 end
window.use:GetScript("OnEnter")(window.use)
check("one that cools down says so and can't be used", window.view.fault:GetText() ~= "" and not M.toyCaster:IsShown(), window.view.fault:GetText())
row("Orb"):Click("RightButton") settle()
check("a favorite toy", h.toys[22].favorite)
row("Kite"):GetScript("OnDragStart")(row("Kite"))
check("onto a bar", last() == "picktoy 21", last())

-- appearances
h.looks = { [101] = { kind = 1, order = 5, items = { { id = 1001, name = "Red Cap", type = 1 }, { id = 1002, name = "Old Cap", type = 2 } } }, [102] = { kind = 1, order = 9, new = true, items = { { id = 1003, name = "Blue Hood", type = 3, loose = true } } },
	[103] = { kind = 1, order = 1, hide = true, items = {} }, [104] = { kind = 14, order = 1, unusable = "Not for you.", items = { { id = 1004, name = "Blade", type = 2 } } } }
TRANSMOG_SOURCE_1, TRANSMOG_SOURCE_2, TRANSMOG_SOURCE_3 = "Boss Drop", "Quest", "Vendor"
window.pages[4]:Click()
local figure = window.view.figure
check("the newest first, hidden ones not", names() == table.concat({ part("Yours", 2), "Blue Hood", "Red Cap" }, ","), names())
check("only what one has is counted", window.count:GetText() == L["You have %d"]:format(2), window.count:GetText())
check("nothing is put on unasked", figure:IsShown() and #figure.worn == 0 and figure.unit == "player" and not window.use:IsShown())
row("Red Cap"):Click()
check("tried on", figure.worn[1] == 1001 and #figure.worn == 1)
check("where from, and what else looks like it", window.view.source:GetText() == "Hogger, Elwynn" and window.view.story:GetText() == L["Also from: %s"]:format("Old Cap"), window.view.source:GetText())
figure.worn = {}
figure:GetScript("OnModelLoaded")(figure)
check("put on again once the figure is there", figure.worn[1] == 1001)
row("Blue Hood"):Click()
check("the other head instead", figure.worn[1] == 1003 and #figure.worn == 1 and not h.looks[102].new)
row("Blue Hood").star:Click() settle()
check("asks before a thing can't be given back", not h.looks[102].favorite and window.view.fault:GetText() ~= "")
row("Blue Hood").star:Click() settle()
check("and then does it", h.looks[102].favorite)
window.kind:Click()
window.menu.chips[2]:Click()
check("swords", names() == table.concat({ part("Yours", 1), "Blade" }, ",") and h.filter == 14, names())
row("Blade"):Click()
check("the hood stays on", #figure.worn == 2 and figure.worn[1] == 1003 and figure.worn[2] == 1004)
check("why not", window.view.fault:GetText() == "Not for you.")
window.search:SetText("bla")
check("found by name", row("Blade"))
window.search:SetText("")
window.any:Click()
check("own gear again", #figure.worn == 0 and not window.any:IsEnabled())

-- sets
h.sets = { { id = 7, name = "Might", label = "Molten Core", pieces = { [1001] = true, [1004] = false } }, { id = 5, name = "Rags", pieces = { [1003] = true }, others = { { id = 6, name = "Rags", more = "Fine", pieces = { [1002] = false } } } } }
window.pages[5]:Click()
check("whole, begun, missing", names() == table.concat({ part("Yours", 1), "Rags", part("Started", 1), "Might", part("Still missing", 1), "Rags (Fine)" }, ","), names())
row("Might"):Click()
check("how much of it", row("Might").state:GetText() == "1/2" and window.view.story:GetText() == L["%d of %d pieces"]:format(1, 2))
check("the figure wears it alone", figure.bare and #figure.worn == 2 and window.view.tiles[2]:IsShown())
row("Might").star:Click() settle()
check("a favorite before it is whole", h.sets[1].favorite)
HideUIPanel(CollectionsJournal) settle()
check("the game's list is as it was", h.filter == 1)
TransmogUtil.OpenCollectionToItem(1004) settle()
check("a link leads to its appearance", window:IsShown() and window.view.name:GetText() == "Blade", window.view.name:GetText())
HideUIPanel(CollectionsJournal)
SetCollectionsJournalShown(true, 1) settle()
HideUIPanel(CollectionsJournal)
h.mounts, h.pets, h.lost = {}, {}, {}
SetCollectionsJournalShown(true) settle()
check("nothing at all is no error", window.none:GetText() == L["You have no mounts yet."] and not window.view:IsShown())
do -- the card to pick a mount from
	h.mounts = { [1] = { name = "Brown Wolf", have = true, usable = true }, [2] = { name = "Grey Wolf", have = true, favorite = true, usable = true }, [3] = { name = "Black Kodo", have = true, usable = false },
		[4] = { name = "White Ram", hidden = true }, [5] = { name = "Raptor", have = false } }
	local function shown() local t = {} for _, own in ipairs(M.pickRows) do if own:IsShown() then t[#t + 1] = own.name:GetText() end end return table.concat(t, ",") end
	local function pick(name) for _, own in ipairs(M.pickRows) do if own:IsShown() and own.name:GetText() == name then return own end end end
	local button = CreateFrame("Button", nil, UIParent)
	K:PickMount(button)
	check("only one's own, favourites first", M.pick:IsShown() and shown() == "Grey Wolf,Black Kodo,Brown Wolf", shown())
	pick("Black Kodo").scripts.OnEnter(pick("Black Kodo"))
	pick("Black Kodo").scripts.OnLeave(pick("Black Kodo"))
	pick("Brown Wolf"):Click()
	check("one click: it comes and the card is gone", last() == "mount 1" and not M.pick:IsShown(), last())
	h.mounts[1].active = true
	K:PickMount()
	pick("Brown Wolf"):Click()
	check("the one ridden: dismounts", last() == "dismount", last())
	h.mounts[1].active = nil
	K:PickMount()
	pick("Brown Wolf"):Click("RightButton") settle()
	check("the right button: a favourite, the card stays", h.mounts[1].favorite and M.pick:IsShown() and shown():find("^Brown Wolf,Grey Wolf"), shown())
	K:PickMount()
	check("once more: closed", not M.pick:IsShown())
	K:PickMount()
	M.pick.scripts.OnKeyDown(M.pick, "W")
	check("other keys go on to the game", M.pick:IsShown())
	M.pick.scripts.OnKeyDown(M.pick, "ESCAPE")
	check("Escape closes it", not M.pick:IsShown())
	K:PickMount()
	M.pick.scripts.OnEvent(M.pick, "PLAYER_REGEN_DISABLED")
	check("a fight closes it", not M.pick:IsShown())
	local fighting = InCombatLockdown
	function InCombatLockdown() return true end
	K:PickMount()
	check("and keeps it closed", not M.pick:IsShown())
	InCombatLockdown = fighting
	for i = 10, 60 do h.mounts[i] = { name = ("Horse %d"):format(i), have = true, usable = true } end
	K:PickMount()
	local _, count = shown():gsub(",", "")
	check("many: all of them, three columns, the wheel for the rest", count == 53 and M.pick.scroll.all > M.pick.scroll.seen, count)
	h.pets = { a = { name = "Cat", species = 1, usable = true, active = true }, b = { name = "Frog", species = 2, usable = true, alias = "Hopper", favorite = true } }
	K:PickPet()
	check("mounts open, the pets' key: the pets instead", M.pick:IsShown() and shown() == "Hopper,Cat", shown())
	pick("Hopper").scripts.OnEnter(pick("Hopper"))
	pick("Hopper"):Click()
	check("one click: the pet comes", last():find("b") and not M.pick:IsShown(), last())
	K:PickPet()
	pick("Cat"):Click("RightButton") settle()
	check("a favourite pet", h.pets.a.favorite and shown() == "Cat,Hopper", shown())
	local calls = #G.calls
	pick("Cat"):Click()
	check("the one that is out: sent away", #G.calls == calls + 1 and last():find("a"), last())
	local toys = h.toys
	h.toys = { [21] = { name = "Kite", have = true, usable = true }, [22] = { name = "Orb", have = true, usable = true, cool = 600 }, [23] = { name = "Drum" } }
	K:PickToy()
	check("the toys one has", shown() == "Kite,Orb", shown())
	check("one that cools down is dimmed", pick("Orb").icon.desaturated and not pick("Kite").icon.desaturated)
	for _, own in ipairs(M.pickRows) do function own:GetLeft() return 100 end function own:GetBottom() return 200 end end
	local kite = pick("Kite")
	kite.scripts.OnEnter(kite)
	local lay = M.pickCaster
	check("a secure button lies over it", lay:IsShown() and lay:GetAttribute("type1") == "toy" and lay:GetAttribute("toy") == 21 and lay:GetAttribute("type") == nil)
	lay.scripts.OnEnter(lay)
	lay.scripts.OnClick(lay, "RightButton") settle()
	check("the right button: a favourite, not used", h.toys[21].favorite and M.pick:IsShown() and not lay:IsShown())
	kite = pick("Kite")
	kite.scripts.OnEnter(kite)
	lay.scripts.OnClick(lay, "LeftButton")
	check("used: the card and the button are gone", not M.pick:IsShown() and not lay:IsShown())
	K:PickToy()
	pick("Kite").scripts.OnEnter(pick("Kite"))
	lay.scripts.OnEvent(lay, "PLAYER_REGEN_DISABLED")
	M.pick.scripts.OnEvent(M.pick, "PLAYER_REGEN_DISABLED")
	check("a fight takes both away", not M.pick:IsShown() and not lay:IsShown())
	h.toys = {}
	K:PickToy()
	check("no toys: says so", M.pick.none:GetText() == L["You have no toys yet."] and M.pick.none:IsShown())
	h.toys = toys
	K:PickToy()
	h.pets = {}
	K:PickPet()
	check("no pets: says so", M.pick.none:IsShown() and M.pick.none:GetText() == L["You have no pets yet."])
	h.mounts = {}
	K:PickMount()
	check("none: says so", M.pick.none:IsShown() and shown() == "")
	K:PickMount()
end
check("no errors", #G.errors == 0, G.errors[1])
G.finish()
