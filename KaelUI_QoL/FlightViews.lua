-- What a flight looks like over the whole screen. Each view is built once, for a screen `w` wide and 1080 high, and drawn
-- every frame from what it is told: p = how much of the way is done, v = how far it is faded in, t = seconds since it
-- began, left = seconds since the landing, from, to, stops, clock, time, facing and there = the compass, in degrees.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local H = 1080
local WHITE = "Interface\\Buttons\\WHITE8X8"
local Ease = Q.Ease
local TURN = math.pi * 2

local function Mix(a, b, part) return a + (b - a) * part end
local function Clamp(x) return math.max(0, math.min(1, x)) end
local function Some(i) -- (the same "chance" every time)
	local x = math.sin(i * 127.1 + 11.7) * 43758.5453
	return x - math.floor(x)
end

-- ---- pieces -------------------------------------------------------------------------------------------------------------
-- x to the right and y down, from the top left corner.
local function Put(region, f, x, y, by)
	region:ClearAllPoints()
	region:SetPoint(by or "CENTER", f, "TOPLEFT", x, -y)
end

local function Flat(f, layer, color, alpha)
	local flat = f:CreateTexture(nil, layer)
	flat:SetTexture(WHITE)
	UI.OnStyle(function() UI.Paint(flat, color, alpha) end)
	return flat
end

local function Shape(f, layer, shape, size, color, alpha)
	local piece = UI.Shape(f, layer, shape)
	piece:SetSize(size, size)
	UI.OnStyle(function() UI.Paint(piece, color, alpha) end)
	return piece
end

local function Word(f, size, color, by, weight)
	local word = UI.Text(f, size, color)
	UI.OnStyle(function() Style.ApplyFont(word, size, 1, weight or "light") end)
	word:SetJustifyH(by == "LEFT" and "LEFT" or by == "RIGHT" and "RIGHT" or "CENTER")
	word:SetWordWrap(false)
	return word
end

local function Line(f, color, alpha, thick)
	local line = f:CreateLine(nil, "ARTWORK")
	line:SetTexture(WHITE)
	line:SetThickness(thick)
	UI.OnStyle(function() UI.Paint(line, color, alpha) end)
	return line
end

local function Span(line, f, x1, y1, x2, y2)
	line:SetStartPoint("TOPLEFT", f, x1, -y1)
	line:SetEndPoint("TOPLEFT", f, x2, -y2)
end

-- Darker towards the top and the bottom, for the words.
local function Shade(f, w, top, bottom)
	local r, g, b = Style.Color("night")
	for _, edge in ipairs({ { "TOP", top, 330 }, { "BOTTOM", bottom, 420 } }) do
		if edge[2] > 0 then
			local dark = f:CreateTexture(nil, "BACKGROUND")
			dark:SetTexture(WHITE)
			dark:SetSize(w, edge[3])
			dark:SetPoint(edge[1], f, edge[1], 0, 0)
			local clear, full = CreateColor(r, g, b, 0), CreateColor(r, g, b, edge[2])
			dark:SetGradient("VERTICAL", edge[1] == "TOP" and clear or full, edge[1] == "TOP" and full or clear) -- (from below)
		end
	end
end

-- A bent line of many short ones; Draw shows as much of it as is done.
local COUNT = 72
local function Bend(f, At, color, thick, dots)
	local bend = { full = {}, done = 0 }
	for i = 1, COUNT do
		if dots then
			local spot = Shape(f, "ARTWORK", "dot", 4, "ink", 0.45)
			Put(spot, f, At((i - 0.5) / COUNT))
		end
		local piece = Line(f, color, 1, thick)
		local x1, y1 = At((i - 1) / COUNT)
		local x2, y2 = At(i / COUNT)
		Span(piece, f, x1, y1, x2, y2)
		piece:Hide()
		bend.full[i] = piece
	end
	function bend.Draw(p)
		local done = math.floor(p * COUNT + 0.0001)
		if done == bend.done then return end
		for i = 1, COUNT do bend.full[i]:SetShown(i <= done) end
		bend.done = done
	end
	return bend
