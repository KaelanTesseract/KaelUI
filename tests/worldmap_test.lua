-- The map and the quest log in a window of our own.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, window, map = K:GetDB("Windows"), M.map, WorldMapFrame
local function said(text) for _, c in ipairs(G.calls) do if c == text then return true end end return false end
local function names() local n = {} for _, r in ipairs(M.questRows) do if r:IsShown() then n[#n + 1] = r.name:GetText() end end return table.concat(n, ", ") end
local function row(id) for _, r in ipairs(M.questRows) do if r:IsShown() and r.quest.id == id then return r end end end
local function way() local n = {} for _, c in ipairs(window.crumbs) do if c:IsShown() then n[#n + 1] = c.text:GetText() end end return table.concat(n, " > ") end
local function text(word) for _, t in ipairs(M.questTexts) do if t:IsShown() and t:GetText() == word then return true end end return false end

check(not window:IsShown() and map.scale == nil or map.scale == 1, "closed, and the game's map untouched")
G.openMap()
check(window:IsShown() and map:IsShown(), "ours opens with the game's")
check(math.abs(map:GetScale() * 697 - 760 * window:GetScale()) < 1, "the map fits our frame")
local _, to = map:GetPoint(1)
check(to == window, "and stands in it, though the game placed it elsewhere")
check(map.BorderFrame.NineSlice.alpha == 0 and QuestMapFrame.alpha == 0, "the game's frame and list are unseen")
map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
check(select(2, map:GetPoint(1)) == window, "the game cannot move it away")
check(way() == "Azeroth > Eastern Kingdoms > Stranglethorn Vale", "the way to this map: " .. way())
check(names() == "The Ancient Statuette, Forsaken Diseases, Hunting in Stranglethorn, The Vile Reef", "all quests: " .. names())
check(row(103).line:GetText() == "Tiger: 7/10" and row(102).line:GetText() == K.L["Ready to hand in"], "how far each is")
check(row(101).dot:IsShown() and not row(102).dot:IsShown(), "the tracked ones have a dot")
check(window.count:GetText() == K.L["%d of %d"]:format(4, 25), "how many: " .. tostring(window.count:GetText()))

window.crumbs[2]:Click()
check(said("open map 1415"), "a step of the way opens that map")
G.tick(0.1)
check(way() == "Azeroth > Eastern Kingdoms > " .. K.L["Choose a zone"], "a continent offers its zones: " .. way())
local function maps() local n = {} for _, c in ipairs(window.menu.chips) do if c:IsShown() then n[#n + 1] = c.text:GetText() end end return table.concat(n, ", ") end
check(not window.arrows[1]:IsShown() and window.arrows[2]:IsShown(), "an arrow only where there is something to choose")
window.arrows[2]:Click()
check(window.menu:IsShown() and maps() == "Eastern Kingdoms, Kalimdor", "the arrow lists the continents: " .. maps())
window.menu.chips[2]:Click()
check(said("open map 1414") and not window.menu:IsShown(), "one of them opens")
G.tick(0.1)
window.crumbs[3]:Click()
check(maps() == "Ashenvale, Darkshore", "its zones by name, without the ones the game hides: " .. maps())
W.fireEvent("GLOBAL_MOUSE_DOWN")
check(not window.menu:IsShown(), "a click elsewhere closes the list")
check(map.WorldMapTrackingOptionsButton.Icon.alpha == 0, "the filter has our sign")
G.combat = true
window.arrows[2]:Click()
check(maps() == "" and window.menu.note:IsShown(), "in a fight the list says how else")
window.menu:Hide()
local n = #G.calls
window.crumbs[1]:Click()
row(101):Click()
check(#G.errors == 0 and M.ChosenQuest() == 101 and not said("open map 1440"), "in a fight a quest can be read, the map stays: " .. tostring(G.errors[1]))
G.combat = false
window.back:Click()
row(101):Click()
check(said("open map 1440") and said("point 101"), "a quest is shown on its map")
check(text("The Ancient Statuette") and text("Ancient Statuette: 0/1") and text("Long ago."), "and can be read")
check(M.questThings[1].name:GetText() == "Hunting Bow" and M.questThings[3].name:GetText() == "Potion", "with its rewards")
M.questThings[2].tile.scripts.OnEnter(M.questThings[2].tile)
check(GameTooltip.gift == "choice2 101", "a reward's tooltip")
check(not M.questPage.share:IsShown(), "alone nobody to share it with")
M.questPage.watch:Click()
check(not G.log[2][7], "no longer tracked")
M.questPage.drop:Click()
check(not said("abandon 101") and M.questPage.lost:IsShown(), "abandoning asks first")
window.back:Click()
row(101):Click()
M.questPage.drop:Click()
check(not said("abandon 101"), "and asks again after going away")
M.questPage.drop:Click()
G.tick(0.1)
check(said("abandon 101") and M.ChosenQuest() == nil and not names():find("Ancient", 1, true), "the second click abandons it")

M.questParts[1]:Click()
check(names() == "Hunting in Stranglethorn, The Vile Reef", "a zone folds: " .. names())
M.SearchQuests("bottle")
check(names() == "Forsaken Diseases", "the search looks into folded zones and at the goals: " .. names())
M.SearchQuests("xyz")
check(names() == "" and window.count:IsShown(), "nothing fits")
M.SearchQuests("")

QuestMapFrame_ShowQuestDetails(103)
check(M.ChosenQuest() == 103, "a pin on the map opens the quest here")
window.back:Click()
for _, look in ipairs({ "cover", "book", "list" }) do
	db.map = look
	K:RedrawWindows()
	check(#G.errors == 0 and window:IsShown() and names() ~= "", look .. " " .. tostring(G.errors[1]))
end
db.map = "cover"
K:RedrawWindows()
for _ = 1, 80 do window.Fade(0.1) end
check(not window.float:GetParent():IsShown(), "on the map the list goes when the mouse is away")
function window.seat:IsMouseOver() return true end
for _ = 1, 20 do window.Fade(0.1) end
check(window.float:GetParent():IsShown() and window.float:GetParent().alpha == 1, "and comes back")
window.size:Click()
check(db.mapLarge and window:GetWidth() > 1000, "large")
window.size:Click()
map:SetAlpha(0.5)
check(window.alpha == 0.5, "pale together while walking")
map:SetAlpha(1)
map.BorderFrame.CloseButton:Click()
check(not window:IsShown(), "closed with the game's")
G.openMap()

-- The filter's button shows our sign only; the flight points.
check(map.WorldMapTrackingOptionsButton:GetHighlightTexture().alpha == 0, "no second sign under the mouse")
map.id = 1434
local function flights() M.flights.scripts.OnUpdate(M.flights, 1) local t = {} for _, s in ipairs(M.flightSigns) do if s:IsShown() then t[#t + 1] = s.node.name .. (s.known and "+" or "-") end end return table.concat(t, ",") end
G.nodes[1434] = { { 1, "Gomm", 1, 0.3, 0.3 }, { 2, "Bay", 0, 0.4, 0.8 }, { 3, "Fort", 2, 0.5, 0.1 }, { 4, "zzOld", 0, 0.6, 0.5 }, { 5, "Far", 1, 1.4, 0.5 } }
check(flights() == "Gomm-,Bay-" and G.pins[1].alpha == 0, "ours and the neutral ones, the game's unseen: " .. flights())
M.flightSigns[1].scripts.OnEnter(M.flightSigns[1])
check(G.tip[1] == "Gomm" and G.tip[2] == K.L["Not known yet"] and G.tip[3]:find("KaelUI"), "what it says")
G.nodes[1414] = { { 1, "Gomm", 1, 0, 0, 0 }, { 7, "Up", 1, 0, 0, 1 }, { 2, "Bay", 0, 0, 0, 2 } }
W.fireEvent("TAXIMAP_OPENED")
flights()
check(M.flightSigns[1].boot.atlas == "Taxi_Frame_Green" and M.flightSigns[2].boot.atlas == "Taxi_Frame_Gray", "a green boot, a grey one")
check(flights() == "Gomm+,Bay-", "a flight master tells which are known: " .. flights())
local best, at = C_Map.GetBestMapForUnit, C_Map.GetPlayerMapPosition
C_Map.GetBestMapForUnit, C_Map.GetPlayerMapPosition = function() return 1434 end, function() return { GetXY = function() return 0.41, 0.75 end } end
W.fireEvent("UI_INFO_MESSAGE", 1, "Something else")
check(flights() == "Gomm+,Bay-", "other words don't matter")
W.fireEvent("UI_INFO_MESSAGE", 1, ERR_NEWTAXIPATH)
check(flights() == "Gomm+,Bay+", "one discovered: the nearest is known")
local mine = K:GetShared("Flights")[UnitGUID("player")]
local function again() M.DrawFlights() return flights() end
G.nodes[1434][2][1], G.nodes[1434][5] = 22, nil
check(again() == "Gomm+,Bay-", "no marks on the map: they are not believed")
G.nodes[1434][5] = { 9, "Peak", 1, 0.7, 0.7, nil, true }
check(again() == "Gomm+,Bay+,Peak-" and mine.tells == true, "marks on the map: those without are known: " .. flights())
mine[9] = true
check(again() == "Gomm+,Bay-,Peak+" and mine.tells == false, "a mark that is wrong: never believed again: " .. flights())
mine[9], mine.tells, mine.read = nil, nil, nil
G.nodes[1434][5] = nil
again()
M.flightSigns[2].scripts.OnEnter(M.flightSigns[2])
check(tostring(G.tip[3]):find("flight master"), "one known, the flight master not asked: still told what to do: " .. tostring(G.tip[3]))
G.nodes[1434][2][1] = 2
mine[2] = true
again()
C_Map.GetBestMapForUnit, C_Map.GetPlayerMapPosition = best, at
local led
K.LeadTo = function(_, key, name, on, x, y) led = key .. name .. on .. x .. y end
M.flightSigns[2]:Click()
check(led == "flight2Bay14340.40.8", "a click leads there: " .. tostring(led))
K.LeadTo = nil
db.flights = "game"
K:RedrawWindows()
check(flights() == "" and G.pins[1].alpha == 1, "the game's own again")
db.flights = "all"
K:RedrawWindows()
check(flights() == "Gomm+,Bay+", "and back")

-- The place under the mouse.
local function hover(id, x) map.id, G.mouse = id, x and { x, 0.5 } window.scripts.OnUpdate(window, 0.1) return window.place:IsShown() and window.place.name:GetText() .. window.place.levels:GetText() end
G.lands[0.2], G.lands[0.3], G.parts[0.4] = 1434, 1415, { 77 }
G.level = 20
check(hover(1415, 0.2) == "Stranglethorn Vale30–45", "a zone and its levels")
check(hover(947, 0.3) == "Eastern Kingdoms", "without levels only the name")
check(hover(1434, 0.4) == "Area 77", "in a zone its parts")
check(hover(1434, 0.5) == false and hover(1434, nil) == false, "nothing where the game says nothing, or beside the map")
G.mouse, map.id = nil, 1434

-- Moved by its upper edge and by what lies there.
db.map = "cover"
K:RedrawWindows()
local corner = UIParent.GetLeft
UIParent.GetLeft, UIParent.GetTop = function() return 0 end, function() return 1080 end
local unit = K.Style.Scale() * UIParent:GetEffectiveScale()
for i, piece in ipairs({ window.strip, window.crumbs[1], window.size }) do
	local x, y = 300 + i, -200 - i
	piece.scripts.OnDragStart(piece)
	check(window.moving, "held: it moves")
	local before = window.point
	window:ClearAllPoints()
	K:RedrawWindows()
	M.DrawMap()
	check(not window.point or window.point == before, "nothing puts it back meanwhile")
	window.GetLeft = function(self) return x * unit / self:GetEffectiveScale() end
	window.GetTop = function(self) return (1080 * UIParent:GetEffectiveScale() + y * unit) / self:GetEffectiveScale() end
	piece.scripts.OnDragStop(piece)
	check(not window.moving and db.mapX == x and db.mapY == y, "let go: it stays there " .. tostring(db.mapX) .. " " .. tostring(db.mapY))
end
check(window.clampInsets[1] - window.clampInsets[2] < window:GetWidth() and window.clampInsets[4] == window:GetHeight() - 60, "half of it may leave the screen")
window.strip.scripts.OnDragStart(window.strip)
check(hover(1434, 0.4) == false, "no place is named while it is moved")
G.mouse = nil
map.BorderFrame.CloseButton:Click()
check(not window.moving, "closed while held: it is let go")
G.openMap()
G.combat, window.protected = true, true
window.strip.scripts.OnDragStart(window.strip)
check(not window.moving, "if the game guards it in a fight, it stays")
G.combat, window.protected = false, false
UIParent.GetLeft = corner
db.map = "game"
K:RedrawWindows()
check(not window:IsShown() and map:GetScale() == 1 and map.BorderFrame.NineSlice.alpha == 1, "the game's own again")
G.openMap()
check(not window:IsShown() and #G.errors == 0, "and it stays: " .. tostring(G.errors[1]))
G.finish()
