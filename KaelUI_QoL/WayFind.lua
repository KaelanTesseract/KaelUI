-- The way one really walks: along the roads, round hills and water, through gates and tunnels. The game tells addons none of it, so it is
-- searched on our own map of what can be walked (the data addon KaelUI_Paths, made from the game's ground by tools/paths).
-- The map: cells of 8.33 yards, x to the east, y to the south, one above the other where there is more than one floor (level 0 to 7).
local _, Q = ...
local K = KaelUI
local W = Q.way

local CELL, EDGE = 25 / 3, 17066.6667 -- a cell's side; the world's corner in the north and west
local WIDE = 4 -- the second map, to see far: its cells are so many times as large
local LONG = 1000 -- yards: beyond them that one is asked first
local BESIDE = 2 -- then one looks no further than so many of its cells to both sides
-- What a yard costs, by the kind of ground: 1 road, 2 open ground, 3 a building's floor, 4 steep, 5 water, 6 a tight spot
local COST = { [0] = 10, 1, 1.7, 1.1, 2.6, 3, 2.2 }
local GREED = 1.2 -- (how much the search prefers what lies towards the goal: quicker, and hardly ever longer)
local TRIES = 350 -- so many cells each time the screen is drawn
local LIMIT = 400000 -- then it is given up
local WET, DRY = COST[5], COST[2]
local LIFT = 120 -- what a lift or a portal costs
local byte, floor, abs = string.byte, math.floor, math.abs

local F = {}
W.find = F
local lands = {} -- continent -> { cell, tiles, extras, lifts, wide = the same with large cells }

local function Read(packed, cell)
	local land = { cell = cell, packed = packed, tiles = {}, extras = {}, lifts = {} }
	for _, one in ipairs(packed.lifts or {}) do
		local a, b = (one[2] * 4096 + one[1]) * 8 + one[3], (one[5] * 4096 + one[4]) * 8 + one[6]
		land.lifts[a], land.lifts[b] = b, a
	end
	return land
end

local function Land(cont)
	if lands[cont] == nil then
		if InCombatLockdown() then return end -- (reading the map takes a moment)
		if not KaelUI.paths and C_AddOns.DoesAddOnExist("KaelUI_Paths") then C_AddOns.LoadAddOn("KaelUI_Paths") end
		local packed = KaelUI.paths and KaelUI.paths[cont]
		local land = packed and Read(packed, CELL) or false
		if land and packed.wide then land.wide = Read(packed.wide, CELL * WIDE) end
		lands[cont] = land
	end
	return lands[cont] or nil
end

-- A tile's 64 x 64 cells: the kind of ground, + 8 joined to the east, + 16 to the south, + 32 more floors or more ways. Behind them three
-- bytes for each of those: cell, level, where to (0 east, 1 south, 2 west, 3 north; 7: what kind it is), level there.
local function Tile(land, index)
	local text = land.packed[index]
	if text then
		text = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(text), Enum.CompressionMethod.Zlib)
		local more = {}
		for i = 4097, #text - 2, 3 do
			local a, b, c = byte(text, i, i + 2)
			local all = a * 65536 + b * 256 + c
			local cell, own = floor(all / 2048), floor(all / 32) % 64
			local list = more[cell]
			if not list then
				list = {}
				more[cell] = list
			end
			if own % 8 == 7 then list[own] = all % 32 else
				list[own] = list[own] or {}
				table.insert(list[own], all % 32)
			end
		end
		land.extras[index] = more
	end
	land.tiles[index] = text or false
	return text
end

local function Cell(land, x, y)
	local index = floor(y / 64) * 64 + floor(x / 64)
	local tile = land.tiles[index]
	if tile == nil then tile = Tile(land, index) end
	return tile and byte(tile, y % 64 * 64 + x % 64 + 1) or 0
end

local function More(land, x, y)
	local more = land.extras[floor(y / 64) * 64 + floor(x / 64)]
	return more and more[y % 64 * 64 + x % 64]
end