end

Q.draw = { Put = Put, Flat = Flat, Shape = Shape, Word = Word, Line = Line, Span = Span, Some = Some } -- (for AwayViews.lua too)

-- ---- the views ------------------------------------------------------------------------------------------------------------
local V = {}
Q.VIEWS = V

V.cinema = {
	Build = function(f, w)
		f.top, f.bottom = Flat(f, "BACKGROUND", "night"), Flat(f, "BACKGROUND", "night")
		f.top:SetPoint("TOP", f, "TOP", 0, 0)
		f.bottom:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
		f.top:SetSize(w, 1)
		f.bottom:SetSize(w, 1)
		f.words = CreateFrame("Frame", nil, f)
		f.words:SetAllPoints(f)
		f.from, f.to, f.time = Word(f.words, "flight", "muted", "LEFT"), Word(f.words, "flight", "ink", "RIGHT", "medium"), Word(f.words, "flight", "soft")
		Put(f.from, f, 90, H - 64, "LEFT")
		Put(f.to, f, w - 90, H - 64, "RIGHT")
		Put(f.time, f, w / 2, 64)
		f.long = w - 760
		f.way, f.done = Flat(f.words, "BORDER", "ink", 0.2), Flat(f.words, "ARTWORK", "ink")
		f.way:SetSize(f.long, 2)
		f.done:SetSize(1, 2)
		Put(f.way, f, 380, H - 63, "LEFT")
		Put(f.done, f, 380, H - 63, "LEFT")
		f.dot = Shape(f.words, "OVERLAY", "dot", 11, "ink")
	end,
	Draw = function(f, own)
		local high = math.max(1, 128 * own.v)
		f.top:SetHeight(high)
		f.bottom:SetHeight(high)
		f.words:SetAlpha(Clamp(own.v * 2 - 1))
		f.from:SetText(own.from)
		f.to:SetText(own.to)
		f.time:SetText(own.time)
		f.done:SetWidth(math.max(1, f.long * own.p))
		Put(f.dot, f, 380 + f.long * own.p, H - 63)
	end,
}

V.line = {
	Build = function(f, w)
		local s = w / 1920
		Shade(f, w, 0, 0.7)
		function f.At(p)
			local q = 1 - p
			local a, b, c, d = q * q * q, 3 * q * q * p, 3 * q * p * p, p * p * p
			return (150 * a + 620 * b + 1180 * c + 1770 * d) * s, 900 * a + 560 * b + 1080 * c + 790 * d
		end
		f.bend = Bend(f, f.At, "ink", 4, true)
		f.start = Shape(f, "OVERLAY", "dot", 16, "ink")
		Put(f.start, f, 150 * s, 900)
		f.ring = Shape(f, "OVERLAY", "ring", 34, "cast")
		Put(f.ring, f, 1770 * s, 790)
		f.glow = Shape(f, "ARTWORK", "glow", 200, "ink", 0.3)
		f.birds = {}
		for i = 1, 4 do f.birds[i] = Shape(f, "OVERLAY", "bird_" .. i, 120, "ink") end
		f.from, f.to, f.time = Word(f, "flight"), Word(f, "flightName", nil, nil, "medium"), Word(f, "flightSmall", "soft")
		Put(f.from, f, 150 * s, 945)
		Put(f.to, f, 1770 * s, 722)
		Put(f.time, f, 1770 * s, 842)
	end,
	Draw = function(f, own)
		f:SetAlpha(own.v)
		f.from:SetText(own.from)
		f.to:SetText(own.to)
		f.time:SetText(own.time)
		f.bend.Draw(own.p)
		local size = 34 + 5 * math.sin(own.t * 3)
		f.ring:SetSize(size, size)
		local x, y = f.At(own.p)
		local x2, y2 = f.At(math.min(1, own.p + 0.01))
		local lean = own.p < 0.985 and -math.atan2(y2 - y, x2 - x) or 0
		Put(f.glow, f, x, y)
		local beat = math.floor(own.t * 7) % 6 + 1
		beat = beat > 4 and 8 - beat or beat -- (down and up again)
		for i, bird in ipairs(f.birds) do
			bird:SetShown(i == beat)
			Put(bird, f, x, y - 8)
			bird:SetRotation(lean)
		end
	end,
}

