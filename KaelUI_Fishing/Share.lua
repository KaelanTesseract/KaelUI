-- Sharing the spots with guild and group, for those who switched it on: nothing is sent or taken before. What goes out is map, place, fish and
-- counts under a mark drawn by lot; no name is written into it or saved. Always the whole count of a spot, never "one more": telling it twice
-- changes nothing.
-- Messages: "1;H;mark" (hello, who has something?) and "1;S;mark;map;key;seen;id:count,id:count".
local _, F = ...
local K = KaelUI

local PREFIX, VERSION = "KaelUIFish", "1"
local EVERY = 2 -- seconds between two messages (the game allows about one a second)
local LONGEST = 250
local AGAIN = 1800 -- (all of it goes to the same people at most this often)
local MOST = { people = 100, maps = 60, spots = 80, seen = 5000, tell = 200 }

local queue, queued = {}, {} -- what is still to be told: { way, map, key } or { way, hello = true }
local told = {} -- way -> when all of it was told last
local marks = {} -- sender -> the one mark we take from them (not saved)
local ticker, ear, grouped

local function Mark()
	local own = K:GetShared("FishShare")
	if not own.mark then own.mark = ("%04x%04x"):format(math.random(0, 65535), math.random(0, 65535)) end
	return own.mark
end

local function GroupWay()
	if not IsInGroup(LE_PARTY_CATEGORY_HOME) then return end
	return IsInRaid(LE_PARTY_CATEGORY_HOME) and "RAID" or "PARTY"
end
local function Open(way)
	if way == "GUILD" then return IsInGuild() end
	return GroupWay() ~= nil
end

local function Quiet() -- (no word in a fight, in a dungeon or while the game keeps addons from talking)
	return InCombatLockdown() or IsInInstance() or C_ChatInfo.InChatMessagingLockdown()
end

