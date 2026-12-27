-- The game's map with its quest log. (character.lua brings it along; after bags.lua, loot.lua, talk.lua.)
return function(G)
	local W = G.W
	local function note(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	local function Frame(parent) return W.CreateFrame("Frame", nil, parent) end
	local map = W.CreateFrame("Frame", "WorldMapFrame", UIParent)
	WorldMapFrame = map
	map:Hide()
	map:SetSize(1035, 534)
	map.fields = {} -- (what only the game may write)
	local picture = Frame(map)
	map.ScrollContainer = picture
	picture:SetSize(697, 465)
	function picture:GetSize() return self:GetWidth(), self:GetHeight() end
	function picture:GetLeft() return nil end
	picture.Child = Frame(picture)
	picture.Child:SetSize(1002, 668)
	function map:GetLeft() return nil end
	function map:IsProtected() return false end
	function map:IsClampedToScreen() return true end
	map.id = 1434
	function map:GetMapID() return self.id end
	function map:OnMapChanged() end
	map.BorderFrame = Frame(map)
	for _, key in ipairs({ "NineSlice", "PortraitContainer", "TitleContainer", "Tutorial", "MaximizeMinimizeFrame" }) do map.BorderFrame[key] = Frame(map.BorderFrame) end
	map.BorderFrame.Bg = map:CreateTexture()
	map.BorderFrame.TopTileStreaks = map.BorderFrame:CreateTexture()
	map.BorderFrame.InsetBorderTop = map.BorderFrame:CreateTexture()
	local close = W.CreateFrame("Button", nil, map.BorderFrame)
	map.BorderFrame.CloseButton = close
	for _, name in ipairs({ "Normal", "Pushed", "Highlight", "Disabled" }) do
		local texture = close:CreateTexture()
		close["Get" .. name .. "Texture"] = function() return texture end
	end
	close:SetScript("OnClick", function() map:Hide() end)
	for _, key in ipairs({ "BlackoutFrame", "NavBar", "SidePanelToggle", "WorldMapTrackingOptionsButton" }) do map[key] = Frame(map) end
	map.WorldMapTrackingOptionsButton.Icon = map.WorldMapTrackingOptionsButton:CreateTexture()
	local bright = map.WorldMapTrackingOptionsButton:CreateTexture()
	map.WorldMapTrackingOptionsButton.GetHighlightTexture = function() return bright end
	-- Flight points: G.nodes[map] = { { id, name, faction, x, y, state } }; the game's pins for them.
	Enum.FlightPathFaction, Enum.FlightPathState = { Neutral = 0, Horde = 1, Alliance = 2 }, { Current = 0, Reachable = 1, Unreachable = 2 }
	ERR_NEWTAXIPATH = "New flight path discovered!"
	G.nodes, G.pins = {}, { Frame(picture.Child) }
	function map:EnumeratePinsByTemplate(name) assert(name == "FlightPointPinTemplate") return pairs({ [G.pins[1]] = true }) end
	local function nodes(id)
		local list = {}
		for i, n in ipairs(G.nodes[id] or {}) do list[i] = { nodeID = n[1], name = n[2], faction = n[3], position = { GetXY = function() return n[4], n[5] end }, state = n[6], isUndiscovered = n[7] or false } end
		return list
	end
	C_TaxiMap = C_TaxiMap or { GetAllTaxiNodes = nodes }
	C_TaxiMap.GetTaxiNodesForMap = nodes
	GetTaxiMapID = GetTaxiMapID or function() return 1414 end
	QuestMapFrame = Frame(map)
	map.QuestLog = QuestMapFrame
	function QuestMapFrame_ShowQuestDetails() end
	-- The game opens it: always at a place of its own.
	function G.openMap()
		map:SetFrameStrata("MEDIUM")
		map:Show()
		map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
		G.tick(0.1)
	end

	Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4 }
	local maps = { [946] = { "Cosmic", 0, 0 }, [947] = { "Azeroth", 1, 946 }, [1415] = { "Eastern Kingdoms", 2, 947 }, [1414] = { "Kalimdor", 2, 947 }, [1434] = { "Stranglethorn Vale", 3, 1415 }, [1455] = { "Hidden", 3, 1414 }, [1439] = { "Darkshore", 3, 1414 }, [1440] = { "Ashenvale", 3, 1414 } }
	C_Map = C_Map or {}
	C_Map.GetMapInfo = function(id) local m = maps[id] return m and { name = m[1], mapType = m[2], parentMapID = m[3], mapID = id } end
	C_Map.GetMapChildrenInfo = function(id)
		local list = {}
		for child, m in pairs(maps) do if m[3] == id then list[#list + 1] = { name = m[1], mapID = child, mapType = m[2] } end end
		return list
	end
	C_Map.IsMapValidForNavBarDropdown = function(id) return id ~= 1455 end
	C_Map.OpenWorldMap = function(id)
		assert(not InCombatLockdown(), "blocked")
		note("open map", id)
		map.id = id
		map:OnMapChanged()
	end
	-- The mouse on the map: G.mouse = { x, y } or nil; what lies there: G.lands[x] = the map, G.parts[x] = the areas.
	G.lands, G.parts = {}, {}
	function map:IsCanvasMouseFocusOrPinFocus() return G.mouse ~= nil end
	function map:GetNormalizedCursorPosition() return G.mouse[1], G.mouse[2] end
	C_Map.GetMapInfoAtPosition = function(id, x, y) assert(id == map.id and x and y) local at = G.lands[x] or id return C_Map.GetMapInfo(at) end
	C_Map.GetMapLevels = function(id) if id == 1434 then return 30, 45, 0, 0 end return 0, 0, 0, 0 end
	C_Map.GetAreaInfo = function(id) return "Area " .. id end
	CreateVector2D = CreateVector2D or function(x, y) return { x = x, y = y, GetXY = function() return x, y end } end
	C_MapExplorationInfo = C_MapExplorationInfo or {}
	C_MapExplorationInfo.GetExploredAreaIDsAtPosition = function(id, at) assert(id == map.id and at.x) return G.parts[at.x] end
	C_SuperTrack = C_SuperTrack or {}
	C_SuperTrack.SetSuperTrackedQuestID = function(id) note("point", id) end

	-- { title, header } or { title, id, level, difficulty, goals, ready, watched, map }
	local function goal(text, done) return { text = text, finished = done == true } end
	G.log = {
		{ "Ashenvale", header = true },
		{ "The Ancient Statuette", 101, 24, 1, { goal("Ancient Statuette: 0/1") }, false, true, 1440 },
		{ "Forsaken Diseases", 102, 27, 2, { goal("Bottle: 1/1", true) }, true, false, 1440 },
		{ "Stranglethorn Vale", header = true },
		{ "Hunting in Stranglethorn", 103, 32, 3, { goal("Panther: 5/5", true), goal("Tiger: 7/10") }, false, true, 1434 },
		{ "The Vile Reef", 104, 37, 4, { goal("Tablet Shard: 0/1") }, false, false, 1434 },
	}
	local function find(id) for i, q in ipairs(G.log) do if q[2] == id then return q, i end end end
	local function seen() local all, folded = {}, false for _, q in ipairs(G.log) do if q.header then folded = q.folded all[#all + 1] = q elseif not folded then all[#all + 1] = q end end return all end
	local selected, abandon = 0, 0
	local log = {
		GetNumQuestLogEntries = function() local n = 0 for _, q in ipairs(G.log) do if not q.header then n = n + 1 end end return #seen(), n end,
		GetInfo = function(i)
			local q = seen()[i]
			if not q then return end
			if q.header then return { title = q[1], isHeader = true, isCollapsed = q.folded == true, questLogIndex = i } end
			return { title = q[1], questID = q[2], level = q[3], suggestedGroup = q.group or 0, questLogIndex = i, isHeader = false, isCollapsed = false, isTask = false, isBounty = false, isHidden = false }
		end,
		GetLogIndexForQuestID = function(id) for i, q in ipairs(seen()) do if q[2] == id then return i end end end,
		GetQuestObjectives = function(id) return find(id)[5] end,
		ReadyForTurnIn = function(id) return find(id)[6] end,
		IsComplete = function(id) return find(id)[6] end,
		GetQuestWatchType = function(id) if find(id)[7] then return 1 end end,
		GetNumQuestWatches = function() local n = 0 for _, q in ipairs(G.log) do if q[7] then n = n + 1 end end return n end,
		AddQuestWatch = function(id) find(id)[7] = true end,
		RemoveQuestWatch = function(id) find(id)[7] = false end,
		GetMaxNumQuestsCanAccept = function() return 25 end,
		GetSelectedQuest = function() return selected end,
		SetSelectedQuest = function(id) selected = id end,
		SetAbandonQuest = function() abandon = selected end,
		GetAbandonQuest = function() return abandon end,
		GetAbandonQuestItems = function() return find(abandon).items or {} end,
		CanAbandonQuest = function() return true end,
		IsPushableQuest = function() return true end,
		RequestLoadQuestByID = function() end,
		GetQuestRewardCurrencies = function() return {} end,
		AbandonQuest = function()
			local _, i = find(abandon)
			note("abandon", abandon)
			table.remove(G.log, i)
			W.fireEvent("QUEST_REMOVED", abandon, false)
		end,
	}
	C_QuestLog = C_QuestLog or {}
	for key, value in pairs(log) do C_QuestLog[key] = value end
	C_PlayerInfo = C_PlayerInfo or {}
	C_PlayerInfo.GetContentDifficultyQuestForPlayer = function(id) return find(id)[4] end
	Constants = Constants or {}
	Constants.QuestWatchConsts = { MAX_QUEST_WATCHES = 25 }
	OBJECTIVES_WATCH_TOO_MANY = "too many"
	UIErrorsFrame = UIErrorsFrame or Frame(UIParent)
	function UIErrorsFrame:AddMessage(text) note(text) end
	function ExpandQuestHeader(i) seen()[i].folded = false end
	function CollapseQuestHeader(i) seen()[i].folded = true end
	function GetQuestUiMapID(id) return find(id)[8] end
	function GetQuestLogQuestText(i) local q = seen()[i] return q.story or "Long ago.", q.goal or "Go there and come back." end
	function QuestLogPushQuest(i) note("share", seen()[i][2]) end
	IsInGroup = IsInGroup or function() return G.group == true end
	G.gifts = { choice = { { "Hunting Bow", 11, 1, 2 }, { "Leather Boots", 12, 1, 2 } }, reward = { { "Potion", 13, 5, 1 } } }
	function GetNumQuestLogChoices() return #G.gifts.choice end
	function GetNumQuestLogRewards() return #G.gifts.reward end
	local function gift(kind) return function(i, id) assert(id == selected, "another quest is chosen") local g = G.gifts[kind][i] return g[1], g[2], g[3], g[4], true end end
	GetQuestLogChoiceInfo, GetQuestLogRewardInfo = gift("choice"), gift("reward")
	function GetQuestLogRewardMoney() return 3500 end
	function GetQuestLogRewardXP() return 2450 end
	function GetQuestLogRewardHonor() return 0 end
	function GetQuestLogItemLink(kind, i) return "[" .. kind .. i .. "]" end
	function GameTooltip:SetQuestLogItem(kind, i, id) self.gift = kind .. i .. " " .. id end
end
