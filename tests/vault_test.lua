-- The guild bank in a window of our own.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "vault" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
local window, L, db = M.vault, K.L, K:GetDB("Windows")
local function settle() for _ = 1, 3 do G.tick() end end
local function last() return tostring(G.calls[#G.calls]) end
local function count(list) local n = 0 for _, own in ipairs(list) do if own:IsShown() then n = n + 1 end end return n end
local function tile(tab, slot) for _, own in ipairs(window.tiles) do if own:IsShown() and own.own.tab == tab and own.own.slot == slot then return own end end end
local function pageOf(key) for _, chip in ipairs(window.pages) do if chip.key == key then return chip end end end
local function titles() local t = {} for _, own in ipairs(window.titles) do if own:IsShown() then t[#t + 1] = own:GetText() end end return table.concat(t, ",") end
local function plain(text) return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local v = G.vault
v.money, v.limit, v.mayTake = 1234500, 500000, true
v.tabs = {
	{ name = "Tränke", see = true, put = true, left = 5, note = "Bitte nur für Raids.", items = { [1] = { 1, 20, 1, "Heiltrank", 0 }, [5] = { 2, 1, 3, "Stab der Glut", 2 }, [98] = { 1, 7, 1, "Heiltrank", 0 } },
		log = { { "deposit", "Kael", "item:1:[Heiltrank]", 20, nil, nil, 0, 0, 2, 3 }, { "withdraw", "Sian", "item:2:[Stab]", 1, nil, nil, 0, 0, 0, 5 }, { "move", nil, "item:1:[Heiltrank]", 7, 1, 3, 0, 0, 0, 0 } } },
	{ name = "Geheim", see = false, put = false, left = 0, items = {} },
	{ name = "", see = true, put = true, left = 0, items = { [2] = { 3, 5, 1, "Großer Heiltrank", 0 } } },
	{ name = "Schau", see = true, put = false, left = -1, items = {} },
}
v.gold = { { "deposit", "Kael", 50000, 0, 0, 1, 0 }, { "repair", "Sian", 1200, 0, 0, 0, 2 } }

check(not window:IsShown(), "closed")
G.openVault()
check(window:IsShown() and GuildBankFrame.alpha == 0, "ours, the game's unseen: " .. tostring(G.errors[1]))
check(window.name:GetText() == "Nachtwache" and count(window.tabs) == 3 and window.tabs[2].index == 3, "only the tabs one may see")
check(count(window.tiles) == 98 and tile(1, 98).count:GetText() == 7, "every place as it lies")
check(window.sub:GetText() == L["%d stacks left to take today"]:format(5), "what is left to take")
check(plain(window.money:GetText()):find("123g 45s", 1, true) and plain(window.limit:GetText()):find("50g", 1, true), "gold, and how much of it: " .. plain(window.limit:GetText()))
tile(1, 5):Click("LeftButton")
check(last() == "pick 1 5", "a click picks up")
tile(1, 5):Click("RightButton")
check(last() == "store 1 5", "a right click takes into the bags")
tile(1, 2):Click("LeftButton")
check(last() == "pick 1 2", "an empty place takes what the mouse holds")
G.held = { "money", 300 }
tile(1, 2):Click("LeftButton")
G.held = nil
check(table.concat(G.calls, ","):find("deposit 300", 1, true), "gold dropped on it is paid in")
tile(1, 1):GetScript("OnEnter")(tile(1, 1))
check(G.tip[1] == "vault 1 1", "tooltip")

-- splitting
local modified, handled = IsModifiedClick, HandleModifiedItemClick
function IsModifiedClick() return true end
function HandleModifiedItemClick() return false end
tile(1, 1):Click("LeftButton")
check(window.split:IsShown(), "shift asks how many")
window.split.field:SetText("50")
window.split.take:Click()
check(last() == "split 1 1 20" and not window.split:IsShown(), "never more than there are: " .. last())
tile(1, 5):Click("LeftButton")
check(not window.split:IsShown(), "not for a single one")
IsModifiedClick, HandleModifiedItemClick = modified, handled

-- by kind
window.kinds:Click()
check(db.vaultKinds and count(window.tiles) == 4 and titles() == L["Consumables"] .. "," .. L["Weapons"] .. "," .. L["Free"], "by kind: " .. titles())
check(tile(1, 2).count:GetText() == 95, "one place stands for the free ones")

-- the other tabs
window.tabs[2]:Click()
settle()
check(GetCurrentGuildBankTab() == 3 and tile(3, 2) and window.sub:GetText() == L["you may only put in"], "another tab")
check(tile(3, 2).alpha == 0.5, "what one can't take is dim")
window.tabs[1]:Click()
settle()

-- searching asks for what isn't known yet
local before = #G.calls
window.search:SetText("heiltrank")
settle()
check(count(window.tiles) == 3 and tile(3, 2) and titles() == "Tränke,Tab 3", "found in all tabs: " .. titles())
check(#G.calls > before and not table.concat(G.calls, ",", before + 1):find("query 2", 1, true), "but not asked for the hidden one")
window.search:SetText("xyz")
settle()
check(window.none:GetText() == L["Nothing found."], "nothing found")
window.search:SetText("")
settle()

-- logs, note
pageOf("log"):Click()
settle()
local rows = window.rows
check(count(rows) == 3 and rows[1].who:GetText() == UNKNOWN and rows[1].when:GetText() == L["just now"] and rows[1].what:GetText():find("Tab") == nil, "the log, newest first")
check(rows[2].did:GetText() == L["took out"] and rows[2].when:GetText() == L["%s ago"]:format(L["%d h"]:format(5)), "who took what, when: " .. rows[2].when:GetText())
pageOf("gold"):Click()
settle()
check(last() == "log 9" and count(rows) == 2 and rows[1].did:GetText() == L["for repairs"] and plain(rows[2].what:GetText()) == "5g", "the gold's log")
pageOf("note"):Click()
settle()
check(window.note:IsShown() and window.note:GetText() == "Bitte nur für Raids.", "the note")
pageOf("things"):Click()

-- gold
G.money = 100000
window.amount:SetText("abc")
window.put:Click()
check(not last():find("deposit") and window.says:GetText() ~= "", "no amount, no payment")
window.amount:SetText("20")
window.put:Click()
check(not last():find("deposit"), "not more than one has")
window.amount:SetText("5g 20s")
window.put:Click()
check(last() == "deposit 52000" and window.amount:GetText() == "", "paid in: " .. last())
window.amount:SetText("60")
window.out:Click()
check(not last():find("withdraw"), "not more than one may")
window.amount:SetText("50")
window.out:Click()
check(last() == "withdraw 500000", "taken out")
v.mayTake = false
check(M.VaultLimit() == 0, "nothing without the right")
v.mayTake, v.limit = true, -1
check(M.VaultLimit() == v.money, "all of it for the leader")

for _, look in ipairs({ "side", "haze", "card" }) do
	db.vault = look
	K:RedrawWindows()
	check(window:IsShown() and #G.errors == 0, look .. ": " .. tostring(G.errors[1]))
end
G.combat = true
window.cross:Click()
check(last() == "close" and not window:IsShown(), "closing ends the visit, in a fight too")
G.combat = false
v.tabs = {}
G.openVault()
check(window.none:GetText() == NO_GUILDBANK_TABS and count(window.tiles) == 0, "a guild without tabs")
window.game:Click()
check(not window:IsShown() and GuildBankFrame.alpha == 1, "the game's own")
CloseGuildBankFrame()
G.openVault()
check(window:IsShown(), "next time ours again")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
