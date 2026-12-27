-- The way one really walks: round walls, along roads, over bridges, through lifts, near and far; and how it is followed.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q, at = {}, { 0, 0, 0, 0 }
local taxi = false
function UnitPosition() return unpack(at) end
function GetPlayerFacing() return 0 end
function UnitOnTaxi() return taxi end
Minimap = CreateFrame("Frame", nil, UIParent)
Minimap:SetSize(200, 200)
function GetMinimapShape() return "SQUARE" end
C_CVar = C_CVar or {}
C_CVar.GetCVarBool = function() return false end
H.loadModule("KaelUI_QoL", Q)
local F, way = Q.way.find, Q.way

-- A piece of world of our own. kind(x, y): what a cell is, 0 for none; joined(x, y, d): is it joined to the east (0), the south (1)?
-- extra: { [tile] = { { cell, level, d, value }, ... } }
local floor = math.floor
local function Build(kind, joined, extra, from, to)
	local land = {}
	for ty = from, to do
		for tx = from, to do
			local t = {}
			for y = ty * 64, ty * 64 + 63 do
				for x = tx * 64, tx * 64 + 63 do
					local c = kind(x, y)
					if c > 0 then
						if kind(x + 1, y) > 0 and joined(x, y, 0) then c = c + 8 end
						if kind(x, y + 1) > 0 and joined(x, y, 1) then c = c + 16 end
						if extra and extra.at[y * 4096 + x] then c = c + 32 end
					end
					t[#t + 1] = string.char(c)
				end
			end
			for _, one in ipairs(extra and extra[ty * 64 + tx] or {}) do
				local all = one[1] * 2048 + one[2] * 256 + one[3] * 32 + one[4]
				t[#t + 1] = string.char(floor(all / 65536), floor(all / 256) % 256, all % 256)
			end
			land[ty * 64 + tx] = table.concat(t)
		end
	end
	return land
end
local function yes() return true end
local function Way(cont, n, w, toN, toW)
	local trip = F.New(cont, n, w, toN, toW)
	if not trip then return end
	while not trip:Go(500) do end
	return trip.points, trip
end
local function Long(points)
	local long = 0
	for i = 2, #points do long = long + math.sqrt((points[i].n - points[i - 1].n) ^ 2 + (points[i].w - points[i - 1].w) ^ 2) end
	return long
end
local function Passes(points, n, w, by)
	for i = 2, #points do
		for s = 0, 20 do
			local pn, pw = points[i - 1].n + (points[i].n - points[i - 1].n) * s / 20, points[i - 1].w + (points[i].w - points[i - 1].w) * s / 20
			if math.abs(pn - n) < by and math.abs(pw - w) < by then return true end
		end
	end
end
-- (cell 2048, 2048 lies at 0, 0; so many cells to the east are 8.33 yards less west)
local C = 25 / 3
K.paths = {}

-- 10: open ground
K.paths[10] = Build(function() return 2 end, yes, nil, 31, 32)
local p = Way(10, 0, 0, 200, -300)
check(p and Long(p) < 385 and #p <= 12, "open ground: straight on, not in steps: " .. (p and Long(p) .. " " .. #p or "none"))

-- 11: a wall from north to south ten cells to the east, open only far in the south
K.paths[11] = Build(function(x, y) return x == 2058 and y < 2070 and 0 or 2 end, yes, nil, 31, 32)
p = Way(11, 0, 0, 0, -200)
check(p and Passes(p, -(2070 - 2048 + 0.5) * C, -10.5 * C, 14) and not Passes(p, 0, -10.5 * C, 60), "round the wall, through the gap")

-- 12: a fence between two cells, no cell of its own
K.paths[12] = Build(function() return 2 end, function(x, y, d) return d == 1 or x ~= 2057 or y > 2060 end, nil, 31, 32)
p = Way(12, 0, 0, 0, -200)
check(p and not Passes(p, 0, -10 * C, 40) and Passes(p, -13 * C, -10 * C, 16), "round a fence")

-- 13: a road that makes a small detour
K.paths[13] = Build(function(x, y) return (y == 2054 or (x == 2050 or x == 2100) and y > 2048 and y < 2054) and 1 or 2 end, yes, nil, 31, 32)
p = Way(13, 0, -2 * C, 0, -52 * C)
check(p and Passes(p, -6.5 * C, -25 * C, 4), "the road is taken")
-- water is not swum through when a bridge is near
K.paths[14] = Build(function(x, y) return x > 2060 and x < 2070 and (y == 2055 and 3 or 5) or 2 end, yes, nil, 31, 32)
p = Way(14, 0, 0, 0, -40 * C)
check(p and Passes(p, -7.5 * C, -17 * C, 5), "over the bridge")
p = Way(14, 500, 0, 500, -40 * C)
check(p and Long(p) < 420, "far from it: one swims")

-- 15: a bridge over a gorge: the bridge is a floor above the gorge's ground. The gorge: x 2060-2070; its ground is not joined to the sides.
local extra = { at = {}, [32 * 64 + 32] = {} }
local function Put(x, y, level, d, value)
	extra.at[y * 4096 + x] = true
	table.insert(extra[32 * 64 + 32], { y % 64 * 64 + x % 64, level, d, value })
end
for x = 2060, 2070 do
	Put(x, 2055, 1, 7, 3)
	if x < 2070 then Put(x, 2055, 1, 0, 1) end
	if x > 2060 then Put(x, 2055, 1, 2, 1) end
end
Put(2059, 2055, 0, 0, 1) Put(2060, 2055, 1, 2, 0) Put(2070, 2055, 1, 0, 0) Put(2071, 2055, 0, 2, 1)
K.paths[15] = Build(function() return 2 end, function(x, y, d) return d == 1 or x ~= 2059 and x ~= 2070 end, extra, 31, 32)
local trip
p, trip = Way(15, 0, 0, 0, -40 * C)
check(p and Passes(p, -7.5 * C, -17 * C, 5), "over a gorge, by its bridge")
p = Way(15, -300, -17 * C, 0, 0)
check(p == nil, "from the gorge's ground there is no way up: none is told")

-- 16: two parts that only a lift joins
K.paths[16] = Build(function(x) return x == 2060 and 0 or 2 end, yes, nil, 31, 32)
K.paths[16].lifts = { { 2055, 2050, 0, 2065, 2050, 0 } }
p = Way(16, 0, 0, 0, -30 * C)
local jump = false
for i = 2, #p do jump = jump or p[i].jump and math.abs(p[i].w - p[i - 1].w) > 80 end
check(jump and #G.errors == 0, "by the lift")

-- 17: far away: first the map of large cells. A wall again.
local function wall(x, y) return x == 2300 and y > 2000 and 0 or 2 end
K.paths[17] = Build(wall, yes, nil, 30, 38)
K.paths[17].wide = Build(function(x, y) return x == 575 and y > 500 and 0 or 2 end, yes, nil, 7, 9)
p, trip = Way(17, 0, 0, 0, -3500)
check(p and Passes(p, (2048 - 2000) * C, -252.5 * C, 60) and trip.spent < 40000, "a long way, planned first: " .. (trip and trip.spent or "none"))

check(F.New(99, 0, 0, 10, 10) == nil, "a continent nobody knows: nothing")
check(F.New(10, 9000, 9000, 9100, 9000) == nil, "beyond the edge: nothing")

-- ---- followed ------------------------------------------------------------------------------------------------------------------
K.paths[0] = K.paths[11]
G.now = 100
G.start({ version = 1 })
local db = K:GetDB("Way")
local function step(seconds) G.now = G.now + (seconds or 0.1) W.update(seconds or 0.1) end
local function look(n) W.fireEvent("SUPER_TRACKING_CHANGED") G.tick() for _ = 1, n or 12 do step() end end
G.questsOn[5] = { { questID = 11, x = 0.7, y = 0.5 }, { questID = 12, x = 0.52, y = 0.5 } }
G.chosen = 11
look()
local far = tonumber(way.texts.far.text:match("^(%d+)"))
check(far and far > 380 and far < 480, "the whole way is told, not as the crow flies: " .. way.texts.far.text)
check(math.abs(way.turn) > 2, "the arrow points to the gap in the south, not through the wall: " .. way.turn)
at = { -150, -40, 0, 0 }
step()
local less = tonumber(way.texts.far.text:match("^(%d+)"))
check(less and less < far - 100, "on the way it gets less: " .. way.texts.far.text)
-- leaving it
local count, new = 0, F.New
F.New = function(...) count = count + 1 return new(...) end
step(4)
check(count == 0, "on the way nothing is searched again")
at = { 200, 60, 0, 0 }
for _ = 1, 20 do step() end
check(count == 1, "off the way: once more: " .. count)
at = { 0, 0, 0, 0 }
look()
WorldMapFrame = CreateFrame("Frame", nil, UIParent)
WorldMapFrame.ScrollContainer = CreateFrame("Frame", nil, WorldMapFrame)
local child = CreateFrame("Frame", nil, WorldMapFrame.ScrollContainer)
WorldMapFrame.ScrollContainer.Child = child
child:SetSize(1000, 800)
function WorldMapFrame:GetMapID() return 5 end
step()
local south = 0
for i = 1, way.trails.world.used do south = math.min(south, way.trails.world.pieces[i].points[1][5]) end
check(south < -550, "the world map shows the way round: " .. south)
for _, name in ipairs({ "arrows", "line" }) do db.map, db.mini = name, name step() end
check(way.trails.world.straight > 3 and #G.errors == 0, "as a line too: " .. tostring(G.errors[1]))
db.walk = false
K:RedrawWay()
step()
check(way.texts.far.text:find("^200 yd") and way.trails.world.straight == 1, "wanted straight: " .. way.texts.far.text)
db.walk = true
taxi = true
K:RedrawWay()
count = 0
step()
check(count == 0 and way.texts.far.text:find("^200 yd"), "in flight nothing is searched")
taxi = false
G.chosen = 12
look()
check(way.texts.far.text == "20 yd", "close by: straight there")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
