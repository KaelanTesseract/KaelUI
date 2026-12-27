local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "groups" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
local window, L, f = M.groups, K.L, G.finder
local grouped, leads, size, quiet, told, invited = false, false, 0, false, nil, nil
function IsInGroup() return grouped end
function UnitIsGroupLeader() return leads end
function UnitIsGroupAssistant() return false end
function GetNumGroupMembers() return size end
function UnitLevel() return 20 end
C_ChatInfo.InChatMessagingLockdown = function() return quiet end
ChatFrameUtil.SendTell = function(name) told = name end
C_PartyInfo.InviteUnit = function(name) invited = name end
local function settle() for _ = 1, 5 do G.tick() end end
local function names(pool) local t = {} for _, row in ipairs(pool) do if row:IsShown() then t[#t + 1] = (row.name:GetText():gsub(" *|c.*", "")) end end return table.concat(t, ",") end
local function row(pool, name) for _, own in ipairs(pool) do if own:IsShown() and own.name:GetText():find(name, 1, true) then return own end end end
local function last() return G.calls[#G.calls] end
local function count(word) local n = 0 for _, own in ipairs(G.calls) do if own:find("^" .. word) then n = n + 1 end end return n end

f.results = {
	[1] = { name = "Mira", class = "PRIEST", level = 19, ids = { 1 }, roles = { healer = true }, age = 300 },
	[2] = { name = "Tarok", ids = { 1, 2 }, age = 60, comment = "need heal", people = { { name = "Tarok", class = "WARRIOR", level = 20, role = "TANK" }, { name = "Bo", class = "MAGE", level = 19, role = "DAMAGER" } } },
	[3] = { name = "Zed", class = "ROGUE", level = 22, ids = { 2 }, age = 10 } }
G.openFinder()
check("opens with the game's window, which is unseen", window:IsShown() and LFGParentFrame.alpha == 0)
check("no search without a click", count("search") == 0)
check("places that suit the level", names(window.places) == "Any dungeon,Classic,Wailing Caverns,Deadmines", names(window.places))
check("groups first, then players, the newest first", names(window.people) == table.concat({ L["Groups: %d"]:format(1), "Tarok", L["On their own: %d"]:format(2), "Zed", "Mira" }, ","), names(window.people))
check("a group's size and roles", row(window.people, "Tarok").many:GetText() == "2/5" and row(window.people, "Tarok").signs[1].many:GetText() == 1)
window.levels:Click()
check("all levels on request", names(window.places):find("Stratholme", 1, true), names(window.places))
window.levels:Click()

row(window.places, "Deadmines"):Click()
check("the choice narrows the list", not row(window.people, "Zed") and row(window.people, "Mira"))
window.search:Click()
check("the search asks for the chosen", last() == "search 2 1", last())
window.search:Click()
check("only one search at a time", count("search") == 1)
W.fireEvent("LFG_LIST_SEARCH_RESULTS_RECEIVED") settle()
row(window.places, "Classic"):Click()
check("a headline takes all below it", row(window.people, "Zed"))
row(window.places, "Classic"):Click()
local before = count("search")
check("refresh is there beside the list", window.again:IsShown() and window.again:IsEnabled())
window.again:Click()
check("it asks for the same again, once", count("search") == before + 1 and not window.again:IsEnabled(), last())
settle()
check("no answer: it can be tried again", window.again:IsEnabled() and window.search:IsEnabled())
window.search:Click()
check("nothing chosen asks for all that suit", last() == "search 2 1,2,4", last())
W.fireEvent("LFG_LIST_SEARCH_FAILED") settle()
f.results, G.kept = {}, f.results
W.fireEvent("LFG_LIST_SEARCH_RESULT_UPDATED", 1) settle()
check("a failed search says so", window.none:IsShown() and window.none:GetText() == L["The search failed. Wait a moment and try again."])
f.results = G.kept
W.fireEvent("LFG_LIST_SEARCH_RESULT_UPDATED", 1) settle()

row(window.people, "Tarok"):Click()
window.invite:Click()
check("a group can't be invited", invited == nil)
window.whisper:Click()
check("but its leader can be asked", told == "Tarok")
row(window.people, "Mira"):Click()
window.invite:Click()
check("a single player can be invited", invited == "Mira")
grouped, leads, invited = true, false, nil
window.invite:Click()
check("not by a mere member", invited == nil)
grouped = false
row(window.people, "Tarok"):GetScript("OnEnter")(row(window.people, "Tarok"))
check("the tooltip works", #G.errors == 0, G.errors[1])

window.pages[2]:Click()
check("the game's own field is borrowed", LFGListingComment:GetParent() == window.form and LFGListingComment.TopTex.alpha == 0)
check("nothing chosen, nothing listed", window.form.say:GetText() == L["Choose on the left what you want to do."], window.form.say:GetText())
window.post:Click()
row(window.places, "Deadmines"):Click()
check("the play style is a must", window.form.say:GetText() == L["Choose how you like to play."])
window.post:Click()
check("so far nothing went out", count("list") == 0)
window.form.styles[2]:Click()
window.form.roles[1]:Click()
check("roles are kept by the game", f.roles.tank and f.roles.healer and not f.roles.dps)
f.refuse = true
window.post:Click()
check("a refusal is told", window.form.say:GetText() == L["The game didn't take it. Wait a moment and try again."])
f.refuse = nil
window.post:Click() settle()
check("listed, and then those who look for the same", last() == "list 1 2" and window.right:IsShown() and window.state:GetText() == L["You are listed"] and row(window.places, "Deadmines"), last())
check("the field goes back", LFGListingComment:GetParent() == LFGListingFrame.ActivityView and LFGListingComment.TopTex.alpha == 1 and LFGListingComment:GetWidth() == 394)
check("with its own letters", LFGListingComment.EditBox.font[1] == "Fonts\\GAME.TTF" and LFGListingComment.EditBox.font[2] == 12 and LFGListingComment.EditBox.textColor[2] == 0.9)
window.pages[2]:Click()
row(window.places, "Wailing Caverns"):Click()
window.post:Click() settle()
check("a change keeps the voice chat", last() == "update 1,2", last())
window.off:Click() settle()
check("taken off", f.own == nil and last() == "unlist" and not window.off:IsShown())

window.PickKind(120)
check("the free kind needs a description", window.form.say:GetText() == L["Write what you are up to."], window.form.say:GetText())
f.text = "Fishing contest"
LFGListingComment.EditBox:GetScript("OnTextChanged")(LFGListingComment.EditBox, true)
window.post:Click() settle()
check("and is listed with one", last() == "list 6 2", last())
C_LFGList.RemoveListing() settle()
window.pages[2]:Click()
window.PickKind(2)
row(window.places, "Deadmines"):Click()
grouped, leads, size = true, true, 5
W.fireEvent("GROUP_ROSTER_UPDATE") settle()
local before = count("list")
window.post:Click()
check("a full group isn't listed", count("list") == before and window.form.say:GetText() == L["Your group is full for this: %d is the most."]:format(5))
window.form.roles[1]:Click()
check("in a group the role is the group's", last() == "role TANK")
leads = false
W.fireEvent("PARTY_LEADER_CHANGED") settle()
check("a member sees it can't list", window.form.say:GetText() == L["Only the leader can list your group."] and not window.form.field:IsShown() and LFGListingComment:GetParent() ~= window.form)
grouped = false
W.fireEvent("GROUP_ROSTER_UPDATE") settle()

W.fireEvent("LFG_LIST_SHOW_SEARCH", { 5 }) settle()
check("a search from elsewhere is shown", window.right:IsShown() and names(window.places) == "Molten Core", names(window.places))
quiet = true
W.fireEvent("LFG_LIST_SEARCH_RESULT_UPDATED", 1) settle()
check("a boss fight keeps it secret without an error", window.none:GetText() == L["The game allows no messages right now."] and #G.errors == 0, G.errors[1])
quiet = false

G.combat = true
window.cross:Click()
check("in a fight only ours closes", not window:IsShown() and LFGParentFrame:IsShown())
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check("after it the game's too", not LFGParentFrame:IsShown())
G.openFinder()
window.pages[2]:Click()
window.game:Click()
check("the game's window on request, with its field", not window:IsShown() and LFGParentFrame.alpha == 1 and LFGListingComment:GetParent() == LFGListingFrame.ActivityView)
LFGParentFrame:Hide()
K:GetDB("Windows").groups = "side"
G.openFinder()
check("ours again the next time", window:IsShown() and window:GetHeight() > 1000)
check("no errors", #G.errors == 0, G.errors[1])
G.finish()
