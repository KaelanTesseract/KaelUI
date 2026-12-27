-- The way to the quest, drawn on the minimap and on the world map: pearls of light, small arrows or a line, all running towards
-- the goal. The way itself comes from WayRoute.lua; without one it is the straight line, over the game's next step.
-- Both are frames of our own laid over the game's maps; nothing is given to the maps themselves.
local _, Q = ...
local K = KaelUI
local W = Q.way

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local MOST = 130
local LOOKS = { -- file, how large, how far apart, how fast it runs
	beads = { file = "way_bead", size = 9, gap = 11, pace = 11 },
	arrows = { file = "way_chevron", size = 12, gap = 13, pace = 14, turned = true },
	line = { file = "way_bead", size = 9, gap = 60, pace = 34, line = true },
}
local mini, world
W.trails = {}

local function DB() return K:GetDB("Way") end

local function Canvas(parent, level)
	local canvas = CreateFrame("Frame", nil, parent)
	canvas:SetAllPoints(parent)
	canvas:SetFrameLevel(level)
	canvas.pieces, canvas.lines = {}, {}
	canvas.points, canvas.spare, canvas.count = {}, {}, 0
	canvas.ring = canvas:CreateTexture(nil, "OVERLAY")
	canvas.ring:SetTexture(MEDIA .. "radar_ring")
	canvas.tip = canvas:CreateTexture(nil, "OVERLAY")
	canvas.tip:SetTexture(MEDIA .. "radar_me")
	canvas:Hide()
	return canvas
end

-- The part of a straight line that lies inside: a box, or a circle around the middle. As shares of its length, from and to.
local function Cut(area, x1, y1, x2, y2)
	local dx, dy, from, to = x2 - x1, y2 - y1, 0, 1
	if area.r then
		local a, b, c = dx * dx + dy * dy, x1 * dx + y1 * dy, x1 * x1 + y1 * y1 - area.r * area.r
		local root = b * b - a * c
		if a == 0 or root < 0 then return end
		root = math.sqrt(root)
		from, to = math.max(from, (-b - root) / a), math.min(to, (-b + root) / a)
	else
		for _, side in ipairs({ { -dx, x1 - area.left }, { dx, area.right - x1 }, { -dy, y1 - area.low }, { dy, area.top - y1 } }) do
			if side[1] == 0 then
				if side[2] < 0 then return end
			elseif side[1] < 0 then from = math.max(from, side[2] / side[1])
			else to = math.min(to, side[2] / side[1]) end
		end
	end
	if from < to then return from, to end
end

