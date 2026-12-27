-- In dungeons and raids the quest list shows only what belongs there. The others stop being watched and are watched again outside;
-- the game itself lays out its list, so nothing of it is touched.
local _, M = ...
local K = KaelUI

local current -- the instance the list is set for
local busy = false -- (our own changes)

-- parked: the quests taken off the list, for each character (kept, should one log out inside). known: [instance][quest], learned from progress made there.
local function Parked()
	local shared, guid = K:GetShared("Quests"), UnitGUID("player")
	shared.parked = shared.parked or {}
	shared.parked[guid] = shared.parked[guid] or {}
	return shared.parked[guid]
end
local function Known(instance)
	local shared = K:GetShared("Quests")
	shared.known = shared.known or {}
	shared.known[instance] = shared.known[instance] or {}
	return shared.known[instance]
end

local function Instance()
	local name, kind, _, _, _, _, _, id = GetInstanceInfo()
	if kind == "party" or kind == "raid" then return id, name end
end

local function Plain(name) return name and name:lower():gsub("^the ", "") or "" end

-- What the place is called: the instance, its map, the zone.
local function Names(instance)
	local names, map = {}, C_Map.GetBestMapForUnit("player")
	local info = map and C_Map.GetMapInfo(map)
	for _, name in ipairs({ instance or "", info and info.name or "", GetRealZoneText() or "" }) do
		if #Plain(name) > 3 then names[#names + 1] = Plain(name) end
	end
	return names, map
end

local function Heading(index)
	for i = index - 1, 1, -1 do
		local info = C_QuestLog.GetInfo(i)
		if info and info.isHeader then return info.title end
	end
end

-- The quest log's heading is the place, the quest's words name it, the game marks it on the place's map, or it went on there once.
local function Belongs(quest, id, names, onMap)
	if Known(id)[quest] or onMap[quest] then return true end
	local index = C_QuestLog.GetLogIndexForQuestID(quest)
	if not index then return true end -- (not known: leave it alone)
	local heading = Plain(Heading(index))
	local words, goals = GetQuestLogQuestText(index)
	local text = ((words or "") .. " " .. (goals or "")):lower()
	for _, name in ipairs(names) do
		if #heading > 3 and (heading:find(name, 1, true) or name:find(heading, 1, true)) or text:find(name, 1, true) then return true end
	end
	return false
end

local function Restore()
	local parked = Parked()
	for quest in pairs(parked) do
		if C_QuestLog.GetLogIndexForQuestID(quest) then C_QuestLog.AddQuestWatch(quest) end
		parked[quest] = nil
	end
end

local function Park(id, instance)
	local names, map = Names(instance)
	local onMap, watched = {}, {}
	for _, own in ipairs(map and C_QuestLog.GetQuestsOnMap(map) or {}) do onMap[own.questID] = true end
	for i = 1, C_QuestLog.GetNumQuestWatches() do watched[i] = C_QuestLog.GetQuestIDForQuestWatchIndex(i) end
	for _, quest in pairs(watched) do
		if not Belongs(quest, id, names, onMap) then
			Parked()[quest] = true
			C_QuestLog.RemoveQuestWatch(quest)
		end
	end
end

function M.SortQuests()
	K:AfterCombat(function() K.Safe(function() -- (the list holds quest items)
		local id, name = Instance()
		if not K:GetDB("Map").ownQuests then id = nil end
		if id == current and (id or not next(Parked())) then return end
		if C_QuestLog.GetNumQuestLogEntries() == 0 then return end -- (not there yet)
		busy = true
		Restore()
		if id then Park(id, name) end
		busy, current = false, id
	end) end)
end
function K:RedrawQuestList() M.SortQuests() end

function M.CreateDungeon()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "QUEST_LOG_UPDATE", "QUEST_WATCH_UPDATE" }) do watch:RegisterEvent(event) end
	local waiting = false
	watch:SetScript("OnEvent", function(_, event, quest)
		if event == "QUEST_WATCH_UPDATE" then -- (progress: if it was made in here, it belongs here)
			local id = Instance()
			if not id or not quest then return end
			Known(id)[quest] = true
			if Parked()[quest] then
				Parked()[quest] = nil
				K:AfterCombat(function() C_QuestLog.AddQuestWatch(quest) end)
			end
			return
		end
		if waiting or busy or event == "QUEST_LOG_UPDATE" and Instance() == current and (current or not next(Parked())) then return end
		waiting = true
		C_Timer.After(1, function() -- (the place's name and map come a little later)
			waiting = false
			M.SortQuests()
		end)
	end)
end