local function Kind(land, x, y, level)
	if level == 0 then return Cell(land, x, y) % 8 end
	local more = Cell(land, x, y) > 0 and More(land, x, y)
	return more and more[level * 8 + 7] or 0
end

local function CellAt(land, n, w) return floor((EDGE - w) / land.cell), floor((EDGE - n) / land.cell) end
local function Middle(land, x, y) return EDGE - (y + 0.5) * land.cell, EDGE - (x + 0.5) * land.cell end

-- The cells one can stand on nearest to a place: { key = how far off }
local function Around(land, n, w, reach)
	local cx, cy = CellAt(land, n, w)
	local found = {}
	for r = 0, reach do
		for y = cy - r, cy + r do
			for x = cx - r, cx + r do
				if (abs(x - cx) == r or abs(y - cy) == r) and Cell(land, x, y) > 0 then
					for level = 0, 7 do
						if Kind(land, x, y, level) > 0 then found[(y * 4096 + x) * 8 + level] = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2) * land.cell * 2 end
					end
				end
			end
		end
		if next(found) then return found end
	end
end

-- ---- the search (A*) -----------------------------------------------------------------------------------------------------------
local Search = {}
Search.__index = Search

function Search:Push(key, value)
	local keys, values = self.keys, self.values
	local i = self.count + 1
	self.count = i
	while i > 1 do
		local up = floor(i / 2)
		if values[up] <= value then break end
		keys[i], values[i] = keys[up], values[up]
		i = up
	end
	keys[i], values[i] = key, value
end

function Search:Pop()
	local keys, values, count = self.keys, self.values, self.count
	local top, key, value = keys[1], keys[count], values[count]
	self.count = count - 1
	keys[count], values[count] = nil, nil
	count = count - 1
	if count == 0 then return top end
	local i = 1
	while true do
		local down = i * 2
		if down > count then break end
		if down < count and values[down + 1] < values[down] then down = down + 1 end
		if values[down] >= value then break end
		keys[i], values[i] = keys[down], values[down]
		i = down
	end
	keys[i], values[i] = key, value
	return top
end

function Search:Reach(key, x, y, cost, from)
	local known = self.costs[key]
	if known and known <= cost or self.done[key] or self.near and not self.near[floor(y / WIDE) * 1024 + floor(x / WIDE)] then return end
	self.costs[key], self.from[key] = cost, from
	local dx, dy = abs(x - self.x), abs(y - self.y)
	local far = dx > dy and dx + dy * 0.4142 or dy + dx * 0.4142
	self:Push(key, cost + far * self.land.cell * GREED)
end

