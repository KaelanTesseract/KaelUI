-- The way one is on: asked for once (WayFind.lua), then followed. It is asked for again when one leaves it or the goal moves.
local _, Q = ...
local K = KaelUI
local W = Q.way

local OFF = 45 -- yards beside the way: then it is no longer the way
local AHEAD = 22 -- the arrow points so far ahead along it
local NEAR = 25 -- so near the goal one needs no way
local MOVED = 15 -- the goal is another one

local route -- { key, n, w = its goal, points = { { n, w }, ... }, left = { yards from there to the end }, at = the piece one is on }
local trip, asked -- the search that is running, and what for
local rest = 0 -- not before then is another one begun

local function DB() return K:GetDB("Way") end
local function Far(an, aw, bn, bw) return math.sqrt((an - bn) ^ 2 + (aw - bw) ^ 2) end
local function Is(one, it, to, cont) return one and one.key == it.key and one.cont == cont and Far(one.n, one.w, to.n, to.w) < MOVED end

function W.ForgetRoute()
	route, trip, asked, rest = nil, nil, nil, 0
end

local function Take(points)
	route = { key = asked.key, cont = asked.cont, n = asked.n, w = asked.w, points = points, left = {}, at = 1 }
	local left = 0
	route.left[#points] = 0
	for i = #points - 1, 1, -1 do
		left = left + (points[i].jump and points[i + 1].jump and 0 or Far(points[i].n, points[i].w, points[i + 1].n, points[i + 1].w))
		route.left[i] = left
	end
end

-- The piece of the way nearest to oneself, how far off it is, and where on it.
local function Along(n, w, first, last)
	local points = route.points
	local best, piece, share
	for i = math.max(first, 1), math.min(last, #points - 1) do
		local a, b = points[i], points[i + 1]
		local dn, dw = b.n - a.n, b.w - a.w
		local long = dn * dn + dw * dw
		local t = long > 0 and math.min(math.max(((n - a.n) * dn + (w - a.w) * dw) / long, 0), 1) or 0
		local off = Far(n, w, a.n + dn * t, a.w + dw * t)
		if not best or off < best - 0.01 then best, piece, share = off, i, t end
	end
	return best, piece, share
end

-- Each time the screen is drawn: goes on searching, and tells the way ahead: its points, the first that still lies ahead, where the arrow
-- should point, how far it still is.
function W.Route(it, n, w, cont)
	local to = it.next
	if not DB().walk or W.demo or not to or to.cont ~= cont or UnitOnTaxi("player") or Far(n, w, to.n, to.w) < NEAR then return end
	local now = GetTime()
	if route and not Is(route, it, to, cont) then route = nil end
	if trip and not Is(asked, it, to, cont) then trip = nil end
	if not Is(asked, it, to, cont) then rest = 0 end
	local lost = route == nil
	local off, share
	if route and #route.points > 1 then
		local piece
		off, piece, share = Along(n, w, route.at - 3, route.at + 25)
		if not off or off > OFF then off, piece, share = Along(n, w, 1, #route.points) end
		route.at = piece
		lost = off > OFF
	end
	if lost and not trip and now >= rest then
		rest = now + 3
		asked = { key = it.key, cont = cont, n = to.n, w = to.w }
		W.find.Water(it.key == "corpse") -- (a ghost walks on it)
		trip = W.find.New(cont, n, w, to.n, to.w)
	end
	if trip and trip:Go(W.find.TRIES) then
		local points = trip.points
		trip = nil
		if points and #points > 1 then
			Take(points)
			it.at = nil -- (the pace is counted anew)
			off, route.at, share = Along(n, w, 1, #points)
		else rest = now + 15 end
	end
	if not route or not share then return end
	local points, at = route.points, route.at
	-- The arrow's aim
	local a, b = points[at], points[at + 1]
	local an, aw = a.n + (b.n - a.n) * share, a.w + (b.w - a.w) * share
	local left, i = AHEAD, at + 1
	while true do
		local p = points[i]
		local long = Far(an, aw, p.n, p.w)
		if long >= left or i == #points or p.jump then
			local part = long > 0 and math.min(left / long, 1) or 0
			an, aw = an + (p.n - an) * part, aw + (p.w - aw) * part
			break
		end
		an, aw, left, i = p.n, p.w, left - long, i + 1
	end
	if Far(n, w, an, aw) < 4 then an, aw = b.n, b.w end
	local whole = Far(n, w, b.n, b.w) + route.left[at + 1] + Far(route.points[#points].n, route.points[#points].w, to.n, to.w)
	return points, at + 1, an, aw, whole
end
