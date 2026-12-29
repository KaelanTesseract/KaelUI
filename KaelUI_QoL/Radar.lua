-- The totem radar (shaman): where one's totems stand, how far each reaches, and who of the group is out of reach.
-- The game never says where a totem stands: it is where one stood when it was set. In dungeons and raids it does not say
-- where one is either: there it tells which totems stand, for how long,
-- and as far as can be told whether they reach one (RadarReach.lua).
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local _, class = UnitClass("player")
if class ~= "SHAMAN" then return end

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local ELEMENTS = { "fire", "earth", "water", "air" } -- (the game's numbers for the four places)
local TURNED = { math.pi / 4, -math.pi / 4, -math.pi * 3 / 4, math.pi * 3 / 4 } -- where each is set down, seen from the way one looks
local AWAY = 2 -- (so many yards from one's feet)
local REACH, LASTS = 30, 120 -- (while the game does not say)
local WIDE, DOT, ME, CELL = 190, 7, 15, 46
local CROWD, APART = 9, 17 -- (totems nearer than so many yards: one area for all of them, their signs so many units from its middle)
local MATES, OFTEN, DEMO = 4, 0.1, 16
local UNSURE = 0.4 -- (how faint a totem is that may be too far away)
local ROUNDS = 5 -- (seconds of the sonar's beam)
local PIECES, ARC, FROM = 20, 80, { 275, 5, 95, 185 } -- (the arcs at the rim: how finely they grow shorter, how long, where each starts)
-- ground: shape, colour, how strongly, how much wider than the radar; edge: the line at the rim; good: the area's colour while
-- one stands in it; fill, line: shape and how strongly; sign: how a totem looks
local LOOKS = {
	glass = { ground = { "radar_glass", "panel", 1, 1 }, edge = { "ink", 0.2 }, good = "cloud", fill = { "radar_area", 0.24 }, line = { "radar_ring", 0.55 }, sign = "round" },
	compass = { ground = { "radar_disc", "panel", 0.58, 1 }, good = "ink", fill = { "radar_disc", 0.05 }, line = { "radar_dash", 0.75 }, sign = "rhomb", winds = true },
	arcs = { ground = { "radar_disc", "panel", 0.68, 0.9 }, good = "ink", fill = { "radar_disc", 0.08 }, line = { "radar_ring", 0 }, sign = "dot", arcs = true },
	sonar = { ground = { "radar_disc", "deep", 0.88, 1 }, edge = { "sonar", 0.6 }, good = "rep", fill = { "radar_disc", 0.06 }, line = { "radar_ring", 0.8 }, sign = "light", beam = true },
	light = { ground = { "radar_shadow", "night", 0.7, 1.3 }, good = "cast", fill = { "radar_pool", 0.34 }, line = { "radar_ring", 0 }, sign = "bare" },
	row = { sign = "round" },
}
local SIGNS = { -- sizes: the ground, the rim, the glow behind, the element's own sign
	round = { back = 20, rim = 22, glyph = 13 }, rhomb = { back = 25, rim = 25, glyph = 12, shape = "radar_rhomb" },
	dot = { back = 11, full = true }, light = { back = 11, glow = 34, core = 4, full = true }, bare = { glow = 34, glyph = 19 },
}
local EXAMPLE = { 3599, 8071, 5675, 8512 }
local holder, stage
local totems = {} -- place -> { n, w, map, face, reach, id, ends, full, helps, group }: yards to the north and to the west
local learnt, last, cast = {}, {}, { at = -10 } -- place -> what was last read of a totem there; when it began
local GLYPH = { fire = "totem_fire", earth = "totem_earth", water = "totem_water", air = "totem_air" }
local entered, slow, demo, fighting = 0, 0, nil, false
Q.radar = { totems = totems }

local function DB() return K:GetDB("Radar") end
local function Look() return LOOKS[DB().look] and DB().look or "glass" end

-- ---- where ---------------------------------------------------------------------------------------------------------------
local function Plain(value) return not issecretvalue(value) and type(value) == "number" end

local function Where(unit)
	local n, w, _, map = UnitPosition(unit)
	if Plain(n) and Plain(w) and Plain(map) then return n, w, map end
end

local function Facing()
	local face = GetPlayerFacing()
	return Plain(face) and face or 0
end

-- "... party members within 20 yards ...", "... Gruppenmitglieder im Umkreis von 20 Metern ...": the reach, and whether it is for one's own.
-- (in all the game's languages)
local REACHES = { "(%d+)%s+yard", "(%d+)%s+meter", "(%d+)%s+m\195\168tre", "(%d+)%s+metr", "(%d+)%s*미터", "(%d+)%s*码", "(%d+)%s*碼", "(%d+)%s*м%f[^\128-\255]", "(%d+)%s*m%f[^%w\128-\255]" }
local MINUTES = { "(%d+)%s+min", "(%d+)%s*мин", "(%d+)%s*분", "(%d+)%s*分" }
local SECONDS = { "(%d+)%s+se[ckg]", "(%d+)%s*сек", "(%d+)%s*초", "(%d+)%s*秒", "(%d+)%s*s%f[^%w\128-\255]" }
local OWN = { "party", "group", "raid", "friend", "all[iy]", "gruppe", "verb\195\188ndet", "freundlich", "grupo", "grupp", "aliad", "alleat", "групп", "рейд", "союзн",
	"파티", "공격대", "아군", "小队", "小隊", "团队", "團隊", "友方", "盟友" }
local function Find(text, patterns)
	for _, pattern in ipairs(patterns) do
		local found = text:match(pattern)
		if found then return tonumber(found) end
	end
	return nil
end
local function ReadText(id)
	local text = C_Spell.GetSpellDescription(id)
	if issecretvalue(text) or not text then return end
	text = K.Lower((text:gsub("\194\160", " "):gsub("|4", "")))
	local reach = Find(text, REACHES)
	if not reach then return end
	local minutes, seconds = Find(text, MINUTES), Find(text, SECONDS)
	local lasts = minutes and minutes * 60 or seconds
	for _, own in ipairs(OWN) do
		if text:find(own) then return reach, true, lasts end
	end
	return reach, false, lasts
end
Q.radar.ReadText = ReadText

-- Totems set close together share an area: the smallest reach of those that help (an attacking totem need not reach anyone).
local function Group(all)
	for _, totem in pairs(all) do totem.group = nil end
	local groups = {}
	local function Take(totem, group)
		totem.group = group
		group[#group + 1] = totem
		for _, other in pairs(all) do
			if not other.group and other.n and other.map == totem.map and (other.n - totem.n) ^ 2 + (other.w - totem.w) ^ 2 < CROWD * CROWD then Take(other, group) end
		end
	end
	for slot = 1, #ELEMENTS do
		local totem = all[slot]
		if totem and totem.n and not totem.group then
			groups[#groups + 1] = { map = totem.map }
			Take(totem, groups[#groups])
		end
	end
	for _, group in ipairs(groups) do
		local helping = {}
		for _, totem in ipairs(group) do if totem.helps then helping[#helping + 1] = totem end end
		group.helps = #helping > 0
		if not group.helps then helping = group end
		group.n, group.w, group.reach = 0, 0, math.huge
		for _, totem in ipairs(helping) do
			group.n, group.w = group.n + totem.n / #helping, group.w + totem.w / #helping
			group.reach = math.min(group.reach, totem.reach)
		end
	end
	return groups
end

local areas = {}
local function Learn(slot, totem)
	if totem.read or not totem.id then return end
	local reach, helps, lasts = ReadText(totem.id)
	if not reach then return end
	totem.read, totem.reach, totem.helps = true, reach, helps
	if totem.guessed and lasts then totem.ends, totem.full, totem.guessed = totem.ends - totem.full + lasts, lasts, nil end
	learnt[slot] = { reach = reach, helps = helps, full = totem.full }
	areas = Group(totems)
end

local function Same(totem) -- (the same one again: its buff may stay)
	if totem.stood and totem.id and totem.stood.id == totem.id then totem.buff = totem.stood.buff end
end

-- old: it stood already when we came to know of it, where is not known.
local function SetDown(slot, id, start, lasts, old)
	local n, w, map
	if not old then n, w, map = Where("player") end
	local face, before = Facing() + TURNED[slot], learnt[slot]
	local stood = totems[slot]
	local told = Plain(lasts) and lasts > 0
	local full = told and lasts or before and before.full or LASTS
	if not Plain(id) then id = not old and GetTime() - cast.at < 0.5 and cast.id or nil end -- (hidden in a fight; what one has just cast is not)
	totems[slot] = { n = n and n + math.cos(face) * AWAY, w = n and w + math.sin(face) * AWAY, map = map, face = face, id = id, set = GetTime(), walked = not old and 0 or nil, guessed = not told,
		full = full, ends = (Plain(start) and start or GetTime()) + full, reach = before and before.reach or REACH, helps = not before or before.helps }
	totems[slot].stood = stood and { id = stood.id, buff = stood.buff }
	Same(totems[slot])
	Learn(slot, totems[slot])
end

local Decide
local function Changed(slot)
	if not slot or not ELEMENTS[slot] then return end
	if type(GetTotemDuration(slot)) == "nil" then
		totems[slot], last[slot] = nil, nil
	else
		local _, _, start, lasts, _, _, id = GetTotemInfo(slot)
		local fresh
		if issecretvalue(start) then fresh = GetTime() - entered > 2 -- (just after a loading screen these are old ones)
		else fresh = start ~= last[slot] last[slot] = start end
		if fresh then SetDown(slot, id, start, lasts) end
	end
	areas = Group(totems)
	Decide()
end

-- ---- drawing -------------------------------------------------------------------------------------------------------------
local function Round(parent, layer, shape, mask)
	local texture = parent:CreateTexture(nil, layer)
	texture:SetTexture(MEDIA .. shape)
	if mask then texture:AddMaskTexture(mask) end
	return texture
end

-- How a totem looks: its element's own sign on a small ground, a lit point, or the sign alone.
local function Sign(parent)
	local sign = CreateFrame("Frame", nil, parent)
	sign:SetSize(20, 20)
	sign.glow, sign.back = Round(sign, "BACKGROUND", "glow"), Round(sign, "BORDER", "radar_disc")
	sign.rim, sign.glyph, sign.core = Round(sign, "ARTWORK", "ring"), Round(sign, "OVERLAY", "dot"), Round(sign, "OVERLAY", "dot")
	for _, part in ipairs({ "glow", "back", "rim", "glyph", "core" }) do sign[part]:SetPoint("CENTER", sign, "CENTER", 0, 0) end
	return sign
end

local function Dress(sign, slot, kind, larger)
	local own = SIGNS[kind]
	for _, part in ipairs({ "glow", "back", "rim", "glyph", "core" }) do
		local size = (own[part] or 0) * (larger or 1)
		sign[part]:SetShown(size > 0)
		if size > 0 then sign[part]:SetSize(size, size) end
	end
	sign.back:SetTexture(MEDIA .. (own.shape or "radar_disc"))
	sign.rim:SetTexture(MEDIA .. (own.shape and own.shape .. "_line" or "ring"))
	sign.glyph:SetTexture(MEDIA .. GLYPH[ELEMENTS[slot]])
	sign.full = own.full
end

local function Tint(sign, color)
	local r, g, b = Style.Color(color)
	for part, strength in pairs({ glow = 0.6, rim = 1, glyph = 1 }) do sign[part]:SetVertexColor(r, g, b, strength) end
	if not sign.full then r, g, b = Style.Color("menu") end
	sign.back:SetVertexColor(r, g, b, sign.full and 1 or 0.92)
	r, g, b = Style.Color("ink")
	sign.core:SetVertexColor(r, g, b, 1)
end

-- On a circle, so many degrees clockwise from above.
local function At(region, degrees, far)
	region:ClearAllPoints()
	region:SetPoint("CENTER", stage, "CENTER", math.sin(math.rad(degrees)) * far, math.cos(math.rad(degrees)) * far)
end

local function Create()
	stage = CreateFrame("Frame", nil, holder)
	stage:SetAllPoints(holder)
	stage:Hide()
	local round = CreateFrame("Frame", nil, stage)
	round:SetAllPoints(stage)
	stage.round = round
	round.mask = round:CreateMaskTexture()
	round.mask:SetTexture(MEDIA .. "radar_disc", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	round.mask:SetPoint("CENTER", round, "CENTER", 0, 0)
	round.ground = Round(round, "BACKGROUND", "radar_disc")
	round.ground:SetPoint("CENTER", round, "CENTER", 0, 0)
	round.edge, round.grid = Round(round, "ARTWORK", "radar_ring"), Round(round, "BORDER", "radar_scale")
	round.beam, round.marks = Round(round, "BORDER", "radar_sweep"), Round(round, "ARTWORK", "radar_marks")
	for _, part in ipairs({ "edge", "grid", "beam", "marks" }) do round[part]:SetAllPoints(round) end
	round.areas, round.signs, round.mates, round.winds, round.arcs = {}, {}, {}, {}, {}
	for i = 1, #ELEMENTS do
		round.areas[i] = { fill = Round(round, "BORDER", "radar_disc", round.mask), line = Round(round, "ARTWORK", "radar_ring", round.mask) }
		round.signs[i] = Sign(round)
		local arc = { glyph = Round(round, "OVERLAY", GLYPH[ELEMENTS[i]]) }
		for n = 1, PIECES do
			local degrees = FROM[i] + (n - 0.5) * ARC / PIECES
			arc[n] = Round(round, "OVERLAY", "radar_piece")
			arc[n]:SetSize(8, 8)
			arc[n]:SetRotation(-math.rad(degrees))
			At(arc[n], degrees, WIDE / 2 - 2)
		end
		arc.glyph:SetSize(17, 17)
		At(arc.glyph, FROM[i] + ARC / 2, WIDE / 2 + 13)
		round.arcs[i] = arc
	end
	local top = CreateFrame("Frame", nil, round) -- (people lie over everything)
	top:SetAllPoints(round)
	top:SetFrameLevel(round:GetFrameLevel() + 6)
	for i, wind in ipairs({ "N", "E", "S", "W" }) do
		round.winds[i] = UI.Text(top, "tipSmall", i == 1 and "cast" or "muted")
		round.winds[i]:SetText(L[wind])
	end
	for i = 1, MATES do
		round.mates[i] = Round(top, "OVERLAY", "dot")
		round.mates[i]:SetSize(DOT, DOT)
	end
	round.me = Round(top, "OVERLAY", "radar_me")
	round.me:SetSize(ME, ME)
	round.me:SetPoint("CENTER", top, "CENTER", 0, 0)
	local plate = CreateFrame("Frame", nil, top) -- (how far away one is)
	plate:SetSize(48, 21)
	plate:SetPoint("TOP", stage, "BOTTOM", 0, -6)
	plate.back = UI.Shape(plate, "BACKGROUND", "pill")
	plate.back:SetAllPoints(plate)
	plate.text = UI.Text(plate, "note", "bad")
	plate.text:SetPoint("CENTER", plate, "CENTER", 0, 0)
	stage.plate = plate
	stage.cells = {}
	for slot = 1, #ELEMENTS do
		local cell = CreateFrame("Frame", nil, stage)
		cell:SetSize(CELL, CELL)
		cell.sign = Sign(cell)
		cell.sign:SetPoint("CENTER", cell, "TOP", 0, -15)
		cell.arrow = Round(cell, "ARTWORK", "radar_me")
		cell.arrow:SetSize(13, 13)
		cell.arrow:SetPoint("TOPRIGHT", cell, "TOP", -3, -36)
		cell.yards = UI.Text(cell, "note")
		cell.yards:SetPoint("LEFT", cell.arrow, "RIGHT", 4, 0)
		Dress(cell.sign, slot, "round", 1.4)
		stage.cells[slot] = cell
	end
	stage:SetScript("OnUpdate", function(_, elapsed) K.Safe(Q.RadarStep, elapsed) end)
	Q.radar.stage = stage
end

local function Color(texture, color, strength)
	local r, g, b = Style.Color(color)
	texture:SetVertexColor(r, g, b, strength)
end

local function Paint(blind)
	local look = LOOKS[Look()]
	stage.blind = blind
	for slot = 1, #ELEMENTS do
		stage.round.signs[slot]:SetAlpha(1)
		stage.cells[slot].sign:SetAlpha(1)
	end
	local round = stage.round
	round:SetShown(look.ground ~= nil)
	for _, cell in ipairs(stage.cells) do cell:Hide() end
	if not look.ground then return end
	local shape, color, strength, wider = unpack(look.ground)
	round.ground:SetTexture(MEDIA .. shape)
	round.ground:SetSize(WIDE * wider, WIDE * wider)
	round.mask:SetSize(WIDE * wider, WIDE * wider)
	Color(round.ground, color, strength)
	round.edge:SetShown(look.edge ~= nil)
	if look.edge then Color(round.edge, look.edge[1], look.edge[2]) end
	for part, own in pairs({ grid = { look.beam, "sonar", 0.24 }, beam = { look.beam, "sonar", 1 }, marks = { look.winds and not blind, "ink", 0.9 } }) do
		round[part]:SetShown(own[1] == true)
		Color(round[part], own[2], own[3])
	end
	for _, wind in ipairs(round.winds) do wind:SetShown(look.winds == true and not blind) end
	Color(round.me, "ink", 1)
	round.me:SetShown(not blind)
	Color(stage.plate.back, "menu", 0.95)
	for i = 1, #ELEMENTS do
		round.areas[i].fill:SetTexture(MEDIA .. look.fill[1])
		round.areas[i].line:SetTexture(MEDIA .. look.line[1])
		Dress(round.signs[i], i, look.sign)
		local arc = round.arcs[i]
		arc.lit = nil
		arc.glyph:SetShown(look.arcs == true)
		for _, piece in ipairs(arc) do piece:SetShown(look.arcs == true or blind) end
	end
end

-- Yards to the north and west of oneself, as units to the right and up.
local function Turn(n, w, face)
	return n * math.sin(face) - w * math.cos(face), n * math.cos(face) + w * math.sin(face)
end

local function Put(region, x, y, rim)
	local far = math.sqrt(x * x + y * y)
	if far > rim then x, y = x * rim / far, y * rim / far end
	region:ClearAllPoints()
	region:SetPoint("CENTER", stage, "CENTER", x, y)
	return far <= rim
end

-- What is left of a totem's time, at the rim.
local function DrawArc(arc, slot, totem, blind)
	local lit = totem and math.ceil(math.max(0, math.min(1, (totem.ends - GetTime()) / totem.full)) * PIECES) or 0
	local far = totem and totem.helps
	if blind then far = far and totem.near == false else far = far and not totem.inside end
	local color = far and "bad" or ELEMENTS[slot]
	if arc.lit == lit and arc.color == color then return end
	arc.lit, arc.color = lit, color
	Color(arc.glyph, color, totem and 1 or 0.3)
	for n, piece in ipairs(arc) do Color(piece, n <= lit and color or "ink", n <= lit and 1 or 0.14) end
end

local function DrawRound(all, groups, n, w, map, face)
	local look, round, db = LOOKS[Look()], stage.round, DB()
	local turn = db.turns and face or 0
	local unit = WIDE / 2 / db.yards
	for i, area in ipairs(round.areas) do
		local group = groups[i]
		local there = db.reach and group ~= nil and group.map == map
		area.fill:SetShown(there)
		area.line:SetShown(there)
		if there then
			local x, y = Turn((group.n - n) * unit, (group.w - w) * unit, turn)
			local color = (group.inside or not group.helps) and look.good or "bad"
			for part, own in pairs({ fill = look.fill, line = look.line }) do
				local texture = area[part]
				texture:SetSize(group.reach * unit * 2, group.reach * unit * 2)
				texture:ClearAllPoints()
				texture:SetPoint("CENTER", stage, "CENTER", x, y)
				Color(texture, color, own[2])
			end
		end
	end
	for slot, sign in ipairs(round.signs) do
		local totem = all[slot]
		local there = totem ~= nil and totem.n ~= nil and totem.map == map
		sign:SetShown(there)
		if there then
			local group = totem.group
			local x, y
			if #group > 1 then
				x, y = Turn((group.n - n) * unit, (group.w - w) * unit, turn)
				local dx, dy = Turn(math.cos(totem.face) * APART, math.sin(totem.face) * APART, turn)
				x, y = x + dx, y + dy
			else
				x, y = Turn((totem.n - n) * unit, (totem.w - w) * unit, turn)
			end
			Put(sign, x, y, WIDE / 2 - 4)
			Tint(sign, ELEMENTS[slot])
		end
		if look.arcs then DrawArc(round.arcs[slot], slot, there and totem or nil) end
	end
	round.me:SetRotation(db.turns and 0 or face)
	if look.beam then round.beam:SetRotation(-GetTime() % ROUNDS / ROUNDS * 2 * math.pi) end
	if look.winds then
		round.marks:SetRotation(-turn)
		for i, wind in ipairs(round.winds) do At(wind, math.deg(turn) + (i - 1) * 90, WIDE / 2 - 17) end
	end
end

local function LineUp(shown)
	for i, cell in ipairs(shown) do
		cell:ClearAllPoints()
		cell:SetPoint("CENTER", stage, "CENTER", (i - (#shown + 1) / 2) * CELL, 0)
	end
end

-- Where the game does not say where one is: the totems that stand, each at its own side, and what is left of their time.
local function DrawBlind()
	local round, shown = stage.round, {}
	for slot = 1, #ELEMENTS do
		local totem, cell, sign = totems[slot], stage.cells[slot], round.signs[slot]
		local there = totem ~= nil
		local far, dim = there and totem.helps and totem.near == false, there and totem.helps and totem.near == nil and DB().ask
		cell.sign:SetAlpha(dim and UNSURE or 1)
		sign:SetAlpha(dim and UNSURE or 1)
		if Look() == "row" then
			cell:SetShown(there)
			if there then
				shown[#shown + 1] = cell
				local left = math.max(0, totem.ends - GetTime())
				cell.arrow:Hide()
				Tint(cell.sign, far and "bad" or ELEMENTS[slot])
				cell.yards:SetText(left >= 60 and ("%d:%02d"):format(left / 60, left % 60) or ("%d"):format(left))
				cell.yards:SetTextColor(Style.Color(far and "bad" or "ink"))
			end
		else
			sign:SetShown(there)
			if there then
				Tint(sign, far and "bad" or ELEMENTS[slot])
				Put(sign, -math.sin(TURNED[slot]) * 42, math.cos(TURNED[slot]) * 42, WIDE)
			end
			round.areas[slot].fill:Hide()
			round.areas[slot].line:Hide()
			round.mates[slot]:Hide()
			DrawArc(round.arcs[slot], slot, totem, true)
		end
	end
	LineUp(shown)
	stage.plate:Hide()
	if LOOKS[Look()].beam then round.beam:SetRotation(-GetTime() % ROUNDS / ROUNDS * 2 * math.pi) end
end

local function DrawRow(all, n, w, map, face)
	local shown = {}
	stage.plate:Hide()
	for slot, cell in ipairs(stage.cells) do
		local totem = all[slot]
		local there = totem ~= nil and totem.n ~= nil and totem.map == map
		cell:SetShown(there)
		cell.arrow:SetShown(there)
		if there then
			shown[#shown + 1] = cell
			local good = totem.inside or not totem.helps
			local x, y = Turn(totem.n - n, totem.w - w, face)
			Tint(cell.sign, ELEMENTS[slot])
			cell.arrow:SetRotation(math.atan2(-x, y))
			Color(cell.arrow, good and "soft" or "bad", 1)
			cell.yards:SetText(("%d"):format(totem.far + 0.5))
			cell.yards:SetTextColor(Style.Color(good and "ink" or "bad"))
		end
	end
	LineUp(shown)
end

-- The group: bright while every totem that helps reaches them.
local function DrawMates(all, n, w, map, face)
	local unit, turn, show = WIDE / 2 / DB().yards, DB().turns and face or 0, DB().mates
	for i, dot in ipairs(stage.round.mates) do
		local one, mn, mw, mmap, file = "party" .. i, nil, nil, nil, nil
		if demo then
			local spot = demo.mates[i]
			mn, mw, mmap, file = spot[1], spot[2], map, spot[3]
		elseif show and UnitExists(one) then
			mn, mw, mmap = Where(one)
			file = select(2, UnitClass(one))
		end
		local there = show and mn ~= nil and mmap == map
		dot:SetShown(there)
		if there then
			local inside = true
			for _, totem in pairs(all) do
				if totem.helps and totem.n and totem.map == map and (totem.n - mn) ^ 2 + (totem.w - mw) ^ 2 > totem.reach ^ 2 then inside = false end
			end
			local color = not issecretvalue(file) and file and RAID_CLASS_COLORS[file]
			local r, g, b = Style.Color("ink")
			if color then r, g, b = color.r, color.g, color.b end
			local x, y = Turn((mn - n) * unit, (mw - w) * unit, turn)
			local near = Put(dot, x, y, WIDE / 2 - DOT / 2)
			dot:SetVertexColor(r, g, b, inside and 1 or near and 0.4 or 0.25)
		end
	end
end

-- ---- the example: a walk away from four totems and back -----------------------------------------------------------------
local function DemoStep(elapsed)
	demo.t = demo.t + elapsed
	local a = demo.t / DEMO * 2 * math.pi
	return 19 * (1 - math.cos(a)), 11 * math.sin(a), 0, (0.5 * math.sin(a) + 2 * math.pi) % (2 * math.pi)
end

function K:ShowRadarExample()
	if not holder then return end
	demo = { t = 0, totems = {}, mates = { { 15, 12, "WARRIOR" }, { -16, 5, "PRIEST" }, { 6, -18, "MAGE" }, { -34, 15, "ROGUE" } } }
	for slot, id in ipairs(EXAMPLE) do
		local face = TURNED[slot]
		local reach, helps = ReadText(id)
		demo.totems[slot] = { n = math.cos(face) * AWAY, w = math.sin(face) * AWAY, map = 0, face = face, reach = reach or REACH, helps = helps ~= false,
			full = 40, ends = GetTime() + 12 + slot * 6 }
	end
	demo.areas = Group(demo.totems)
	Q.radar.demo = demo
	Decide()
end

-- ---- every picture -------------------------------------------------------------------------------------------------------
function Q.RadarStep(elapsed)
	local n, w, map, face
	if demo and demo.t + elapsed >= DEMO then
		demo = nil
		return Decide()
	end
	if demo then n, w, map, face = DemoStep(elapsed) else n, w, map = Where("player") face = Facing() end
	local blind = n == nil
	if blind ~= stage.blind then return Decide() end -- (one went in, or came out)
	if blind then
		for slot, totem in pairs(totems) do Learn(slot, totem) end
		if DB().ask then
			Q.radarReach.Walk(totems, elapsed)
			slow = slow - elapsed
			if slow <= 0 then
				slow = OFTEN * 2
				Q.radarReach.Look(totems)
			end
		end
		return DrawBlind()
	end
	local all, far = demo and demo.totems or totems, 0
	for slot, totem in pairs(all) do
		if not demo then Learn(slot, totem) end
		if totem.n then
			totem.far = math.sqrt((totem.n - n) ^ 2 + (totem.w - w) ^ 2)
			totem.inside = totem.far <= totem.reach
		end
	end
	local groups = demo and demo.areas or areas
	for _, group in ipairs(groups) do
		local away = math.sqrt((group.n - n) ^ 2 + (group.w - w) ^ 2)
		group.inside = away <= group.reach
		if group.helps and not group.inside and group.map == map then far = math.max(far, away) end
		for _, totem in ipairs(group) do if totem.reach == group.reach then totem.inside = group.inside end end -- (as the area shows it)
	end
	slow = slow - elapsed
	local due = slow <= 0
	if due then
		slow = OFTEN
		if not demo and DB().ask then Q.radarReach.Look(totems) end -- (what is learnt here serves in dungeons)
	end
	if Look() == "row" then return DrawRow(all, n, w, map, face) end
	DrawRound(all, groups, n, w, map, face)
	stage.plate:SetShown(far > 0)
	if far > 0 then stage.plate.text:SetText(L["%d yd"]:format(far + 0.5)) end
	if due then DrawMates(all, n, w, map, face) end
end

function Decide()
	if not holder then return end
	local db = DB()
	local blind = not demo and Where("player") == nil
	local stands = false
	for _, totem in pairs(totems) do stands = stands or blind or totem.n ~= nil end
	local want = demo ~= nil or db.on and (not blind or db.inside) and (db.when == "always" or stands or db.when == "fight" and fighting)
	if not want then
		if stage then stage:Hide() end
		return
	end
	if not stage then Create() end
	Paint(blind)
	slow = 0
	stage:Show()
	Q.RadarStep(0)
end

-- ---- the module ----------------------------------------------------------------------------------------------------------
Q.On("PLAYER_TOTEM_UPDATE", nil, Changed)
Q.On("PLAYER_ENTERING_WORLD", nil, function()
	entered = GetTime()
	for slot in ipairs(ELEMENTS) do -- (where those standing were set is not known any more, unless we saw it)
		if type(GetTotemDuration(slot)) == "nil" then
			totems[slot], last[slot] = nil, nil
			areas = Group(totems)
		else
			local _, _, start, lasts, _, _, id = GetTotemInfo(slot)
			if not issecretvalue(start) then last[slot] = start end
			if not totems[slot] then SetDown(slot, id, start, lasts, true) end
		end
	end
	Q.radarReach.Auras(true)
	Q.radarReach.Undo()
	Decide()
end)
for event, now in pairs({ PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = false }) do
	Q.On(event, nil, function()
		fighting = now
		Decide()
	end)
end

K:RegisterModule("Radar", {
	defaults = { on = true, look = "glass", when = "totems", yards = 40, turns = true, reach = true, mates = true, inside = true, ask = true, size = 1 },
	OnEnable = function()
		if not LOOKS[DB().look] then DB().look = "glass" end -- (the first three are gone)
		holder = CreateFrame("Frame", nil, UIParent)
		holder:SetSize(WIDE, WIDE)
		holder:SetFrameStrata("LOW")
		Q.radar.holder = holder
		holder:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		holder:RegisterUnitEvent("UNIT_AURA", "player")
		holder:SetScript("OnEvent", function(_, event, _, _, id)
			if event == "UNIT_AURA" then return K.Safe(Q.radarReach.Auras) end
			if not Plain(id) then return end
			cast.id, cast.at = id, GetTime()
			for _, totem in pairs(totems) do if not totem.id and cast.at - totem.set < 0.5 then
				totem.id = id
				Same(totem)
			end end
		end)
		K:RegisterMover(holder, "radar", L["Totem radar"], { "CENTER", "CENTER", 560, -250 }, function() return DB().size end)
	end,
	OnStyle = function() K:RedrawRadar() end,
})

function K:RedrawRadar()
	if not holder then return end
	K:NudgePosition("radar", 0, 0)
	for _, totem in pairs(totems) do if not DB().ask then totem.near = nil end end
	Decide()
end
