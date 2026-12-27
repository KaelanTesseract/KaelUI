-- The minimap, the line with equipment and bags, the quest list.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "map.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Map", M)
G.start(nil)
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local function near(a, b) return math.abs(a - b) < 0.01 end
local function has(parent, shape)
	for _, f in ipairs(W.frames) do if f.kind == "Texture" and f.parent == parent and tostring(f.texture):find(shape) then return true end end
end

-- The map.
check(Minimap.mask:find("map_mask") and Minimap.width == 200 and Minimap.parent == M.holder, "a square map on our frame")
check(not MinimapCompassTexture:IsVisible() and not GameTimeFrame.StateTexture:IsVisible(), "without the game's pictures")
check(M.holder.parent == MinimapCluster and M.holder.ignoreInLayout and near(M.holder.scale, 768 / 1080), "hidden with the game's map, but not sized by it")
check(Minimap.zoom == 0 and Minimap.zooms == 2, "the zoom is what it was")
check(has(GameTimeFrame, "map_calendar") and has(MinimapCluster.Tracking.Button, "map_track") and has(MinimapCluster.IndicatorFrame.MailFrame, "map_mail"), "our symbols")
check(MinimapZoneText.font[1]:find("Barlow") and TimeManagerClockTicker.font[1]:find("Barlow"), "our font")
MinimapCluster:UpdateMinimapConfig()
check(Minimap.mask:find("map_mask"), "the mask stays ours")
MinimapCluster:SetHeaderUnderneath(true)
check(MinimapCluster.ZoneTextButton.point and MinimapCluster.ZoneTextButton.point[2] == Minimap, "the place's name stays in the map")
Minimap_Update()
check(near(MinimapZoneText.textColor[1], (K.Style.Color("ink"))), "and in our colour")
check(GetMinimapShape() == "SQUARE", "other addons know the shape")

-- Equipment and bags.
local gear, free = M.row.gear, M.row.free
check(gear.value.text == "85 %" and free.value.text == 23, "200 of 235 is 85 %; 23 free slots, the quiver's not counted")
local function color(text, key) local r, g, own = K.Style.Color(key), select(2, K.Style.Color(key)), text.textColor or text.vertexColor; return near(own[1], r) and near(own[2], g) end
check(color(gear.value, "ink") and color(free.value, "ink"), "all well")
G.worn[16] = { 20, 75 }
W.fireEvent("UPDATE_INVENTORY_DURABILITY")
check(gear.value.text == "72 %" and color(gear.value, "warn"), "a warning as soon as one thing wears out")
G.worn[16] = { 0, 75 }
G.free = { [0] = { 0, 0 } }
W.fireEvent("BAG_UPDATE_DELAYED")
check(color(gear.value, "bad") and color(free.value, "bad") and free.value.text == 0, "red: something broken, bags full")
gear.scripts.OnEnter(gear)
check(GameTooltip.lines[2] == "[Item 16] 0 %" and GameTooltip.lines[4] == "[Item 1] 100 %", "the tooltip lists the worst first")
free.scripts.OnEnter(free)
check(GameTooltip.lines[1]:find("bags: 0"), "the bag says what its number is")
G.worn = {}
W.fireEvent("PLAYER_EQUIPMENT_CHANGED")
check(not gear.shown, "nothing worn: nothing said")

-- Texts of the quest list.
local name, have, need = M.Count("5/8 Den Watcher slain")
check(name == "Den Watcher slain" and have == 5 and need == 8, "a count in front")
name, have, need = M.Count("Bolt of Runecloth: 0/4")
check(name == "Bolt of Runecloth" and have == 0 and need == 4, "a count behind")
name, have = M.Count("Speak to 3/4 of them")
check(name == "Speak to 3/4 of them" and not have, "no count")
local title, level, tint = M.Title("|cff40c040[60+] The Suit (Dungeon)|r")
check(title == "The Suit (Dungeon)" and level == "60+" and tint == "40c040", "name, level and its colour")
check(M.Title("Plain") == "Plain" and select(2, M.Title("Plain")) == nil, "a title without a level")

-- The list.
local quests = QuestObjectiveTracker
local block = quests.usedBlocks.quest[1]
local function writes(parent, text)
	for _, f in ipairs(W.frames) do if f.kind == "FontString" and f.parent == parent and f.text == text and f:IsVisible() then return f end end