-- What lies next to a cell. d: 0 east, 1 south, 2 west, 3 north
local DX, DY = { [0] = 1, 0, -1, 0 }, { [0] = 0, 1, 0, -1 }
function Search:Spread(key)
	local land, cost = self.land, self.costs[key]
	local level = key % 8
	local cell = (key - level) / 8
	local x = cell % 4096
	local y = (cell - x) / 4096
	local own = Cell(land, x, y)
	local straight = land.cell
	local dear = COST[level == 0 and own % 8 or Kind(land, x, y, level)] or 2
	if level == 0 then
		local e, s, w, n = Cell(land, x + 1, y), Cell(land, x, y + 1), Cell(land, x - 1, y), Cell(land, x, y - 1)
		local toE, toS, toW, toN = own % 16 >= 8, own % 32 >= 16, w % 16 >= 8, n % 32 >= 16
		local half = straight / 2
		if toE then self:Reach(key + 8, x + 1, y, cost + (dear + COST[e % 8]) * half, key) end
		if toS then self:Reach(key + 32768, x, y + 1, cost + (dear + COST[s % 8]) * half, key) end
		if toW then self:Reach(key - 8, x - 1, y, cost + (dear + COST[w % 8]) * half, key) end
		if toN then self:Reach(key - 32768, x, y - 1, cost + (dear + COST[n % 8]) * half, key) end
		half = straight * 0.7071 -- (slantwise only where one gets there round both corners)
		if toE and toS and e % 32 >= 16 and s % 16 >= 8 then self:Reach(key + 32776, x + 1, y + 1, cost + (dear + COST[Cell(land, x + 1, y + 1) % 8]) * half, key) end
		if toW and toS and w % 32 >= 16 then
			local c = Cell(land, x - 1, y + 1)
			if c % 16 >= 8 then self:Reach(key + 32760, x - 1, y + 1, cost + (dear + COST[c % 8]) * half, key) end
		end
		if toE and toN and n % 16 >= 8 then
			local c = Cell(land, x + 1, y - 1)
			if c % 32 >= 16 then self:Reach(key - 32760, x + 1, y - 1, cost + (dear + COST[c % 8]) * half, key) end
		end
		if toW and toN then
			local c = Cell(land, x - 1, y - 1)
			if c % 16 >= 8 and c % 32 >= 16 then self:Reach(key - 32776, x - 1, y - 1, cost + (dear + COST[c % 8]) * half, key) end
		end
	end
	if own >= 32 then
		local more = More(land, x, y)
		for d = 0, 3 do
			for _, other in ipairs(more[level * 8 + d] or {}) do
				local ox, oy = x + DX[d], y + DY[d]
				self:Reach((oy * 4096 + ox) * 8 + other, ox, oy, cost + (dear + (COST[Kind(land, ox, oy, other)] or 2)) * straight / 2, key)
			end
		end
	end
	local lift = land.lifts[key]
	if lift then
		local there = floor(lift / 8)
		self:Reach(lift, there % 4096, floor(there / 4096), cost + LIFT, key)
	end
end

-- Goes on for so many cells. True when it is over; then self.points is the way, or nil if there is none.
function Search:Go(tries)
	for _ = 1, tries do
		if self.count == 0 or self.spent > LIMIT then return true end
		local key = self:Pop()
		if not self.done[key] then
			self.done[key] = true
			self.spent = self.spent + 1
			if self.goals[key] then
				self:Finish(key)
				return true
			end
			self:Spread(key)
		end
	end
	return false
end

-- ---- from cells to a line ------------------------------------------------------------------------------------------------------
-- Is the straight way from cell to cell open, over ground that is no worse?
local function Open(land, a, b, worst)
	local steps = math.max(abs(b.x - a.x), abs(b.y - a.y))
	local x, y = a.x, a.y
	for i = 1, steps do
		local nx, ny = floor(a.x + (b.x - a.x) * i / steps + 0.5), floor(a.y + (b.y - a.y) * i / steps + 0.5)
		local c = Cell(land, nx, ny)
		if c == 0 or COST[c % 8] > worst then return false end
		local function East(px, py) return Cell(land, px, py) % 16 >= 8 end
		local function South(px, py) return Cell(land, px, py) % 32 >= 16 end
		local left, high = math.min(x, nx), math.min(y, ny)
		if nx ~= x and not East(left, y) then return false end
		if ny ~= y and not South(x, high) then return false end
		if nx ~= x and ny ~= y and not (East(left, ny) and South(nx, high)) then return false end
		x, y = nx, ny
	end
	return true
end

