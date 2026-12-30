-- Where a quest leads: the place it is about (or its next step there), how far that is, and in which direction. The one chosen in
-- the quest list, a mark set on the map, or by itself the nearest of the quests in the list. WayArrow.lua shows the direction,
-- WayTrail.lua draws the way. All of it in yards to the north and to the west, as the game counts; in dungeons it tells nothing.
local _, Q = ...
local K = KaelUI

local OFTEN, SAME = 1, 20 -- (seconds between two looks at the quests; nearer than so many yards: the same place)
local BETTER = 0.7 -- (another quest takes over when it is this much nearer)
local HERE, RISE = 12, 35 -- (yards: there; near enough to one's body to come back to life)
local CORPSE = "corpse"
local W = {}
Q.way = W

local corners = {} -- map -> { continent, north, west, how far to the south, how far to the east }
local goal -- { key, quest, name, cont, n, w, step = { n, w, cont } }
local due, quiet, began = 0, nil, nil
local own, past -- a place some other part of the addon leads to, and what was chosen when it began

local function DB() return K:GetDB("Way") end
local function Number(value) return not issecretvalue(value) and type(value) == "number" and value or nil end

-- ---- maps ----------------------------------------------------------------------------------------------------------------------
-- What part of the world a map shows. Nothing for those that are no picture of a place.
function W.Corners(map)
	if corners[map] == nil then
		local cont, top = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(0, 0))
		local _, low = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(1, 1))
		if not (cont and top and low) then return end
		local n, w = top:GetXY()
		local s, e = low:GetXY()
		corners[map] = n ~= s and w ~= e and { cont = cont, n = n, w = w, tall = n - s, wide = w - e } or false
	end
	return corners[map] or nil
end

local function Spot(map, x, y)
	local part = W.Corners(map)
	if part and x and y then return { cont = part.cont, n = part.n - y * part.tall, w = part.w - x * part.wide } end
end
W.Spot = Spot

function W.Me()
	local n, w, _, cont = UnitPosition("player")
	n, w, cont = Number(n), Number(w), Number(cont)
	if n and w and cont then return n, w, cont end
end

local function Far(spot, n, w) return math.sqrt((spot.n - n) ^ 2 + (spot.w - w) ^ 2) end