end
local function bar(line) for _, f in ipairs(W.frames) do if f.kind == "StatusBar" and f.parent == line then return f end end end
local line = block.usedLines[2]
check(writes(block, "Threat of the Winterfall") and writes(block, "56") and not block.HeaderText:IsVisible(), "name and level apart")
check(writes(line, "Winterfall Den Watcher slain") and writes(line, "5/8") and not line.Text:IsVisible(), "so are task and count")
check(bar(line):IsVisible() and near(bar(line).value, 5 / 8), "a line shows the progress")
check(not bar(quests.usedBlocks.quest[2].usedLines[1]):IsVisible(), "none without a count")
check(not bar(quests.usedBlocks.quest[6].usedLines[1]):IsVisible(), "nor when it is done")
check(color(writes(quests.usedBlocks.quest[4].usedLines.QuestComplete, "Ready for turn-in"), "rep"), "ready: green")
local function sign(i)
	local button = quests.usedBlocks.quest[i].poiButton
	for _, f in ipairs(W.frames) do if f.kind == "Texture" and f.parent == button then return f, button end end
end
local one, round = sign(1)
local dashes = 0
for _, block in pairs(quests.usedBlocks.quest) do for _, line in pairs(block.usedLines or {}) do if line.Dash and line.Dash:IsShown() then dashes = dashes + 1 end end end
check(dashes == 0, "no dash over our words")
check(one.texture:find("quest_on", 1, true) and round.NormalTexture.parent ~= round and not round.Display:IsShown(), "a sign of our own for the quest on the map")
check(sign(4).texture:find("quest_done", 1, true) and color(sign(4), "rep") and sign(3).texture:find("quest_open", 1, true), "a tick when ready, a ring otherwise")
check(color(sign(2), "mana"), "blue for one that comes again")
quests.quests[1][3] = "6/8 Winterfall Den Watcher slain"
quests:Update()
check(writes(line, "6/8") and near(bar(line).value, 6 / 8), "it follows the quest")
check(quests.Header.alpha == 0 and quests.Header.MinimizeButton.mouse == false, "no heading")
quests.isCollapsed = true
quests:Update()
check(quests.Header.alpha == 1 and quests.Header.MinimizeButton.mouse == true, "except to unfold the list")
quests.isCollapsed = false
quests:Update()
ObjectiveTrackerManager.SetTextSize()
check(ObjectiveTrackerLineFont.font[1]:find("Barlow"), "Edit Mode's text size doesn't bring the old font back")
check(near(ObjectiveTrackerFrame.scale, 768 / 1080 * 200 / 240), "as wide as the map")
M.holder.GetRight = function(self) return UIParent.width / self.scale - 13 end
M.holder.GetEffectiveScale = function(self) return self.scale end
ObjectiveTrackerFrame.point[5] = -218 * 1.2 -- (where the last version put it)
W.fireEvent("EDIT_MODE_LAYOUTS_UPDATED")
G.tick()
local unit = 768 / 1080
check(near(QuestObjectiveTracker:GetRight() * ObjectiveTrackerFrame.scale / unit, UIParent.width / unit - 13), "its quests end where the map does")
check(near(ObjectiveTrackerFrame.point[5] * ObjectiveTrackerFrame.scale / unit + 47 / 1.2 * -1, -245), "and begin right under the line")
ObjectiveTrackerFrame.point[4] = -400
W.fireEvent("EDIT_MODE_LAYOUTS_UPDATED")
G.tick()
check(ObjectiveTrackerFrame.point[4] == -400, "moved far away, it stays there")
ObjectiveTrackerFrame.point[4] = -10