-- The way on the game's own map, as near as it fits.
local AREA_W, AREA_H = 1400, 900
local MOST = 12 -- (stops shown)
V.map = {
	Build = function(f, w)
		f.dark = Flat(f, "BACKGROUND", "night", 0.62)
		f.dark:SetAllPoints(f)
		f.area = CreateFrame("Frame", nil, f)
		f.area:SetSize(AREA_W, AREA_H)
		f.area:SetPoint("CENTER", f, "CENTER", 0, 0)
		f.mask = f.area:CreateMaskTexture()
		f.mask:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\soft_edge", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		f.mask:SetAllPoints(f.area)
		f.tiles, f.ways, f.dones, f.dots, f.names = {}, {}, {}, {}, {}
		for i = 1, MOST do
			f.ways[i] = Line(f.area, "ink", 0.4, 2)
			f.dones[i] = Line(f.area, "cast", 1, 5)
			f.dots[i] = Shape(f.area, "OVERLAY", "dot", 12, "ink")
			f.names[i] = Word(f.area, "flightSmall", "soft", "LEFT")
		end
		f.glow, f.me = Shape(f.area, "ARTWORK", "glow", 180, "cast", 0.55), Shape(f.area, "OVERLAY", "dot", 18, "ink")
		f.to, f.time = Word(f, "flightName", nil, nil, "medium"), Word(f, "flight", "soft")
		Put(f.to, f, w / 2, H - 96)
		Put(f.time, f, w / 2, H - 46)
	end,
	Start = function(f, own)
		local stops = own.stops
		local lay = own.map and stops[1].x and C_Map.GetMapArtLayers(own.map)
		lay = lay and lay[1]
		f.spots = {}
		for _, tile in ipairs(f.tiles) do tile:Hide() end
		if lay then
			local left, right, top, bottom = 1, 0, 1, 0
			for _, stop in ipairs(stops) do
				left, right, top, bottom = math.min(left, stop.x), math.max(right, stop.x), math.min(top, stop.y), math.max(bottom, stop.y)
			end
			local wide, high = lay.layerWidth, lay.layerHeight
			local zoom = math.min(3, AREA_W * 0.62 / math.max(1, (right - left) * wide), AREA_H * 0.62 / math.max(1, (bottom - top) * high))
			zoom = math.max(zoom, AREA_H / high)
			local x0, y0 = AREA_W / 2 - (left + right) / 2 * wide * zoom, AREA_H / 2 - (top + bottom) / 2 * high * zoom
			function f.Spot(x, y) return x0 + x * wide * zoom, y0 + y * high * zoom end
			local columns = math.ceil(wide / lay.tileWidth)
			for i, picture in ipairs(C_Map.GetMapArtLayerTextures(own.map, 1) or {}) do
				local tile = f.tiles[i]
				if not tile then
					tile = f.area:CreateTexture(nil, "BACKGROUND")
					tile:AddMaskTexture(f.mask)
					tile:SetAlpha(0.6)
					f.tiles[i] = tile
				end
				tile:SetTexture(picture)
				tile:SetSize(lay.tileWidth * zoom, lay.tileHeight * zoom)
				Put(tile, f.area, x0 + (i - 1) % columns * lay.tileWidth * zoom, y0 + math.floor((i - 1) / columns) * lay.tileHeight * zoom, "TOPLEFT")
				tile:Show()
			end
			for i, stop in ipairs(stops) do f.spots[i] = { f.Spot(stop.x, stop.y) } end
		else
			f.Spot = nil
			for i, stop in ipairs(stops) do f.spots[i] = { Mix(200, AREA_W - 200, stop.at), AREA_H / 2 + (i % 2 == 0 and -90 or 90) } end
		end
		for i = 1, MOST do
			local a, b = f.spots[i], f.spots[i + 1]
			f.dots[i]:SetShown(a ~= nil)
			f.names[i]:SetShown(a ~= nil)
			f.ways[i]:SetShown(b ~= nil)
			f.dones[i]:SetShown(false)
			if a then
				Put(f.dots[i], f.area, a[1], a[2])
				Put(f.names[i], f.area, a[1] + 16, a[2], "LEFT")
				f.names[i]:SetText(stops[i].name)
			end
			if b then Span(f.ways[i], f.area, a[1], a[2], b[1], b[2]) end
		end
	end,
	Draw = function(f, own)
		f:SetAlpha(own.v)
		f.area:SetScale(1.12 - 0.12 * own.v)
		f.to:SetText(own.to)
		f.time:SetText(own.time)
		local x, y = f.spots[1][1], f.spots[1][2]
		for i = 1, math.min(MOST, #f.spots - 1) do
			local a, b = own.stops[i].at, own.stops[i + 1].at
			local part = Clamp((own.p - a) / math.max(0.001, b - a))
			f.dones[i]:SetShown(part > 0)
			if part > 0 then
				local from, to = f.spots[i], f.spots[i + 1]
				x, y = Mix(from[1], to[1], part), Mix(from[2], to[2], part)
				Span(f.dones[i], f.area, from[1], from[2], x, y)
			end
		end
		if own.here and f.Spot then x, y = f.Spot(own.here.x, own.here.y) end -- (flights bend: where one really is)
		Put(f.glow, f.area, x, y)
		Put(f.me, f.area, x, y)
	end,
}

local LETTERS = { [0] = "N", [45] = "NE", [90] = "E", [135] = "SE", [180] = "S", [225] = "SW", [270] = "W", [315] = "NW" }
local EVERY = 11 -- (units for a degree)
V.compass = {
	Build = function(f, w)
		f.w = w
		Shade(f, w, 0.75, 0.4)
		f.strip = CreateFrame("Frame", nil, f)
		f.strip:SetSize(w, 240)
		f.marks = {}
		for degree = 0, 355, 5 do
			local high = degree % 45 == 0 and 26 or degree % 15 == 0 and 16 or 9
			local mark = { degree = degree, tick = Flat(f.strip, "ARTWORK", "ink", 1) }
			mark.tick:SetSize(2, high)
			if LETTERS[degree] then
				mark.word = Word(f.strip, degree % 90 == 0 and "flightName" or "flight", nil, nil, "medium")
				mark.word:SetText(L[LETTERS[degree]])
			end
			f.marks[#f.marks + 1] = mark
		end
		f.arrow = Shape(f.strip, "OVERLAY", "wedge", 22, "cast")
		f.to = Word(f.strip, "flight", "cast", nil, "medium")
		f.time = Word(f, "flight")
		Put(f.time, f, w / 2, H - 74)
		f.way, f.done = Flat(f, "BORDER", "ink", 0.25), Flat(f, "ARTWORK", "cast")
		f.way:SetSize(320, 2)
		Put(f.way, f, w / 2 - 160, H - 40, "LEFT")
		f.done:SetSize(1, 2)
		Put(f.done, f, w / 2 - 160, H - 40, "LEFT")
	end,
	Start = function(f) f.head = nil end,
	Draw = function(f, own)
		f:SetAlpha(own.v)
		Put(f.strip, f, 0, -120 * (1 - own.v), "TOPLEFT")
		f.to:SetText(own.to)
		f.time:SetText(own.time)
		f.done:SetWidth(math.max(1, 320 * own.p))
		local function Off(degree) return (degree - f.head + 540) % 360 - 180 end
		if not f.head then f.head = own.facing end
		f.head = (f.head + ((own.facing - f.head + 540) % 360 - 180) * 0.15) % 360 -- (gently)
		local half = f.w / 2
		for _, mark in ipairs(f.marks) do
			local x = Off(mark.degree) * EVERY
			local pale = Clamp(1 - math.abs(x) / (half - 100))
			mark.tick:SetAlpha(pale)
			Put(mark.tick, f.strip, half + x, 96, "TOP")
			if mark.word then
				mark.word:SetAlpha(pale)
				Put(mark.word, f.strip, half + x, 64)
			end
		end
		local x = math.max(250, math.min(f.w - 250, half + Off(own.there) * EVERY))
		Put(f.arrow, f.strip, x, 144)
		Put(f.to, f.strip, x, 182)
	end,
}

V.name = {
	Build = function(f, w)
		f.w = w
		f.dark = Flat(f, "BACKGROUND", "night", 0.42)
		f.dark:SetAllPoints(f)
		f.low = CreateFrame("Frame", nil, f)
		f.low:SetAllPoints(f)
		Shade(f.low, w, 0, 0.6)
		f.time = Word(f.low, "flight", "soft", "LEFT")
		Put(f.time, f, 92, 1024, "LEFT")
		f.done = Flat(f.low, "ARTWORK", "ink")
		f.done:SetSize(1, 4)
		f.done:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
		f.big = CreateFrame("Frame", nil, f)
		f.big:SetSize(1, 1)
		f.to = Word(f.big, "flightHuge")
		f.to:SetPoint("CENTER", f.big, "CENTER", 0, 0)
		f.from = Word(f, "flight", "soft")
		Put(f.from, f, w / 2, 700)
	end,
	Draw = function(f, own)
		local moved = Ease((own.t - 4.6) / 1.6)
		f:SetAlpha(own.v)
		f.dark:SetAlpha(1 - moved)
		f.low:SetAlpha(moved)
		f.to:SetText(own.to)
		f.from:SetText(L["from %s"]:format(own.from))
		f.from:SetAlpha(Ease((own.t - 2.6) / 0.8) * (1 - moved))
		f.time:SetText(own.time)
		f.done:SetWidth(math.max(1, f.w * own.p))
		local letters = #own.to
		f.to:SetAlphaGradient(math.floor(Clamp((own.t - 1) / 1.6) * letters), 4) -- (letter by letter)
		f.to:SetAlpha(Clamp((own.t - 0.8) / 0.4))
		local size = Mix(1.7, 0.6, moved)
		f.big:SetScale(size)
		local x, y = Mix(f.w / 2, 90 + f.to:GetStringWidth() * size / 2, moved), Mix(540, 960, moved)
		f.big:ClearAllPoints()
		f.big:SetPoint("CENTER", f, "TOPLEFT", x / size, -y / size)
	end,
}

V.clouds = {
	Build = function(f, w)
		f.w = w
		f.white = Flat(f, "BACKGROUND", "cloud")
		f.white:SetAllPoints(f)
		f.puffs = {}
		for i = 1, 18 do f.puffs[i] = Shape(f, "BORDER", "cloud", 900 + 500 * Some(i + 9), "cloud") end
		f.words = CreateFrame("Frame", nil, f)
		f.words:SetAllPoints(f)
		Shade(f.words, w, 0, 0.55)
		f.to, f.time = Word(f.words, "flightName"), Word(f.words, "flightSmall", "soft")
		Put(f.to, f, w / 2, H - 104)
		Put(f.time, f, w / 2, H - 54)
	end,
	Draw = function(f, own)
		-- Closed in the middle of the start and of the landing, open between them.
		local thick = math.max(0, 1 - math.abs(own.t - 1.2) / 1.2)
		if own.left then thick = math.max(thick, 1 - math.abs(own.left - 0.5) / 0.9) end
		thick = Ease(thick * 1.4)
		f.white:SetAlpha(thick * 0.8)
		local seen = math.max(own.v, thick)
		for i, puff in ipairs(f.puffs) do
			local side = i % 2 == 0 and 1 or -1
			puff:SetAlpha((0.14 + 0.7 * thick) * seen)
			Put(puff, f, f.w / 2 + side * (420 + Some(i) * 560 + (1 - thick) * 520 + 24 * math.sin(own.t * 0.5 + i)), Some(i + 40) * H)
		end
		f.words:SetAlpha(own.v * (1 - thick))
		f.to:SetText(own.to)
		f.time:SetText(own.time)
	end,
}

V.sun = {
	Build = function(f, w)
		Shade(f, w, 0.45, 0.55)
		f.cool, f.warm = Flat(f, "BACKGROUND", "mana"), Flat(f, "BACKGROUND", "fire")
		f.cool:SetAllPoints(f)
		f.warm:SetAllPoints(f)
		local wide = w / 1920
		function f.At(p, by)
			local angle = Mix(1.17, 1.83, p) * math.pi
			return w / 2 + math.cos(angle) * (930 + (by or 0)) * wide, 1130 + math.sin(angle) * (930 + (by or 0))
		end
		for i = 1, COUNT do
			local piece = Line(f, "ink", 0.35, 2)
			local x1, y1 = f.At((i - 1) / COUNT)
			Span(piece, f, x1, y1, f.At(i / COUNT))
		end
		for i = 1, 9 do
			local x1, y1 = f.At(i / 10, -8)
			Span(Line(f, "ink", 0.5, 2), f, x1, y1, f.At(i / 10, 8))
		end
		f.bend = Bend(f, f.At, "cast", 4)
		f.glow, f.halo, f.ball = Shape(f, "ARTWORK", "glow", 520, "cast", 0.6), Shape(f, "OVERLAY", "glow", 170, "cast", 0.9), Shape(f, "OVERLAY", "dot", 50, "ink")
		f.from, f.to, f.time = Word(f, "flight"), Word(f, "flightName", nil, nil, "medium"), Word(f, "flight")
		Put(f.from, f, 160 * wide, 752)
		Put(f.to, f, w - 160 * wide, 752)
		Put(f.time, f, w / 2, H - 70)
	end,
	Draw = function(f, own)
		f:SetAlpha(own.v)
		f.cool:SetAlpha(math.max(0, 0.5 - own.p) * 0.26)
		f.warm:SetAlpha(math.max(0, own.p - 0.5) * 0.36)
		f.from:SetText(own.from)
		f.to:SetText(own.to)
		f.time:SetText(own.time)
		f.bend.Draw(own.p)
		local x, y = f.At(own.p)
		Put(f.glow, f, x, y)
		Put(f.halo, f, x, y)
		Put(f.ball, f, x, y)
	end,
}

V.stars = {
	Build = function(f, w)
		f.w = w
		f.dark = Flat(f, "BACKGROUND", "night", 0.62)
		f.dark:SetAllPoints(f)
		f.sky, f.nodes, f.ways, f.dones = {}, {}, {}, {}
		for i = 1, 130 do
			local star = Shape(f, "BORDER", "dot", 2 + Some(i + 900) * 4, "ink")
			Put(star, f, Some(i) * w, Some(i + 500) * H * 0.88)
			f.sky[i] = star
		end
		for i = 1, MOST do
			f.ways[i], f.dones[i] = Line(f, "air", 0.22, 2), Line(f, "air", 1, 3)
			f.nodes[i] = { glow = Shape(f, "ARTWORK", "glow", 180, "water", 0.8), dot = Shape(f, "OVERLAY", "dot", 16, "ink"), word = Word(f, "flightSmall") }
		end
		f.glow, f.head = Shape(f, "ARTWORK", "glow", 200, "air", 0.8), Shape(f, "OVERLAY", "dot", 12, "ink")
		f.to, f.time = Word(f, "flightName", nil, nil, "medium"), Word(f, "flight")
		Put(f.time, f, w / 2, H - 70)
	end,
	Start = function(f, own)
		-- A direct flight has two places only: nameless stars make a picture of it.
		local list = {}
		local stops = own.stops
		if #stops < 5 then
			local between = math.ceil(4 / (#stops - 1)) - 1
			for i, stop in ipairs(stops) do
				if i > 1 then for n = 1, between do list[#list + 1] = { at = Mix(stops[i - 1].at, stop.at, n / (between + 1)) } end end
				list[#list + 1] = stop
			end
		else
			for i, stop in ipairs(stops) do if i < MOST or i == #stops then list[#list + 1] = stop end end
		end
		f.list, f.spots = list, {}
		for i = 1, MOST do
			local node = f.nodes[i]
			local own2 = list[i]
			for _, piece in pairs(node) do piece:SetShown(own2 ~= nil) end
			f.ways[i]:SetShown(list[i + 1] ~= nil)
			f.dones[i]:Hide()
			if own2 then
				local part = (i - 1) / (#list - 1)
				local x = Mix(f.w * 0.13, f.w * 0.875, part)
				local y = Mix(690, 350, part) + (i > 1 and i < #list and (i % 2 == 0 and -1 or 1) * (90 + 70 * Some(i + 3)) or 0)
				f.spots[i] = { x, y }
				Put(node.glow, f, x, y)
				Put(node.dot, f, x, y)
				Put(node.word, f, x, y + 38)
				node.word:SetText(i < #list and own2.name or "")
			end
		end
		for i = 1, #list - 1 do Span(f.ways[i], f, f.spots[i][1], f.spots[i][2], f.spots[i + 1][1], f.spots[i + 1][2]) end
		Put(f.to, f, f.spots[#list][1], f.spots[#list][2] - 52)
	end,
	Draw = function(f, own)
		f:SetAlpha(own.v)
		f.to:SetText(own.to)
		f.time:SetText(own.time)
		for i, star in ipairs(f.sky) do star:SetAlpha(0.25 + 0.5 * math.abs(math.sin(own.t * (0.4 + Some(i + 3)) + i))) end
		local x, y = f.spots[1][1], f.spots[1][2]
		for i, stop in ipairs(f.list) do
			local lit = own.p >= stop.at
			local node = f.nodes[i]
			node.glow:SetShown(lit)
			node.dot:SetAlpha(lit and 1 or 0.45)
			node.word:SetAlpha(lit and 1 or 0.55)
			local after = f.list[i + 1]
			if after then
				local part = Clamp((own.p - stop.at) / math.max(0.001, after.at - stop.at))
				f.dones[i]:SetShown(part > 0)
				if part > 0 then
					local a, b = f.spots[i], f.spots[i + 1]
					x, y = Mix(a[1], b[1], part), Mix(a[2], b[2], part)
					Span(f.dones[i], f, a[1], a[2], x, y)
				end
			end
		end
		Put(f.glow, f, x, y)
		Put(f.head, f, x, y)
	end,
}

V.wind = {
	Build = function(f, w)
		f.w = w
		f.edge = Shape(f, "BACKGROUND", "vignette", 1, "night", 0.75)
		f.edge:SetAllPoints(f)
		f.streaks, f.feathers = {}, {}
		for i = 1, 48 do f.streaks[i] = Line(f, "ink", 1, 1 + Some(i + 60) * 2) end
		for i = 1, 7 do f.feathers[i] = Shape(f, "OVERLAY", "feather", 80 + 50 * Some(i + 80), "cloud", 0.9) end
		Shade(f, w, 0, 0.35)
		f.to, f.time = Word(f, "flightName"), Word(f, "flightSmall", "soft")
		Put(f.to, f, w / 2, H - 98)
		Put(f.time, f, w / 2, H - 48)
	end,
	Draw = function(f, own)
		f:SetAlpha(own.v)
		f.to:SetText(own.to)
		f.time:SetText(own.time)
		local x0, y0, wide = f.w / 2, H * 0.48, f.w / 1536
		for i, streak in ipairs(f.streaks) do
			local angle = Some(i) * TURN
			local part = (own.t * (0.35 + Some(i + 70) * 0.5) + Some(i + 20)) % 1
			local near = 460 + part * part * 950
			local far = near + 30 + part * 190
			local dx, dy = math.cos(angle) * wide, math.sin(angle)
			Span(streak, f, x0 + dx * near, y0 + dy * near, x0 + dx * far, y0 + dy * far)
			streak:SetAlpha(math.sin(part * math.pi) * 0.5)
		end
		for i, feather in ipairs(f.feathers) do
			local part = (own.t * 0.13 + Some(i + 300)) % 1
			Put(feather, f, Mix(f.w + 80, -80, part), 140 + Some(i + 310) * 760 + 70 * math.sin(own.t * 1.3 + i * 2))
			feather:SetRotation(math.sin(own.t + i * 2) * 0.9)
		end
	end,
}

local FIRST, LAST = 370, 880
V.book = {
	Build = function(f)
		f.page = CreateFrame("Frame", nil, f)
		f.page:SetSize(760, H)
		local dark = f.page:CreateTexture(nil, "BACKGROUND")
		dark:SetTexture(WHITE)
		dark:SetAllPoints(f.page)
		local r, g, b = Style.Color("panel")
		dark:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0.95), CreateColor(r, g, b, 0))
		local head = Word(f.page, "flight", "muted", "LEFT")
		Put(head, f.page, 110, 178, "LEFT")
		head:SetText(L["On the way to"])
		f.to, f.time = Word(f.page, "flightBig", nil, "LEFT"), Word(f.page, "flight", nil, "LEFT")
		Put(f.to, f.page, 110, 248, "LEFT")
		Put(f.time, f.page, 110, 968, "LEFT")
		f.way, f.done = Flat(f.page, "BORDER", "ink", 0.2), Flat(f.page, "BORDER", "mana")
		f.way:SetSize(2, LAST - FIRST)
		f.done:SetSize(4, 1)
		Put(f.way, f.page, 122, FIRST, "TOP")
		Put(f.done, f.page, 122, FIRST, "TOP")
		f.glow = Shape(f.page, "BORDER", "glow", 110, "mana", 0.7)
		f.rows = {}
		for i = 1, MOST do
			f.rows[i] = { off = Shape(f.page, "ARTWORK", "dot", 16, "muted"), on = Shape(f.page, "ARTWORK", "dot", 24, "mana"), tick = Shape(f.page, "OVERLAY", "tick", 16, "night"),
				word = Word(f.page, "flight", nil, "LEFT") }
		end
	end,
	Start = function(f, own)
		f.list = {}
		for i, stop in ipairs(own.stops) do if i < MOST or i == #own.stops then f.list[#f.list + 1] = stop end end
		for i, row in ipairs(f.rows) do
			local stop = f.list[i]
			for _, piece in pairs(row) do piece:SetShown(stop ~= nil) end
			if stop then
				local y = Mix(FIRST, LAST, (i - 1) / (#f.list - 1))
				Put(row.off, f.page, 122, y)
				Put(row.on, f.page, 122, y)
				Put(row.tick, f.page, 122, y)
				Put(row.word, f.page, 160, y, "LEFT")
				row.word:SetText(stop.name)
			end
		end
	end,
	Draw = function(f, own)
		f:SetAlpha(own.v)
		Put(f.page, f, -560 * (1 - own.v), 0, "TOPLEFT")
		f.to:SetText(own.to)
		f.time:SetText(own.time)
		local at = FIRST
		for i, stop in ipairs(f.list) do
			local row, after = f.rows[i], f.list[i + 1]
			local on = own.p >= stop.at
			row.on:SetShown(on)
			row.tick:SetShown(on)
			row.off:SetShown(not on)
			row.word:SetAlpha((on or not after) and 1 or 0.55)
			if on and after then at = Mix(FIRST, LAST, (i - 1 + Clamp((own.p - stop.at) / math.max(0.001, after.at - stop.at))) / (#f.list - 1)) elseif on then at = LAST end
		end
		f.done:SetHeight(math.max(1, at - FIRST))
		Put(f.glow, f.page, 122, at)
	end,
}
