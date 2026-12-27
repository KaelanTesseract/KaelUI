-- The Legacy window: challenges, rewards, trees; points are only spent with "Apply".
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "legacy" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
check("it starts", #G.errors == 0, G.errors[1])
local window = M.legacy
local function shown(pool) local list = {} for _, one in ipairs(pool) do if one:IsShown() then list[#list + 1] = one.name.text end end return table.concat(list, ",") end
local function row(name) for _, own in ipairs(window.rows) do if own:IsShown() and own.name.text == name then return own end end end
local function group(name) for _, own in ipairs(window.groups) do if own:IsShown() and own.name.text == name then return own end end end

G.openLegacy(2)
check("ours opens on the page asked for, the game's unseen", window:IsShown() and LegacySystemFrame.alpha == 0 and window.pane:IsShown() and #G.errors == 0, G.errors[1])
check("with one's own class", shown(window.rows) == "Healer,Totem master" and group("Shaman").on, shown(window.rows))
check("the groups, with what is in those below", shown(window.groups) == "Last earned,Classes,Shaman,Mage,Dungeons" and group("Classes").count.text == "1/3" and group("Dungeons").count.text == "1/3", shown(window.groups) .. group("Dungeons").count.text)
check("done and not done", row("Healer").state.text == "03.12.26" and row("Totem master").state.text == "40/100" and row("Healer").worth.text == 10, row("Totem master").state.text)
check("points of all", window.score.text == "Legacy Points 15 / 300")
row("Healer"):Click()
check("opened: the reward", row("Healer").reward:IsShown() and row("Healer").reward.text == "Title: Healer" and not row("Healer").track:IsShown())
row("Totem master"):Click()
local part = row("Totem master").parts[1]
check("opened: how far, with a bar", part:IsShown() and part.bar:IsShown() and part.words.text == "40/100" and not row("Healer").reward:IsShown())
row("Totem master").track:Click()
check("watched", G.watched[1] and group("Watched") and row("Totem master").track.label.text == "Stop watching")
group("Watched"):Click()
check("the watched ones", shown(window.rows) == "Totem master")
row("Totem master"):Click()
if not row("Totem master").track:IsShown() then row("Totem master"):Click() end
row("Totem master").track:Click()
check("no more", not G.watched[1] and shown(window.rows) == "")
group("Mage"):Click()
check("another character's counts as open", row("Fire").state.text == "Earned by Jaina")
group("Dungeons"):Click()
check("what isn't for this one is left out", shown(window.rows) == "Deadmines,All of them,Shadowfang", shown(window.rows))
check("how many of them", row("All of them").state.text == "1/3")
row("All of them"):Click()
check("challenges in a challenge", row("All of them").parts[2].name.text == "Shadowfang")
row("All of them").parts[2]:Click()
check("lead there", row("Shadowfang").track:IsShown() and not row("All of them").parts[1]:IsShown())
window.filters.done:Click()
check("only the done", shown(window.rows) == "Deadmines")
window.filters.open:Click()
check("only the open", shown(window.rows) == "All of them,Shadowfang", shown(window.rows))
window.filters.all:Click()
window.search:SetText("defeat")
check("search in all", shown(window.rows) == "Deadmines,Shadowfang", shown(window.rows))
window.search:SetText("zzz")
check("nothing found", window.none:IsShown())
group("Last earned"):Click()
check("the last ones first", shown(window.rows) == "Healer,Deadmines" and window.search:GetText() == "", shown(window.rows))
G.modified = "CHATLINK"
local linked
ChatFrameUtil = { InsertLink = function(text) linked = text end }
row("Healer"):Click()
G.modified = nil
check("into the chat", linked == "[Healer]")
LegacySystemFrame:SelectChallenge(4)
check("a link leads to it", row("All of them") and row("All of them").parts[1]:IsShown())
G.challenges[6][5], G.challenges[6][6], G.challenges[6].date = true, true, { 23, 12, 26 }
W.fireEvent("ACHIEVEMENT_EARNED", 6)
G.tick()
check("one more earned", row("Shadowfang").state.text == "23.12.26" and group("Dungeons").count.text == "2/3")

-- Rewards
group("Dungeons"):Click()
window.pane.Place(0, 0, 100, 50, 500)
if not window.pane.mark:IsShown() then error("mark") end
window.pages.rewards:Click()
check("the rewards", shown(window.prizes) == "Prize 10,Prize 25,Prize 50" and window.prizes[1].state.text == "Reached" and window.prizes[2].state.text == "10 more points" and not window.pane:IsShown())
check("no scroll mark left behind", not window.pane.mark:IsShown())

-- Trees
window.pages.tree:Click()
local nodes = window.nodes
local function seen() local n = 0 for _, node in ipairs(nodes) do if node:IsVisible() then n = n + 1 end end return n end
check("a tree", seen() == 4 and nodes[1].count.text == "1/1" and window.free.text == "3 points free" and not window.undo:IsShown() and window.reset:IsShown(), seen())
nodes[3]:Click()
check("a point laid out, not spent", nodes[3].count.text == "1/2" and window.free.text == "2 points free" and window.undo:IsShown() and #G.did == 0)
window.undo:Click()
check("taken back", nodes[3].count.text == "0/2" and window.free.text == "3 points free")
nodes[4]:Click()
window.menu.chips[2]:Click()
check("one of two", G.legacy[1187][4].entry == 42 and nodes[4].count.text == "1/1")
nodes[4]:Click("RightButton")
check("and none", nodes[4].count.text == "0/1")
nodes[2]:Click()
G.combat = true
M.DrawLegacy()
check("not in a fight", window.apply:IsEnabled() == false)
G.combat = false
M.DrawLegacy()
window.apply:Click()
check("applied", #G.did == 1 and not window.undo:IsShown())
window.reset:Click()
check("reset asks first", nodes[2].count.text == "1/3")
window.reset:Click()
check("then lays all back, to be applied", nodes[2].count.text == "0/3" and window.undo:IsShown() and #G.did == 1)
window.undo:Click()
nodes[1].scripts.OnEnter(nodes[1])
nodes[4].scripts.OnEnter(nodes[4])
window.trees[2]:Click()
check("another tree", seen() == 1 and #G.errors == 0, G.errors[1])
window.trees[3]:Click()
check("an empty one", seen() == 0 and #G.errors == 0, G.errors[1])
G.locked = true
M.DrawLegacy()
check("none yet", #G.errors == 0 and window.apply:IsEnabled() == false, G.errors[1])

-- Closing, looks
G.combat = true
window.cross:Click()
check("in a fight ours alone closes", not window:IsShown() and LegacySystemFrame:IsShown())
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check("after it the game's", not LegacySystemFrame:IsShown())
for _, look in ipairs({ "side", "haze", "card" }) do
	M.DB().legacy = look
	G.openLegacy(1)
	K:RedrawWindows()
	check("look " .. look, window:IsShown() and window.track:IsShown() and #G.errors == 0, G.errors[1])
end
window.game:Click()
check("the game's window", not window:IsShown() and LegacySystemFrame.alpha == 1)
LegacySystemFrame:Hide()
G.openLegacy()
check("ours again next time", window:IsShown())
G.finish()
