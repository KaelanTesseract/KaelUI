-- The fishing spots: where on the map something was caught. Our own are saved for the whole account, those of others (Share.lua) beside them,
-- each under the mark of whom they came from, so nothing is counted twice and all of it can be thrown away.
local _, F = ...
local K = KaelUI

local NEAR = 0.012 -- (of the map's width: catches this close are one spot)
local TALL = 1.5 -- (maps are this much wider than high)

local function Close(a, x, y)
	local dx, dy = a.x - x, (a.y - y) / TALL
	return dx * dx + dy * dy <= NEAR * NEAR
end

-- A spot's key is its first place, in thousandths of the map: it stays, so others know it again.
function F.SpotKey(x, y) return math.floor(x * 1000 + 0.5) * 1001 + math.floor(y * 1000 + 0.5) end
function F.SpotPlace(key) return math.floor(key / 1001) / 1000, key % 1001 / 1000 end

-- Our own: map -> { key = { seen, items = { id = catches } } }.
function F.OwnSpots() return K:GetShared("FishSpots") end
function F.OthersSpots() return K:GetShared("FishOthers") end -- (mark -> { last, maps = as above })

local THROW = 15 -- (yards to the bobber, about)
local function Inside(x, y) return x > 0 and x < 1 and y > 0 and y < 1 end
local aim -- { map, x, y } of the last cast

-- The line goes out: where the bobber lies, in front of where one looks. (Where one stands, if the game doesn't tell enough.)
function F.AimSpot(map)
	aim = nil
	local place = C_Map.GetPlayerMapPosition(map, "player")
	if not place then return end
	local x, y = place:GetXY()
	if issecretvalue(x) or issecretvalue(y) or not Inside(x, y) then return end
	aim = { map = map, x = x, y = y }
	local face = GetPlayerFacing() -- (0 is north, then to the left)
	local wide, high = C_Map.GetMapWorldSize(map)
	if not face or issecretvalue(face) or not wide or not high or wide <= 0 or high <= 0 then return end
	x, y = x - math.sin(face) * THROW / wide, y - math.cos(face) * THROW / high
	if Inside(x, y) then aim.x, aim.y = x, y end
end

-- A catch there; ids: what was in it. Gives back the spot's key.
function F.NoteSpot(map, ids)
	if not aim or aim.map ~= map then return end
	local x, y = aim.x, aim.y
	local all = F.OwnSpots()
	all[map] = all[map] or {}
	local key, best
	for old in pairs(all[map]) do
		local spot = {}
		spot.x, spot.y = F.SpotPlace(old)
		local off = (spot.x - x) ^ 2 + ((spot.y - y) / TALL) ^ 2
		if Close(spot, x, y) and (not best or off < best) then key, best = old, off end
	end
	key = key or F.SpotKey(x, y)
	local spot = all[map][key] or { seen = 0, items = {} }
	all[map][key] = spot
	spot.seen = spot.seen + 1
	for id in pairs(ids) do spot.items[id] = (spot.items[id] or 0) + 1 end
	return key
end

-- The spots of a map, those close together as one: { key, x, y, seen, own, people, items, listed }; people: how many others told of it;
-- listed: in our list (Catches.lua), which knows only the place, not what was caught there.
function F.Spots(map)
	local list = {}
	local function Add(key, from, mark)
		local x, y = F.SpotPlace(key)
		local spot
		for _, one in ipairs(list) do if Close(one, x, y) then spot = one break end end
		if not spot then
			spot = { key = key, x = x, y = y, seen = 0, own = 0, people = 0, items = {}, marks = {} }
			list[#list + 1] = spot
		end
		spot.seen = spot.seen + from.seen
		if not mark then
			spot.own = spot.own + from.seen
		elseif not spot.marks[mark] then
			spot.marks[mark] = true
			spot.people = spot.people + 1
		end
		for id, count in pairs(from.items) do spot.items[id] = (spot.items[id] or 0) + count end
	end
	local function All(spots, mark)
		local keys = {}
		for key in pairs(spots or {}) do keys[#keys + 1] = key end
		table.sort(keys)
		for _, key in ipairs(keys) do Add(key, spots[key], mark) end
	end
	All(F.OwnSpots()[map])
	local marks = {}
	for mark in pairs(F.OthersSpots()) do marks[#marks + 1] = mark end
	table.sort(marks)
	for _, mark in ipairs(marks) do All(F.OthersSpots()[mark].maps[map], mark) end
	for _, key in ipairs(F.PLACES[map] or {}) do
		local x, y = F.SpotPlace(key)
		local spot
		for _, one in ipairs(list) do if Close(one, x, y) then spot = one break end end
		if spot then
			spot.listed = true
		else
			list[#list + 1] = { key = key, x = x, y = y, seen = 0, own = 0, people = 0, items = {}, marks = {}, listed = true }
		end
	end
	return list
end

-- Sure: caught there oneself, in our list, or told by two.
function F.SpotSure(spot) return spot.own > 0 or spot.listed == true or spot.people > 1 end

-- What others told of a whole map, for the guide: { seen, items }.
function F.TheirCatches(map)
	local sum = { seen = 0, items = {} }
	for _, other in pairs(F.OthersSpots()) do
		for _, spot in pairs(other.maps[map] or {}) do
			sum.seen = sum.seen + spot.seen
			for id, count in pairs(spot.items) do sum.items[id] = (sum.items[id] or 0) + count end
		end
	end
	return sum
end