-- ---- what is wanted ------------------------------------------------------------------------------------------------------------
-- The maps to look on: where one is, where the quest belongs, and what is around the first.
local function Maps(id)
	local list, had = {}, {}
	local function Add(map)
		if map and map > 0 and not had[map] then
			had[map] = true
			list[#list + 1] = map
		end
	end
	local here = C_Map.GetBestMapForUnit("player")
	Add(here)
	Add(GetQuestUiMapID(id))
	for _ = 1, 4 do
		local info = here and here > 0 and C_Map.GetMapInfo(here)
		if not info or info.mapType <= Enum.UIMapType.Continent then break end
		here = info.parentMapID
		Add(here)
	end
	return list
end

local function Quest(id, seen)
	local place
	for _, map in ipairs(Maps(id)) do
		seen[map] = seen[map] or C_QuestLog.GetQuestsOnMap(map) or {}
		for _, own in ipairs(seen[map]) do
			if own.questID == id then place = place or Spot(map, own.x, own.y) end
		end
		if place then break end
	end
	local map, x, y = C_QuestLog.GetNextWaypoint(id)
	local step = map and Spot(map, x, y)
	place = place or step
	if not place then return end
	if step and step.cont == place.cont and Far(step, place.n, place.w) < SAME then step = nil end
	return { key = "quest" .. id, quest = id, name = C_QuestLog.GetTitleForQuestID(id) or "", cont = place.cont, n = place.n, w = place.w, step = step }
end

local named -- the last place another addon marked, and what it calls it
function K:NameMark(map, x, y, name) named = name and { map = map, x = x, y = y, name = name } or nil end

local function Mark()
	local point = C_Map.HasUserWaypoint() and C_Map.GetUserWaypoint()
	local spot = point and Spot(point.uiMapID, point.position.x, point.position.y) -- (this position comes from the game without GetXY)
	if not spot then return end
	local x, y = point.position.x, point.position.y
	local known = named and named.map == point.uiMapID and math.abs(named.x - x) < 0.001 and math.abs(named.y - y) < 0.001
	spot.key, spot.name = ("mark %d %d"):format(spot.n, spot.w), known and named.name or K.L["Your mark"]
	return spot
end

-- A ghost's way back to its body. The game tells it on some maps only and stops with an error on others, so each is asked by itself; else
-- the way into the dungeon counts, or what we noted when the player died (Noted, below).
local function Ghost()
	if not DB().corpse then return false end
	local ghost = UnitIsGhost("player")
	return not issecretvalue(ghost) and ghost == true
end
-- { n, w, cont = where one died outside; inside = the dungeon one was in last; door = the last place before it; told = what the game said }
local function Death()
	local all, guid = K:GetShared("Deaths"), UnitGUID("player")
	if type(all[guid]) ~= "table" then all[guid] = {} end
	return all[guid]
end

-- The ways into the dungeons: { continent, north, west }, by the dungeon's number. The old ones from the game's own table of maps, the new ones
-- from what players write; several where there are several.
local DOORS = {
	[33] = { { 0, -231, 1572 } }, -- Shadowfang Keep
	[34] = { { 0, -8762, 848 } }, -- Stormwind Stockade
	[36] = { { 0, -11208, 1681 } }, -- Deadmines
	[43] = { { 1, -751, -2209 } }, -- Wailing Caverns
	[47] = { { 1, -4459, -1660 } }, -- Razorfen Kraul
	[48] = { { 1, 4249, 748 } }, -- Blackfathom Deeps
	[70] = { { 0, -6060, -2955 } }, -- Uldaman
	[90] = { { 0, -5163, 932 } }, -- Gnomeregan
	[109] = { { 0, -10170, -3996 } }, -- Sunken Temple
	[129] = { { 1, -4663, -2536 } }, -- Razorfen Downs
	[189] = { { 0, 2892, -811 } }, -- Scarlet Monastery
	[209] = { { 1, -6791, -2891 } }, -- Zul'Farrak
	[229] = { { 0, -7523, -1233 } }, -- Blackrock Spire
	[230] = { { 0, -7178, -929 } }, -- Blackrock Depths
	[249] = { { 1, -4753, -3752 } }, -- Onyxia's Lair
	[289] = { { 0, 1275, -2553 } }, -- Scholomance
	[309] = { { 0, -11916, -1225 } }, -- Zul'Gurub
	[329] = { { 0, 3392, -3378 } }, -- Stratholme
	[349] = { { 1, -1433, 2925 } }, -- Maraudon
	[389] = { { 1, 1817, -4423 } }, -- Ragefire Chasm
	[409] = { { 0, -7511, -1037 } }, -- Molten Core
	[429] = { { 1, -3908, 1130 } }, -- Dire Maul
	[469] = { { 0, -7663, -1219 } }, -- Blackwing Lair
	[509] = { { 1, -8114, 1526 } }, -- Ruins of Ahn'Qiraj
	[531] = { { 1, -8112, 1527 } }, -- Ahn'Qiraj Temple
	[2959] = { { 0, 387, 537 } }, -- City of Dalaran
	[2970] = { { 0, -12356, 855 } }, -- The Drowned City
	[2974] = { { 1, 4212, -5239 } }, -- Blackmaw Hold
	[2994] = { { 1, -2558, -4912 } }, -- Alcaz Prison
	[3001] = { { 1, -6117, -1246 } }, -- The Shaper's Terrace
	[3039] = { { 0, -7679, -3710 } }, -- Krol'dok Stronghold
	[3052] = { { 1, 6301, -3852 }, { 1, 4858, -3315 } }, -- The Barrow Deeps
}
local AWAY = 800 -- (yards: noted so far from every known way in, it is where one was called from)

-- The way in of that dungeon: where one went in, else the nearest known. Without a dungeon: the nearest of all.
local function Door(inside, door)
	local n, w, cont = W.Me()
	local best, near, beside
	local function Try(list)
		for _, at in ipairs(list) do
			local spot = { cont = at[1], n = at[2], w = at[3] }
			local far = n and spot.cont == cont and Far(spot, n, w) or math.huge
			if not best or far < near then best, near = spot, far end
			if door and door.cont == spot.cont and Far(spot, door.n, door.w) < AWAY then beside = true end
		end
	end
	if inside then
		Try(DOORS[inside] or {})
		if door and (beside or not best) then best = { cont = door.cont, n = door.n, w = door.w } end
		return best
	end
	for _, list in pairs(DOORS) do Try(list) end
	return best and near < math.huge and best or nil
end

local function Told(map)
	local place = C_DeathInfo.GetCorpseMapPosition(map)
	if not place then return end
	local x, y = place:GetXY()
	x, y = Number(x), Number(y)
	if x and y and (x > 0 or y > 0) and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return Spot(map, x, y) end
end
local function Corpse()
	local map, death, spot = C_Map.GetBestMapForUnit("player"), Death(), nil
	death.told = "nothing"
	for _ = 1, 6 do
		local info = map and map > 0 and C_Map.GetMapInfo(map)
		if not info or info.mapType < Enum.UIMapType.Continent then break end
		local fine, found = pcall(Told, map)
		if not fine then death.told = "error on " .. map end
		if fine and found then
			death.told, spot = "map " .. map, found
			break
		end
		map = info.parentMapID
	end
	local name = K.L["Your corpse"]
	if not spot and death.inside then spot = Door(death.inside, death.door) end
	if not spot and death.n then spot = { n = death.n, w = death.w, cont = death.cont } end
	if not spot then spot, name = Door(), K.L["The nearest dungeon"] end
	if spot then spot.key, spot.name = CORPSE, name end
	return spot
end
-- Where one is, now and then: in a dungeon which one, else the place, should the next step lead into one. While the world loads a ghost can seem
-- alive, so outside it counts only the second time.
local alive = 0
local function Note()
	local death = Death()
	if IsInInstance() then
		alive, death.inside = 0, select(8, GetInstanceInfo())
		return
	end
	local dead = UnitIsDeadOrGhost("player")
	alive = not issecretvalue(dead) and not dead and alive + 1 or 0
	local n, w, cont = W.Me()
	if alive < 2 or not n then return end
	death.inside, death.door = nil, { n = n, w = w, cont = cont }
end
W.Note = Note
local function Noted(event)
	local death = Death()
	if event == "PLAYER_LEAVING_WORLD" then
		if alive > 0 then Note() end
	elseif event == "PLAYER_DEAD" then
		death.n, death.w, death.cont, alive = nil, nil, nil, 0
		if IsInInstance() then Note() else
			death.inside = nil
			death.n, death.w, death.cont = W.Me()
		end
	elseif event == "PLAYER_UNGHOST" then death.n, death.w, death.cont = nil, nil, nil end
end

-- Where to go first, and how far the whole way is.
local function Measure(it, n, w, cont)
	it.next = it.step and it.step.cont == cont and it.step or it.cont == cont and it or nil
	if not it.next then
		it.far, it.whole = nil, nil
		return
	end
	it.far = Far(it.next, n, w)
	it.whole = it.far
	if it.next ~= it and it.cont == cont then it.whole = it.far + Far(it.next, it.n, it.w) end
end

-- The quests of the list on the screen, the nearest first; those on another continent are left out.
local function Watched(seen, n, w, cont)
	local list = {}
	for i = 1, C_QuestLog.GetNumQuestWatches() do
		local id = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
		local it = id and Quest(id, seen)
		if it then
			Measure(it, n, w, cont)
			if it.far then list[#list + 1] = it end
		end
	end
	table.sort(list, function(a, b) return a.whole < b.whole end)
	return list
end

-- What the player has chosen in the quest list or on the map.
local function Chosen()
	if C_SuperTrack.IsSuperTrackingUserWaypoint() then return "mark" end
	local id = C_SuperTrack.GetSuperTrackedQuestID()
	return id and id > 0 and id or nil
end
-- The addon's own place, until the player chooses something else.
local function Own()
	local now = Chosen()
	if own and now and now ~= past then own = nil end
	past = now
	return own
end

local function Choose()
	local n, w, cont = W.Me()
	if not n then return end
	local body = Ghost() and Corpse()
	if body then return body end
	if Own() then return own end
	if not DB().on then return end
	local seen = {}
	local id = C_SuperTrack.GetSuperTrackedQuestID()
	if C_SuperTrack.IsSuperTrackingUserWaypoint() then return Mark() end
	if id and id > 0 then return Quest(id, seen) end
	if not DB().nearest then return end
	local list = Watched(seen, n, w, cont)
	local best = list[1]
	for _, it in ipairs(list) do
		if goal and it.key == goal.key and best.whole > it.whole * BETTER then return it end
	end
	return best
end

function W.Look()
	due = OFTEN
	local was = goal
	goal = W.demo or Choose()
	if quiet and (not goal or goal.key ~= quiet) then quiet = nil end
	if goal and was and was.key == goal.key then goal.pace, goal.last, goal.at = was.pace, was.last, was.at end
	if goal and goal.key == quiet then goal = nil end
end

-- ---- on the way ----------------------------------------------------------------------------------------------------------------
-- How fast one comes nearer, evened out over a few seconds.
local function Pace(it, now)
	if not it.at or now - it.at > 3 then
		it.at, it.last = now, it.whole
	elseif now - it.at >= 0.5 then
		local pace = (it.last - it.whole) / (now - it.at)
		it.pace = it.pace and it.pace + (pace - it.pace) * 0.35 or pace
		it.at, it.last = now, it.whole
	end
end

-- goal, its direction (counted from north, against the clock), where one looks (the same way).
function W.Now(elapsed)
	due = due - elapsed
	if due <= 0 then K.Safe(W.Look) end
	if not goal then return end
	local n, w, cont, face
	if W.demo then n, w, cont, face = W.DemoStep(elapsed) else
		n, w, cont = W.Me()
		face = Number(GetPlayerFacing())
	end
	if not n or not face then return end
	Measure(goal, n, w, cont)
	if not goal.far then return end
	goal.here = goal.next == goal and (goal.far < (goal.key == CORPSE and RISE or HERE) or goal.quest and not W.demo and C_Minimap.IsInsideQuestBlob(goal.quest))
	local toN, toW = goal.next.n, goal.next.w
	goal.points = nil
	local points, first, an, aw, whole = W.Route(goal, n, w, cont)
	if points then
		goal.points, goal.first, toN, toW = points, first, an, aw
		goal.whole = goal.whole - goal.far + whole
	end
	Pace(goal, GetTime())
	return goal, math.atan2(toW - w, toN - n), face, n, w
end

-- One quest further in the list, by nearness.
function W.Next()
	local n, w, cont = W.Me()
	if goal and goal.key == CORPSE then return end
	if own then return W.Own() end
	if not n or W.demo then return end
	local list = Watched({}, n, w, cont)
	if #list == 0 then return end
	local at = 0
	for i, it in ipairs(list) do if goal and it.key == goal.key then at = i end end
	C_SuperTrack.SetSuperTrackedQuestID(list[at % #list + 1].quest)
	W.Decide()
end
-- No arrow for this one any more; the next choice brings it back.
function W.Quiet()
	if own and not (goal and goal.key == CORPSE) then return W.Own() end
	quiet = goal and goal.key
	W.Decide()
end
-- Leads to a place of the addon's own: { key, name, cont, n, w }, also when the arrow is off for quests; without it, no longer there.
-- key: only if it is still that one.
function W.Own(it, key)
	if key and not (own and own.key == key) then return end
	own, past, quiet = it, Chosen(), nil
	W.Decide()
end
-- For the other parts: to a place on a map, or no longer there if it already leads to it.
function K:LeadTo(key, name, map, x, y)
	if not W.ready then return end
	if W.Leads(key) then return W.Own(nil, key) end
	local spot = Spot(map, x, y)
	if spot then W.Own({ key = key, name = name, cont = spot.cont, n = spot.n, w = spot.w }) end
end
function W.Leads(key) return Own() ~= nil and own.key == key end

local function Fighting() return DB().when == "calm" and UnitAffectingCombat("player") end

function W.Decide()
	if not W.ready then return end
	local ghost = Ghost()
	if quiet == CORPSE and not ghost then quiet = nil end
	local on = W.demo ~= nil or (ghost or DB().on or Own() ~= nil) and (ghost or not Fighting()) and not IsInInstance()
	if on then W.Look() else goal = nil end
	W.runner:SetShown(on)
	if not on or not goal then W.Clear() end
end
function W.Clear()
	W.HideArrow()
	W.HideTrails()
end

-- A walk past a place nobody knows, to see it in the settings.
function W.DemoStep()
	local t = GetTime() - began
	local turn = math.sin(t * 0.5) * 1.9 + math.sin(t * 0.23) * 1.1
	return math.max(-420 + t * 9, -420) % 420 - 420, 60, 0, turn
end

local EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "SUPER_TRACKING_CHANGED", "QUEST_POI_UPDATE", "QUEST_WATCH_LIST_CHANGED", "WAYPOINT_UPDATE",
	"USER_WAYPOINT_UPDATED", "QUEST_REMOVED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_LEAVING_WORLD" }
local DEATHS = { PLAYER_DEAD = true, PLAYER_ALIVE = true, PLAYER_UNGHOST = true, PLAYER_LEAVING_WORLD = true }

K:RegisterModule("Way", {
	defaults = { on = true, look = "solid", color = "gold", size = 1, when = "always", nearest = true, corpse = true, name = true, time = true, mini = "beads", map = "beads", walk = true },
	OnEnable = function()
		W.CreateArrow()
		local waiting = false
		W.runner = CreateFrame("Frame")
		W.runner:SetScript("OnUpdate", function(_, elapsed)
			local it, course, face, n, w = W.Now(elapsed)
			if not it then return W.Clear() end
			W.DrawArrow(it, course - face, face, elapsed)
			W.DrawTrails(it, face, n, w)
		end)
		local watch = CreateFrame("Frame")
		for _, event in ipairs(EVENTS) do watch:RegisterEvent(event) end
		watch:SetScript("OnEvent", function(_, event)
			if event == "SUPER_TRACKING_CHANGED" then quiet = nil end
			if DEATHS[event] then
				K.Safe(Noted, event)
				C_Timer.After(1.5, function() K.Safe(W.Decide) end) -- (one is a ghost a little later than the game says)
			end
			if waiting then return end
			waiting = true
			C_Timer.After(0.1, function()
				waiting = false
				K.Safe(W.Decide)
			end)
		end)
		C_Timer.NewTicker(3, function() K.Safe(Note) end)
		W.ready = true
		W.Decide()
	end,
	OnStyle = function() K:RedrawWay() end,
})

function K:RedrawWay()
	if not W.ready then return end
	K:NudgePosition("way", 0, 0)
	W.PaintArrow()
	W.ForgetRoute()
	W.HideTrails()
	W.Decide()
end
function K:ShowWayExample()
	if W.demo then W.demo = nil else
		began = GetTime()
		W.demo = { key = "demo", name = K.L["An example"], cont = 0, n = 0, w = 0 }
	end
	W.Decide()
end