-- Friends.
local friends = M.friends
check(friends.value.text == 3 and not QuickJoinToastButton:IsVisible(), "friends online, instead of the game's button")
G.friends = { 4, 0 }
W.fireEvent("BN_FRIEND_ACCOUNT_ONLINE")
check(friends.value.text == 4, "one more comes online")
friends.scripts.OnEnter(friends)
check(GameTooltip.lines[2] == "Friend 1 Hero 1" and #G.errors == 0, "the tooltip says who: " .. tostring(GameTooltip.lines[2]))
friends:Click()
check(G.opened == 1, "a click opens the friends list")
QuickJoinToastButton:SetParent(UIParent)
QuickJoinToastButton.scripts.OnShow(QuickJoinToastButton)
check(not QuickJoinToastButton:IsVisible(), "the game's button stays away")

-- The arrow.
local fold = ObjectiveTrackerFrame.Header.MinimizeButton
W.inSecure = true
fold.scripts.OnClick(fold)
check(ObjectiveTrackerFrame.isCollapsed and ObjectiveTrackerFrame.updated and #G.errors == 0, "the arrow folds the list")
fold.scripts.OnEnter(fold)
check(GameTooltip.lines[1] == "Show quests", "and says what it does")
fold.scripts.OnClick(fold)
check(not ObjectiveTrackerFrame.isCollapsed, "and unfolds it")
W.inSecure = nil

-- The mounts' symbol: only with the windows' module, which brings the card.
check(not M.ride:IsShown(), "no mount button without the windows")
do
	local at
	function K:PickMount(button) at = button end
	K:RedrawMountButton()
	M.ride:Click()
	function K:PickPet(button) at = button end
	K:RedrawMountButton()
	check(M.ride:IsShown() and at == M.ride, "the mount button opens the card under itself")
	K:GetDB("Map").mounts = false
	K:RedrawMountButton()
	check(not M.ride:IsShown(), "it can be switched off")
	M.pet:Click()
	check(M.pet:IsShown() and at == M.pet and M.pet.points[1][2] == M.symbol, "the pets' button moves up into its place")
	check(not M.book:IsShown(), "no book button without the helpers")
	function K:PickToy(button) at = button end
	function K:PickBook(button) at = button end
	K:RedrawMountButton()
	M.toy:Click()
	check(M.toy:IsShown() and at == M.toy and M.toy.points[1][2] == M.pet, "the toys beside the pets")
	M.book:Click()
	check(M.book:IsShown() and at == M.book and M.book.points[1][2] == M.toy, "the books beside the toys")
	K.PickPet, K.PickToy, K.PickBook = nil, nil, nil
	K:GetDB("Map").mounts, K.PickMount = true, nil
	K:RedrawMountButton()
end

-- Folded behind the first symbol until the mouse comes to it.
do
	local folded, coords = M.folded, MinimapCluster.MinimapContainer.PlayerCoords
	function K:PickPet() end
	K:RedrawMountButton()
	local function wait() for _ = 1, 3 do W.update(0.4) end end
	wait()
	check(folded.alpha == 0 and not M.pet.mouse and M.symbol:IsShown() and coords.alpha == 1, "folded: only the first symbol")
	local over = true
	M.symbol.IsMouseOver = function() return over end
	M.symbol.scripts.OnEnter(M.symbol)
	wait()
	check(folded.alpha == 1 and M.pet.mouse and coords.alpha == 0, "the mouse comes: all there, the coordinates make room")
	over = false
	wait()
	wait()
	check(folded.alpha == 0 and not M.pet.mouse and coords.alpha == 1, "it leaves: folded again")
	K:GetDB("Map").fold = false
	K:RedrawMountButton()
	wait()
	wait()
	check(folded.alpha == 1 and M.pet.mouse and coords.alpha == 1, "or always there")
	K:GetDB("Map").fold, K.PickPet = true, nil
	K:RedrawMountButton()
	M.symbol.IsMouseOver = nil
end

-- The other addons' buttons.
local questie, nucleus, hidden = LibDBIcon10_Questie, NucleusMinimapButton, LibDBIcon10_Hidden
check(questie.parent == M.window and nucleus.parent == M.window and QuestieFrame1.parent == Minimap, "buttons are collected, pins stay on the map")
check(M.symbol:IsShown() and not M.window:IsShown() and questie.ring.alpha == 0, "a symbol instead, the golden rings gone")
M.symbol:Click()
local ours, opened = KaelUIMinimapButton
check(M.taken[1] == ours and ours.parent == M.window and ours.point[2] == M.window, "KaelUI's own button stands first")
function K:OpenOptions(tab) opened = tab end
ours:Click()
check(opened == "general", "and opens the settings")
check(M.window:IsShown() and questie:IsVisible() and not hidden:IsVisible(), "a click shows them, but not the ones switched off")
check(questie.point[2] == M.window and questie.point[4] ~= nucleus.point[4], "side by side")
questie:SetPoint("CENTER", Minimap, "CENTER", 80, 80)
check(questie.point[2] == M.window, "their addon can't put them back")
hidden:Show()
check(hidden.point[2] == M.window and M.window.point[2] == M.holder, "switched on, it joins them, over the map")
G.addonButton("LibDBIcon10_Late")
W.fireEvent("ADDON_LOADED", "Late")
G.tick() G.tick()
check(LibDBIcon10_Late.parent == M.window, "one that comes later too")
M.window.scripts.OnUpdate(M.window, 1)
check(M.window:IsShown(), "the window waits a moment")
M.window.scripts.OnUpdate(M.window, 1.5)
check(not M.window:IsShown(), "and closes without the mouse")

-- In a fight nothing is moved.
W.blockedMessages = 0
G.enterCombat()
UIParent.scale = 0.8
K:RefreshStyle()
W.fireEvent("EDIT_MODE_LAYOUTS_UPDATED")
G.tick()
check(W.blockedMessages == 0, "nothing blocked in a fight")
G.leaveCombat()
check(near(ObjectiveTrackerFrame.scale, 768 / 1080 / 0.8 * 200 / 240), "caught up afterwards")
UIParent.scale = 1

local x, y, height = K:QuestListPlace()
check(near(x, -13 * 768 / 1080) and y < -200 * 768 / 1080 and height >= 0 and height <= 60 and height % 1 == 0, "the place for Edit Mode")
-- The eye of the group finder.
local eye, mail = QueueStatusButton, MinimapCluster.IndicatorFrame.MailFrame
mail:Hide()
check(eye:GetParent() == M.top and eye.Eye.alpha == 0 and has(eye, "map_eye") and QueueStatusFrame.NineSlice.alpha == 0, "the eye: our symbol on the map")
check(select(4, eye:GetPoint()) == 6 and not G.edited, "in the corner, past Edit Mode's functions")
mail:Show()
check(select(4, eye:GetPoint()) == 34, "beside the mail")
eye:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
eye:SetScale(1.4)
check(select(4, eye:GetPoint()) == 34 and eye.scale == 1, "it stays when Edit Mode moves it")
local quiet = table.concat(M.eye.vertexColor, " ")
eye.glowLocks.call = true
eye:UpdateGlow()
check(table.concat(M.eye.vertexColor, " ") ~= quiet and #G.errors == 0, "somebody calls: another colour " .. tostring(G.errors[1]))
-- Gold.
local function plain(text) return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
check(plain(M.gold.value.text) == "123g", "gold under the map, without silver: " .. plain(M.gold.value.text))
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
G.money = 1334567
W.fireEvent("PLAYER_MONEY")
G.money = 1304567
W.fireEvent("PLAYER_MONEY")
KaelUIDB.Gold.other = { name = "Twink", money = 10000, came = 0, went = 0 }
M.gold.scripts.OnEnter(M.gold)
local tip = plain(table.concat(GameTooltip.lines, "\n"))
check(tip:find(K.L["This session"] .. " +7g", 1, true) and tip:find(K.L["Earned"] .. " 10g", 1, true) and tip:find(K.L["Spent"] .. " 3g", 1, true), "what this session brought: " .. tip)
check(tip:find(K.L["Whole account"] .. " 131g 45s 67", 1, true) and tip:find("Twink 1g", 1, true), "all characters together")
W.fireEvent("PLAYER_ENTERING_WORLD", false, true)
check(KaelUIDB.Gold[UnitGUID("player")].came == 100000, "a /reload goes on counting")
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
check(KaelUIDB.Gold[UnitGUID("player")].came == 0, "logging in begins anew")
G.money = 1234567890
W.fireEvent("PLAYER_MONEY")
check(plain(M.gold.value.text) == "123k", "much gold stays short: " .. plain(M.gold.value.text))

-- The quests in a dungeon.
local function watched() table.sort(G.watched) return table.concat(G.watched, ",") end
local function go(...) G.place = { ... } W.fireEvent("PLAYER_ENTERING_WORLD", false, false) G.tick() G.tick() end
G.tick()
check(watched() == "11,12,13,14,15", "outside all quests stay")
go("The Deadmines", "party", 36)
check(watched() == "11,13,14", "inside only its own: by heading, by its words, by the map: " .. watched())
W.fireEvent("QUEST_WATCH_UPDATE", 15)
check(watched() == "11,13,14,15", "one that goes on in here comes back")
go("Elwynn", "none", 0)
check(watched() == "11,12,13,14,15", "outside they are all back: " .. watched())
go("The Deadmines", "party", 36)
check(watched() == "11,13,14,15", "and what was learned is kept")
go("Molten Core", "raid", 409)
check(watched() == "14", "from one into the other: " .. watched())
K:GetDB("Map").ownQuests = false
K:RedrawQuestList()
check(watched() == "11,12,13,14,15", "switched off: all are back")
K:GetDB("Map").ownQuests = true
G.combat = true
K:RedrawQuestList()
check(watched() == "11,12,13,14,15", "never in a fight")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
G.tick()
check(watched() == "14", "but after it")
go("Alterac", "pvp", 30)
check(watched() == "11,12,13,14,15" and #G.errors == 0, "battlegrounds keep all: " .. tostring(G.errors[1]))
-- Drawn once more after entering the world.
G.tick()
G.tick()
Minimap.zoom, Minimap.zooms, Minimap.mask = 3, 0, "other"
W.fireEvent("PLAYER_ENTERING_WORLD")
G.tick()
check(Minimap.zoom == 2 and Minimap.mask:find("map_mask"), "another zoom for a moment, and our mask")
G.tick()
check(Minimap.zoom == 3 and Minimap.zooms == 2, "then the zoom it had")
M.WakeMap()
Minimap:SetZoom(5)
G.tick()
check(Minimap.zoom == 5, "the wheel turned meanwhile counts")
G.finish()