-- points: from oneself to the goal, on the canvas; unit: how large one of the screen's units is there; keep: so much is left free
-- around oneself.
local function Lay(canvas, look, points, area, unit, point, keep)
	local own = LOOKS[look]
	local r, g, b = W.Color()
	local whole, used, lines = 0, 0, 0
	for i = 2, #points do whole = whole + math.sqrt((points[i][1] - points[i - 1][1]) ^ 2 + (points[i][2] - points[i - 1][2]) ^ 2) end
	local gap = math.max(own.gap * unit, whole / MOST)
	local run = GetTime() * own.pace * unit % gap
	local begun, edge = 0, nil
	for i = 2, #points do
		local x1, y1, x2, y2 = points[i - 1][1], points[i - 1][2], points[i][1], points[i][2]
		local dx, dy = x2 - x1, y2 - y1
		local long = math.sqrt(dx * dx + dy * dy)
		local from, to = Cut(area, x1, y1, x2, y2)
		if from and long > 0 then
			from = math.max(from, (keep - begun) / long)
			local angle = math.atan2(-dx, dy)
			if to < 1 then edge = edge or { x1 + dx * to, y1 + dy * to, angle } end
			if own.line and from < to then
				lines = lines + 1
				local line = canvas.lines[lines]
				if not line then
					line = canvas:CreateLine(nil, "ARTWORK")
					line:SetTexture(MEDIA .. "way_line")
					canvas.lines[lines] = line
				end
				line:SetThickness(6 * unit)
				line:SetStartPoint(point, canvas, x1 + dx * from, y1 + dy * from)
				line:SetEndPoint(point, canvas, x1 + dx * to, y1 + dy * to)
				line:SetVertexColor(r, g, b, 0.85)
				line:Show()
			end
			local first = math.ceil((begun + from * long - run) / gap) * gap + run
			for at = first, begun + to * long, gap do
				used = used + 1
				local piece = canvas.pieces[used]
				if not piece then
					piece = canvas:CreateTexture(nil, "OVERLAY")
					canvas.pieces[used] = piece
				end
				if piece.file ~= own.file then
					piece.file = own.file
					piece:SetTexture(MEDIA .. own.file)
				end
				local part = (at - begun) / long
				piece:SetSize(own.size * unit, own.size * unit)
				piece:SetRotation(own.turned and angle or 0)
				piece:ClearAllPoints()
				piece:SetPoint("CENTER", canvas, point, x1 + dx * part, y1 + dy * part)
				piece:SetVertexColor(r, g, b, math.min((at - keep) / (gap * 2) + 0.15, 1))
				piece:Show()
			end
		end
		begun = begun + long
	end
	for i = used + 1, #canvas.pieces do canvas.pieces[i]:Hide() end
	for i = lines + 1, #canvas.lines do canvas.lines[i]:Hide() end
	-- The goal: a ring that breathes; if it lies beyond the edge, a tip there.
	local last = points[#points]
	local inside = Cut(area, last[1] - 0.01, last[2], last[1] + 0.01, last[2]) ~= nil
	local breath = 0.5 + 0.5 * math.sin(GetTime() * 3)
	canvas.ring:SetShown(inside)
	canvas.tip:SetShown(not inside and edge ~= nil)
	if inside then
		canvas.ring:SetSize((17 + 7 * breath) * unit, (17 + 7 * breath) * unit)
		canvas.ring:ClearAllPoints()
		canvas.ring:SetPoint("CENTER", canvas, point, last[1], last[2])
		canvas.ring:SetVertexColor(r, g, b, 1 - 0.55 * breath)
	elseif edge then
		canvas.tip:SetSize(13 * unit, 13 * unit)
		canvas.tip:ClearAllPoints()
		canvas.tip:SetPoint("CENTER", canvas, point, edge[1], edge[2])
		canvas.tip:SetRotation(edge[3])
		canvas.tip:SetVertexColor(r, g, b, 1)
	end
	canvas.used, canvas.straight = used, lines
	canvas:Show()
end

-- What lies ahead, one after the other: the way's points, the game's next step, the goal. (tell: handed north and west; true: enough.)
local function Each(it, tell)
	if it.points then
		for i = it.first, #it.points do
			if tell(it.points[i].n, it.points[i].w) then return end
		end
	end
	if not tell(it.next.n, it.next.w) and it.next ~= it and it.next.cont == it.cont then tell(it.n, it.w) end
end

-- (the same tables again and again: this is done each time the screen is drawn)
local function Add(canvas, x, y)
	local points, count = canvas.points, canvas.count + 1
	local one = canvas.spare[count] or { 0, 0 }
	canvas.spare[count] = one
	one[1], one[2] = x, y
	points[count], canvas.count = one, count
end
local function Begin(canvas, x, y)
	for i = canvas.count, 1, -1 do canvas.points[i] = nil end
	canvas.count = 0
	Add(canvas, x, y)
end

local function DrawMini(it, face, n, w)
	local look = DB().mini
	if not LOOKS[look] or not Minimap:IsVisible() then return mini and mini:Hide() end
	local radius = C_Minimap.GetViewRadius()
	if not radius or radius <= 0 then return end
	if not mini then
		mini = Canvas(Minimap, Minimap:GetFrameLevel() + 2)
		W.trails.mini = mini
	end
	local half = Minimap:GetWidth() / 2
	local scale = half / radius
	local c, s = 1, 0
	if C_CVar.GetCVarBool("rotateMinimap") then c, s = math.cos(face), math.sin(face) end
	Begin(mini, 0, 0)
	Each(it, function(north, west)
		local x, y = (w - west) * scale, (north - n) * scale
		Add(mini, x * c + y * s, y * c - x * s)
		return x * x + y * y > half * half * 4 -- (far outside: the rest cannot be seen)
	end)
	local rim = half - 6
	local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
	Lay(mini, look, mini.points, square and { left = -rim, right = rim, low = -rim, top = rim } or { r = rim }, 1, "CENTER", 9)
end

local function DrawWorld(it, n, w)
	local look, map = DB().map, WorldMapFrame
	local id = map and map:IsVisible() and map:GetMapID()
	local part = LOOKS[look] and not W.demo and id and W.Corners(id)
	if not part or part.cont ~= it.next.cont then return world and world:Hide() end
	local child = map.ScrollContainer.Child
	if not world then
		world = Canvas(child, 1900) -- (below the game's signs, which begin at 2000)
		W.trails.world = world
	end
	local wide, tall = child:GetWidth(), child:GetHeight()
	local zoom = child:GetScale()
	if wide <= 0 or zoom <= 0 then return end
	local function On(north, west) return (part.w - west) / part.wide * wide, (north - part.n) / part.tall * tall end
	Begin(world, On(n, w))
	Each(it, function(north, west) Add(world, On(north, west)) end)
	Lay(world, look, world.points, { left = 0, right = wide, low = -tall, top = 0 }, 1.25 / zoom, "TOPLEFT", 8 / zoom)
end

function W.DrawTrails(it, face, n, w)
	DrawMini(it, face, n, w)
	DrawWorld(it, n, w)
end
function W.HideTrails()
	if mini then mini:Hide() end
	if world then world:Hide() end
end