-- ---- telling --------------------------------------------------------------------------------------------------------------------
local function Text(one)
	if one.hello then return table.concat({ VERSION, "H", Mark() }, ";") end
	local spots = F.OwnSpots()[one.map]
	local spot = spots and spots[one.key]
	if not spot then return end
	local text = table.concat({ VERSION, "S", Mark(), one.map, one.key, math.min(spot.seen, MOST.seen), "" }, ";")
	local ids = {}
	for id in pairs(spot.items) do ids[#ids + 1] = id end
	table.sort(ids, function(a, b)
		if spot.items[a] ~= spot.items[b] then return spot.items[a] > spot.items[b] end
		return a < b
	end)
	for i, id in ipairs(ids) do
		local more = (i > 1 and "," or "") .. id .. ":" .. math.min(spot.items[id], MOST.seen)
		if #text + #more > LONGEST then break end
		text = text .. more
	end
	return text
end

local function Next()
	local one = queue[1]
	if not one then
		if ticker then ticker:Cancel() end
		ticker = nil
		return
	end
	if Quiet() then return end
	local result
	local text = Open(one.way) and Text(one)
	if text then result = C_ChatInfo.SendAddonMessage(PREFIX, text, one.way == "GUILD" and "GUILD" or GroupWay()) end
	local R = Enum.SendAddonMessageResult
	if result == R.AddonMessageThrottle or result == R.ChannelThrottle or result == R.AddOnMessageLockdown then return end -- (later)
	table.remove(queue, 1)
	queued[one.id] = nil
end

local function Put(one)
	one.id = one.way .. (one.hello and "H" or one.map .. ":" .. one.key)
	if queued[one.id] then return end
	queued[one.id] = true
	queue[#queue + 1] = one
	ticker = ticker or C_Timer.NewTicker(EVERY, function() K.Safe(Next) end)
end

-- All of our own, the spots with the most catches first.
local function TellAll(way)
	if not F.sharing or told[way] and GetTime() - told[way] < AGAIN then return end
	told[way] = GetTime()
	local list = {}
	for map, spots in pairs(F.OwnSpots()) do
		for key, spot in pairs(spots) do list[#list + 1] = { way = way, map = map, key = key, seen = spot.seen } end
	end
	table.sort(list, function(a, b)
		if a.seen ~= b.seen then return a.seen > b.seen end
		if a.map ~= b.map then return a.map < b.map end
		return a.key < b.key
	end)
	for i = 1, math.min(#list, MOST.tell) do Put(list[i]) end
end

local function Greet(way)
	if not Open(way) then return end
	Put({ way = way, hello = true })
	TellAll(way)
end

-- Something was caught: told after a while, so ten catches are one message.
local waits = {}
function F.TellSpot(map, key)
	if not F.sharing or waits[map .. ":" .. key] then return end
	waits[map .. ":" .. key] = true
	C_Timer.After(30, function()
		waits[map .. ":" .. key] = nil
		if not F.sharing then return end
		for _, way in ipairs({ "GUILD", "GROUP" }) do if Open(way) then Put({ way = way, map = map, key = key }) end end
	end)
end

-- ---- hearing --------------------------------------------------------------------------------------------------------------------
local function Whole(text, least, most)
	local n = text and text:find("^%d+$") and #text <= 9 and tonumber(text)
	return n and n >= least and n <= most and n or nil
end

local function Count(list)
	local n = 0
	for _ in pairs(list) do n = n + 1 end
	return n
end

local function Room(others, mark)
	if others[mark] then return others[mark] end
	if Count(others) >= MOST.people then -- (whoever told nothing for longest goes)
		local oldest
		for old, one in pairs(others) do if not oldest or one.last < others[oldest].last then oldest = old end end
		others[oldest] = nil
	end
	others[mark] = { last = 0, maps = {} }
	return others[mark]
end

-- Takes a spot only when every part of it can be true.
local function Take(mark, map, key, seen, list)
	map, key, seen = Whole(map, 1, 99999), Whole(key, 1, 1001 * 1000 + 1000), Whole(seen, 1, MOST.seen)
	if not map or not key or not seen or not list or list == "" then return end
	local info = C_Map.GetMapInfo(map)
	if not F.zones[map] and not (info and info.mapType == Enum.UIMapType.Zone) then return end
	local x, y = F.SpotPlace(key)
	if x <= 0 or x >= 1 or y <= 0 or y >= 1 then return end
	local items = {}
	for part in list:gmatch("[^,]+") do
		local id, count = part:match("^(%d+):(%d+)$")
		id, count = Whole(id, 1, 9999999), Whole(count, 1, seen)
		if not id or not count or not C_Item.GetItemInfoInstant(id) then return end
		items[id] = count
	end
	local other = Room(F.OthersSpots(), mark)
	if not other.maps[map] and Count(other.maps) >= MOST.maps then return end
	local spots = other.maps[map] or {}
	if not spots[key] and Count(spots) >= MOST.spots then return end
	other.maps[map] = spots
	other.last = time()
	if spots[key] and spots[key].seen >= seen then return end
	spots[key] = { seen = seen, items = items }
	F.SpotsChanged()
end

local function Hear(prefix, text, way, sender)
	if not F.sharing or issecretvalue(prefix) or prefix ~= PREFIX or issecretvalue(text) or issecretvalue(sender) then return end
	if way ~= "GUILD" and way ~= "PARTY" and way ~= "RAID" then return end
	local version, kind, mark, map, key, seen, list = strsplit(";", text)
	if version ~= VERSION or not mark or not mark:find("^%x%x%x%x%x%x%x%x$") or mark == Mark() then return end
	marks[sender] = marks[sender] or mark
	if marks[sender] ~= mark then return end -- (nobody speaks for two)
	if kind == "S" then
		Take(mark, map, key, seen, list)
	elseif kind == "H" then
		local to = way == "GUILD" and "GUILD" or "GROUP"
		C_Timer.After(math.random(5, 40), function() K.Safe(TellAll, to) end) -- (not all at once)
	end
end

-- ---- on and off ------------------------------------------------------------------------------------------------------------------
local function Grouped()
	local now = GroupWay() ~= nil
	if now and not grouped then
		told.GROUP = nil -- (other people)
		Greet("GROUP")
	end
	grouped = now
end

function F.SetSharing()
	local on = F.DB().share == true
	if on == (F.sharing or false) then return end
	F.sharing = on
	if not on then
		ear:UnregisterAllEvents()
		if ticker then ticker:Cancel() end
		ticker, queue, queued, told, grouped = nil, {}, {}, {}, nil
		return
	end
	C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	ear:RegisterEvent("CHAT_MSG_ADDON")
	ear:RegisterEvent("GROUP_ROSTER_UPDATE")
	C_Timer.After(10, function() -- (after login the guild isn't known at once)
		if not F.sharing then return end
		K.Safe(Greet, "GUILD")
		K.Safe(Grouped)
	end)
end

function F.CreateShare()
	ear = CreateFrame("Frame")
	ear:SetScript("OnEvent", function(_, event, ...)
		if event == "CHAT_MSG_ADDON" then K.Safe(Hear, ...) else K.Safe(Grouped) end
	end)
	F.SetSharing()
end

-- For the settings: how many told us something, and of how many spots.
function K:FishOthers()
	local people, spots = 0, 0
	for _, other in pairs(F.OthersSpots()) do
		people = people + 1
		for _, list in pairs(other.maps) do spots = spots + Count(list) end
	end
	return people, spots
end
function K:ForgetFishOthers()
	wipe(F.OthersSpots())
	F.SpotsChanged()
end