function Search:Finish(key)
	local land, cells = self.land, {}
	while key do
		local level = key % 8
		local cell = (key - level) / 8
		local x = cell % 4096
		local y = (cell - x) / 4096
		local kind = Kind(land, x, y, level)
		table.insert(cells, { x = x, y = y, level = level, kind = kind, free = level == 0 and kind ~= 1 })
		key = self.from[key]
	end
	local way = {}
	for i = #cells, 1, -1 do way[#way + 1] = cells[i] end
	self.cells = way
	if land.cell > CELL then return end -- (only a plan)
	-- Off the road one walks straight on, not in steps of a chessboard.
	local kept, i = { way[1] }, 1
	while i < #way do
		local to, worst = i + 1, COST[way[i].kind]
		if way[i].free then
			for j = i + 1, math.min(i + 30, #way) do
				if not way[j].free then break end
				worst = math.max(worst, COST[way[j].kind])
				if j > i + 1 and Open(land, way[i], way[j], worst) then to = j end
			end
		end
		kept[#kept + 1] = way[to]
		i = to
	end
	-- Even points, then rounded off. A jump (a lift, a portal) stays one.
	local line = {}
	for k, one in ipairs(kept) do
		local n, w = Middle(land, one.x, one.y)
		local last = line[#line]
		if last then
			local far = math.sqrt((n - last.n) ^ 2 + (w - last.w) ^ 2)
			local jump = land.lifts[(kept[k - 1].y * 4096 + kept[k - 1].x) * 8 + kept[k - 1].level] == (one.y * 4096 + one.x) * 8 + one.level
			local parts = jump and 1 or math.max(floor(far / CELL + 0.5), 1)
			if jump then last.fast = true end
			for p = 1, parts - 1 do line[#line + 1] = { n = last.n + (n - last.n) * p / parts, w = last.w + (w - last.w) * p / parts } end
			line[#line + 1] = { n = n, w = w, fast = jump, jump = jump }
		else line[1] = { n = n, w = w } end
	end
	for _ = 1, 3 do
		local pn, pw = line[1].n, line[1].w
		for k = 2, #line - 1 do
			local p, next = line[k], line[k + 1]
			local n, w = p.n, p.w
			if not p.fast then p.n, p.w = (pn + 2 * n + next.n) / 4, (pw + 2 * w + next.w) / 4 end
			pn, pw = n, w
		end
	end
	-- Points on a straight line tell nothing new.
	local points = { line[1] }
	for k = 2, #line - 1 do
		local a, b, c = points[#points], line[k], line[k + 1]
		local dn, dw = c.n - a.n, c.w - a.w
		local long = math.sqrt(dn * dn + dw * dw)
		local off = long > 0 and abs((b.n - a.n) * dw - (b.w - a.w) * dn) / long or 0
		if off > 0.35 or b.fast or c.jump or long > 60 then points[#points + 1] = b end
	end
	if #line > 1 then points[#points + 1] = line[#line] end
	self.points = points
end

local function New(land, n, w, toN, toW, near)
	local starts, goals = Around(land, n, w, 10), Around(land, toN, toW, 14)
	if not starts or not goals then return end
	local x, y = CellAt(land, toN, toW)
	local search = setmetatable({ land = land, goals = goals, x = x, y = y, keys = {}, values = {}, count = 0, costs = {}, from = {}, done = {}, spent = 0 }, Search)
	for key, far in pairs(starts) do
		local cell = floor(key / 8)
		search:Reach(key, cell % 4096, floor(cell / 4096), far)
	end
	search.near = near
	return search
end

-- A trip: for a long one first a plan on the map of large cells, then the way itself close to it.
local Trip = {}
Trip.__index = Trip

function Trip:Go(tries)
	local search = self.search
	if not search:Go(tries) then return false end
	self.spent = self.spent + search.spent
	if self.plan then
		self.plan = nil
		local near
		if search.cells then
			near = {}
			for _, one in ipairs(search.cells) do
				for y = one.y - BESIDE, one.y + BESIDE do
					for x = one.x - BESIDE, one.x + BESIDE do near[y * 1024 + x] = true end
				end
			end
		end
		self.search = New(self.land, self.n, self.w, self.toN, self.toW, near)
		return self.search == nil
	end
	self.points = search.points
	return true
end

-- A trip from one place to another on the same continent, or nil when nothing is known of either.
function F.New(cont, n, w, toN, toW)
	local land = Land(cont)
	if not land then return end
	local plan = land.wide and (n - toN) ^ 2 + (w - toW) ^ 2 > LONG ^ 2 and New(land.wide, n, w, toN, toW)
	local search = plan or New(land, n, w, toN, toW)
	return search and setmetatable({ land = land, plan = plan, search = search, spent = 0, n = n, w = w, toN = toN, toW = toW }, Trip)
end

F.TRIES = TRIES

-- Whether water is as good as open ground.
function F.Water(good) COST[5] = good and DRY or WET end
