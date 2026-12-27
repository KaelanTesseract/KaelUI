-- What being away looks like. Each view is built once, for a screen `w` wide and 1080 high. Words is told once a second (minutes,
-- away, clock, place, zone, weekday, evening, whispers, last), Draw every frame (t = seconds since it began, v = how far it is faded in).
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style
local D = Q.draw
local Put, Flat, Word, Line, Span, Some = D.Put, D.Flat, D.Word, D.Line, D.Span, D.Some

local H = 1080
local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local VIEW = 0.5 -- (how wide the camera sees, in radians: narrow, so that nothing is bent)
local V = {}
Q.AWAY = V

-- ---- pieces -------------------------------------------------------------------------------------------------------------
local function Picture(f, layer, name, level)
	local picture = f:CreateTexture(nil, layer, nil, level)
	picture:SetTexture(MEDIA .. name)
	return picture
end

local function Glow(f, layer, wide, high, r, g, b)
	local glow = Picture(f, layer, "glow")
	glow:SetSize(wide, high)
	glow:SetBlendMode("ADD")
	glow:SetVertexColor(r, g, b, 1)
	return glow
end

local function Layer(f, above)
	local layer = CreateFrame("Frame", nil, f)
	layer:SetAllPoints(f)
	layer:SetFrameLevel(f:GetFrameLevel() + above)
	return layer
end

local function Shade(f, w, high, alpha)
	local dark = f:CreateTexture(nil, "BACKGROUND")
	dark:SetTexture("Interface\\Buttons\\WHITE8X8")
	dark:SetSize(w, high)
	dark:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
	dark:SetGradient("VERTICAL", CreateColor(0.03, 0.035, 0.045, alpha), CreateColor(0.03, 0.035, 0.045, 0))
end

-- The whispers since then: a small light and how many, or who said what.
local function News(f, x, y, right)
	local news = CreateFrame("Frame", nil, f)
	news:SetAllPoints(f)
	news.light = Glow(news, "ARTWORK", 34, 34, 0.49, 0.71, 0.9)
	news.dot = D.Shape(news, "OVERLAY", "dot", 9, "water")
	news.count, news.what = Word(news, "awayNote", "ink", "LEFT", "regular"), Word(news, "awayNote", "muted", "LEFT")
	if right then
		Put(news.count, f, x, y, "RIGHT")
		news.count:SetJustifyH("RIGHT")
		news.dot:SetPoint("RIGHT", news.count, "LEFT", -14, 0)
	else
		Put(news.dot, f, x + 5, y)
		Put(news.count, f, x + 26, y, "LEFT")
	end
	news.light:SetPoint("CENTER", news.dot, "CENTER", 0, 0)
	news.what:SetPoint("LEFT", news.count, "RIGHT", 16, 0)
	news.what:SetWidth(900)
	function news.Tell(own, words)
		news:SetShown(own.whispers > 0)
		news.count:SetText(own.whispers == 1 and L["1 new whisper"] or L["%d new whispers"]:format(own.whispers))
		news.what:SetShown(words and own.last ~= nil)
		if words and own.last then news.what:SetText(own.last[1] .. ": " .. own.last[2]) end
	end
	return news
end

-- The character itself, as the game draws it. tall: how high it is to be on the screen, feet: how far down they are, x: its middle.
local function Person(f, x, feet, tall, wide, yaw)
	local scene = CreateFrame("ModelScene", nil, f)
	local high = tall * 1.5 -- (room for ears, staffs and wings)
	scene:SetSize(wide, high)
	scene:SetPoint("BOTTOM", f, "TOPLEFT", x, -feet - tall * 0.12)
	scene:EnableMouse(false)
	scene:SetCameraFieldOfView(VIEW)
	scene:SetCameraNearClip(0.05)
	scene:SetLightVisible(true)
	local actor = scene:CreateActor()
	function scene.Take()
		scene.there = nil
		scene:SetAlpha(0)
		actor:ClearModel()
		actor:SetModelByUnit("player", true) -- (its weapons put away)
	end
	-- It is there a moment after it was asked for; only then its size is known.
	function scene.Fit(t)
		if scene.there then return scene:SetAlpha(Q.Ease((t - scene.there) / 0.8)) end
		if not actor:IsLoaded() then return end
		local low, top = actor:GetActiveBoundingBox()
		local bottom, head
		if type(low) == "table" then bottom, head = low.z, top.z else bottom, head = select(3, actor:GetActiveBoundingBox()), select(6, actor:GetActiveBoundingBox()) end
		if issecretvalue(bottom) or issecretvalue(head) or not bottom or not head or head - bottom <= 0.1 then
			if t < 3 then return end
			bottom, head = 0, 2.1
		end
		local size = head - bottom
		local shape, sight = wide / high, size * high / tall
		local away = sight / 2 * math.sqrt(1 + shape * shape) / math.tan(VIEW / 2)
		actor:SetPosition(0, 0, 0)
		actor:SetYaw(yaw)
		scene:SetCameraFarClip(away * 4)
		scene:SetCameraOrientationByYawPitchRoll(math.pi, 0, 0)
		scene:SetCameraPosition(away, 0, bottom + sight / 2 - size * 0.12)
		scene.there = t
	end
	return scene
end

-- Light as in a studio: from the front, a little from the left.
local function Lit(scene)
	scene:SetLightDirection(-0.75, 0.45, -0.5)
	scene:SetLightAmbientColor(0.5, 0.53, 0.6)
	scene:SetLightDiffuseColor(0.95, 0.93, 0.9)
end

local function Sky(f, w, turned, much)
	local sky = Picture(f, "BACKGROUND", "away_sky", -8)
	sky:SetAllPoints(f)
	if turned then sky:SetTexCoord(1, 0, 0, 1) end
	sky:SetVertexColor(much, much, much, 1)
	f.stars = {} -- (a few that twinkle)
	for i = 1, 26 do
		local star = Glow(f, "BORDER", 9, 9, 0.85, 0.92, 1)
		Put(star, f, Some(i) * w, Some(i + 60) * 520)
		f.stars[i] = star
	end
end
local function Twinkle(f, t)
	for i, star in ipairs(f.stars) do star:SetAlpha(0.25 + 0.6 * math.max(0, math.sin(t * (0.5 + Some(i + 9)) + i * 2.4)) ^ 3) end
end

-- ---- by the fire ------------------------------------------------------------------------------------------------------------
-- A camp of the game's own models, seen by one camera that stands at eye level, looks straight ahead and never moves; so the ground,
-- which is a picture, fits below them. Places: how far away, how far to the right, turned by, size. (media/ui/away_ground and
-- away_light were painted for just these.)
local EYE, SIGHT = 1.49, math.tan(0.31) -- (above the ground; half of what is seen upwards, a step away)
-- (Not 1094530, a slim pine: the game draws its needles black here. Not the fire 987238: its smoke puffs far too fast.)
local TREES = { { 1092882, 13, -5.6, 3.4, 0.25 }, { 1092882, 15.5, -3.7, 1.4, 0.25 }, { 1093797, 19, -6.6, 2.2, 0.30 }, { 1093964, 22, -1.9, 0.8, 0.27 }, { 1093797, 26, -4.4, 3, 0.27 },
	{ 1093797, 24, 1.6, 4, 0.27 }, { 1093964, 19, 3.4, 1, 0.26 }, { 1092882, 17, 5.6, 5, 0.28 }, { 1093964, 12.5, 5.3, 2.6, 0.25 }, { 1093964, 28, 0.2, 2, 0.29 },
	{ 1092882, 29, 6.4, 0.3, 0.31 }, { 1093797, 30, -8.6, 1.2, 0.32 }, { 1093797, 30, 9.2, 4.4, 0.3 } }
local CAMP = { { 1101720, 10.5, 4.35, 2.5, 0.42 }, { 943640, 7.3, 2.75, 0.35, 1.7 }, { 1101697, 8.6, 4.1, 1.2, 0.55 } } -- a tent, a log, a bedroll
local FIRE = { { 189705, 5.9, 1.80, 0.6, 0.42 } }
local SEAT = { nil, 6.1, 0.62, 0.7, 1 } -- (the character: turned to the fire, as large as it is)
local SITS = 97 -- (the number of the pose /sit ends in; every people has it)
local SPARKS = 16

local function Camp(f, w, above, things)
	local scene = CreateFrame("ModelScene", nil, f)
	scene:SetAllPoints(f)
	scene:SetFrameLevel(f:GetFrameLevel() + above)
	scene:EnableMouse(false)
	scene:SetCameraFieldOfView(2 * math.atan(SIGHT * math.sqrt(1 + (w / H) ^ 2))) -- (told from corner to corner)
	scene:SetCameraNearClip(0.1)
	scene:SetCameraFarClip(120)
	scene:SetCameraOrientationByYawPitchRoll(math.pi, 0, 0)
	scene:SetCameraPosition(0, 0, EYE)
	scene:SetLightVisible(true)
	scene:SetAlpha(0)
	scene.actors = {}
	function scene.Place(actor, thing)
		local size = thing[5]
		actor:SetScale(size)
		actor:SetPosition(-thing[2] / size, thing[3] / size, 0) -- (the game multiplies the place by the size)
		actor:SetYaw(thing[4])
	end
	for i, thing in ipairs(things) do
		local actor = scene:CreateActor()
		actor:SetModelByFileID(thing[1], true)
		scene.Place(actor, thing)
		scene.actors[i] = actor
	end
	-- All of it appears together, once it is there; what takes too long comes later.
	function scene.Fade(t)
		if not scene.there then
			local all = true
			for _, actor in ipairs(scene.actors) do all = all and actor:IsLoaded() end
			if not all and t < 4 then return end
			scene.there = t
		end
		scene:SetAlpha(Q.Ease((t - scene.there) / 0.9))
	end
	return scene
end

V.fire = {
	Build = function(f, w)
		Sky(f, w, false, 0.95)
		local wide = math.max(2048, w)
		local ground = Picture(f, "ARTWORK", "away_ground")
		ground:SetSize(wide, 544)
		ground:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
		f.trees = Camp(f, w, 1, TREES)
		f.trees:SetLightDirection(-0.35, 0.5, -0.75) -- (the moon)
		f.trees:SetLightAmbientColor(0.10, 0.15, 0.25)
		f.trees:SetLightDiffuseColor(0.22, 0.33, 0.55)
		for _, tree in ipairs(f.trees.actors) do tree:SetDesaturation(0.6) end -- (at night there is little colour)
		f.trees:SetFogColor(0.052, 0.070, 0.105)
		f.trees:SetFogNear(11)
		f.trees:SetFogFar(41)
		local glow = Layer(f, 2)
		f.x, f.y = w / 2 + 1.8 / 5.9 * H / 2 / SIGHT, H / 2 + EYE / 5.9 * H / 2 / SIGHT
		f.light, f.air = Picture(glow, "ARTWORK", "away_light"), Glow(glow, "OVERLAY", 1150, 1000, 1, 0.42, 0.14)
		f.light:SetBlendMode("ADD")
		f.light:SetSize(wide, 544)
		f.light:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
		Put(f.air, f, f.x, f.y - 110)
		f.camp = Camp(f, w, 3, CAMP)
		f.camp:SetLightDirection(-0.25, 0.75, -0.5) -- (from the fire: it is on their left)
		f.camp:SetLightAmbientColor(0.22, 0.24, 0.32)
		f.person = Camp(f, w, 4, {})
		f.person.actors[1] = f.person:CreateActor()
		f.person:SetLightDirection(-0.35, -0.85, 0.05) -- (and on the character's right)
		f.person:SetLightAmbientColor(0.34, 0.37, 0.48)
		f.fire = Camp(f, w, 5, FIRE)
		f.fire:SetLightDirection(-0.5, 0, -0.85)
		f.fire:SetLightAmbientColor(0.42, 0.38, 0.40)
		local front = Layer(f, 6)
		f.sparks = {}
		for i = 1, SPARKS do f.sparks[i] = Glow(front, "OVERLAY", 8, 8, 1, 0.66, 0.3) end
		f.clock, f.away, f.where = Word(front, "awayClock", "ink", "LEFT", "extralight"), Word(front, "awayLine", "ink", "LEFT"), Word(front, "awayNote", "soft", "LEFT")
		Put(f.clock, f, 118, 210, "LEFT")
		Put(f.away, f, 128, 338, "LEFT")
		Put(f.where, f, 128, 382, "LEFT")
		f.news = News(front, 128, 975)
	end,
	Start = function(f)
		local actor = f.person.actors[1]
		f.person.there = nil
		f.person:SetAlpha(0)
		actor:ClearModel()
		actor:SetModelByUnit("player", true) -- (its weapons put away)
		f.person.Place(actor, SEAT)
		f.person.sits = nil
	end,
	Words = function(f, own)
		f.clock:SetText(own.clock)
		f.away:SetText(own.minutes < 2 and L["Just sat down by the fire"] or L["By the fire for %d minutes"]:format(own.minutes))
		f.where:SetText(own.place .. ", " .. own.weekday)
		f.news.Tell(own, true)
	end,
	Draw = function(f, own)
		local t = own.t
		Twinkle(f, t)
		if not f.person.sits and f.person.actors[1]:IsLoaded() then -- (a model takes a pose only once it is there)
			f.person.sits = true
			f.person.actors[1]:SetAnimation(SITS)
		end
		for _, key in ipairs({ "trees", "camp", "person", "fire" }) do f[key].Fade(t) end
		local flicker = 0.86 + 0.07 * math.sin(t * 7.3) + 0.05 * math.sin(t * 12.9 + 1) + 0.05 * math.sin(t * 3.1)
		f.camp:SetLightDiffuseColor(0.95 * flicker, 0.59 * flicker, 0.31 * flicker)
		f.person:SetLightDiffuseColor(1.05 * flicker, 0.68 * flicker, 0.40 * flicker)
		f.fire:SetLightDiffuseColor(1.0 * flicker, 0.66 * flicker, 0.4 * flicker)
		f.light:SetAlpha(flicker)
		f.air:SetAlpha(0.24 * flicker)
		for i, spark in ipairs(f.sparks) do
			local turn = t / (2.8 + 2.6 * Some(i)) + Some(i + 80)
			local p, n = turn % 1, math.floor(turn)
			local x = (Some(i + n * 13) * 2 - 1) * (22 + 80 * p) + 22 * math.sin(p * 7 + i) * p
			Put(spark, f, f.x + x, f.y - 90 - 460 * p)
			local size = 5 + 6 * Some(i + 40)
			spark:SetSize(size, size)
			spark:SetAlpha((1 - p) * math.min(1, p * 8))
		end
	end,
}

-- ---- the cover ---------------------------------------------------------------------------------------------------------------
local DIGITS = { -640, -285, 285, 640 }
V.cover = {
	Build = function(f, w)
		Picture(f, "BACKGROUND", "away_studio", -8):SetAllPoints(f)
		f.digits = {}
		for i, x in ipairs(DIGITS) do
			f.digits[i] = f:CreateTexture(nil, "ARTWORK")
			f.digits[i]:SetSize(372, 744)
			Put(f.digits[i], f, w / 2 + x, 545)
		end
		f.person = Person(f, w / 2, 1035, 880, 1100, 0.2)
		f.person:SetFrameLevel(f:GetFrameLevel() + 2)
		Lit(f.person)
		local front = Layer(f, 3)
		Shade(front, w, 340, 0.96)
		f.name, f.kind, f.away = Word(front, "flightBig", "ink", "LEFT"), Word(front, "awayNote", "soft", "LEFT"), Word(front, "awayLine", "ink", "RIGHT")
		Put(f.name, f, 96, 930, "LEFT")
		Put(f.kind, f, 98, 990, "LEFT")
		Put(f.away, f, w - 96, 938, "RIGHT")
		f.news = News(front, w - 96, 990, true)
	end,
	Start = function(f)
		f.person.Take()
		local name, family = UnitName("player")
		f.name:SetText(family and family ~= "" and name .. " " .. family or name)
		f.kind:SetText(L["%s, level %d"]:format((UnitClass("player")), UnitLevel("player")))
	end,
	Words = function(f, own)
		local i = 0
		for digit in own.clock:gmatch("%d") do
			i = i + 1
			f.digits[i]:SetTexture(MEDIA .. "away_" .. digit)
		end
		f.away:SetText(own.away)
		f.news.Tell(own)
	end,
	Draw = function(f, own)
		f.person.Fit(own.t)
		for _, digit in ipairs(f.digits) do digit:SetAlpha(Q.Ease(own.t / 2.5)) end
	end,
}

-- ---- the ghost wolf among the stars --------------------------------------------------------------------------------------------------
local WOLF = { { 80, 6 }, { 83, 11 }, { 74, 17 }, { 79, 21 }, { 72, 27 }, { 69, 37 }, { 69, 49 }, { 68, 62 }, { 62, 77 }, { 61, 90 }, { 66, 97 }, { 55, 97 }, { 53, 77 }, { 45, 79 },
	{ 38, 84 }, { 43, 97 }, { 30, 97 }, { 17, 95 }, { 4, 94 }, { -4, 83 }, { 5, 87 }, { 16, 89 }, { 21, 80 }, { 26, 67 }, { 33, 54 }, { 42, 42 }, { 50, 31 }, { 57, 22 }, { 51, 14 }, { 68, 15 } }
local WITHIN = { { 7, 24 }, { 13, 23 }, { 5, 26 } }
V.wolf = {
	Build = function(f, w)
		Sky(f, w, true, 0.72)
		local left = w - 1020
		local function At(i) return left + WOLF[i][1] * 8.9, 104 + WOLF[i][2] * 8.5 end
		f.points, f.ways = {}, {}
		for i = 1, #WOLF do
			local x, y = At(i)
			local star = { halo = Glow(f, "ARTWORK", 76, 76, 0.45, 0.68, 0.92), ray = Glow(f, "ARTWORK", 46, 5, 0.85, 0.94, 1), beam = Glow(f, "ARTWORK", 5, 46, 0.85, 0.94, 1),
				dot = D.Shape(f, "OVERLAY", "dot", 7, "ink") }
			for _, piece in pairs(star) do Put(piece, f, x, y) end
			f.points[i] = star
		end
		local function Way(a, b, inner)
			local x1, y1 = At(a)
			local x2, y2 = At(b)
			local long = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
			if long < 34 then return end
			local dx, dy = (x2 - x1) / long * 14, (y2 - y1) / long * 14
			local line = Line(f, "air", 1, 2)
			Span(line, f, x1 + dx, y1 + dy, x2 - dx, y2 - dy)
			f.ways[#f.ways + 1] = { line, math.max(a, b), inner }
		end
		for i = 1, #WOLF do Way(i, i % #WOLF + 1) end
		for _, pair in ipairs(WITHIN) do Way(pair[1], pair[2], true) end
		f.clock, f.count, f.hint = Word(f, "awayClock", "ink", "LEFT", "extralight"), Word(f, "awayLine", "ink", "LEFT"), Word(f, "awayNote", "soft", "LEFT")
		Put(f.clock, f, 118, 500, "LEFT")
		Put(f.count, f, 130, 640, "LEFT")
		Put(f.hint, f, 130, 676, "TOPLEFT")
		f.hint:SetWordWrap(true)
		f.hint:SetWidth(520)
		f.hint:SetText(L["Every minute one more lights up, until the ghost wolf is whole."])
		f.news = News(f, 130, 975)
	end,
	Words = function(f, own)
		f.lit = math.min(#WOLF, own.minutes + 1 + (own.demo and 6 or 0))
		f.clock:SetText(own.clock)
		f.count:SetText(f.lit == #WOLF and L["The ghost wolf is whole"] or L["%d of %d stars are lit"]:format(f.lit, #WOLF))
		f.news.Tell(own, true)
		for i, star in ipairs(f.points) do
			local lit = i <= f.lit
			for _, piece in pairs({ star.halo, star.ray, star.beam }) do piece:SetShown(lit) end
			star.dot:SetAlpha(lit and 1 or 0.8)
			star.dot:SetSize(lit and 8 or 5, lit and 8 or 5)
		end
		for _, way in ipairs(f.ways) do way[1]:SetAlpha(way[2] <= f.lit and (way[3] and 0.4 or 0.8) or 0.36) end
	end,
	Draw = function(f, own)
		Twinkle(f, own.t)
		for i = 1, f.lit or 0 do
			local star, last = f.points[i], i == f.lit
			local beat = last and 0.75 + 0.25 * math.sin(own.t * 1.8) or 0.5 + 0.12 * math.sin(own.t * 0.9 + i)
			star.halo:SetAlpha(beat)
			star.halo:SetSize(last and 130 or 76, last and 130 or 76)
			star.ray:SetAlpha(beat + 0.2)
			star.beam:SetAlpha(beat + 0.2)
		end
	end,
}

-- ---- the world as a film ---------------------------------------------------------------------------------------------------------------
V.film = {
	Build = function(f, w)
		f.words = Layer(f, 1)
		Shade(f.words, w, 560, 0.75)
		f.top, f.bottom = Flat(f.words, "BORDER", "night"), Flat(f.words, "BORDER", "night")
		f.top:SetPoint("TOP", f, "TOP", 0, 0)
		f.bottom:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
		f.place, f.zone, f.clock = Word(f.words, "flightHuge", "ink", "LEFT", "extralight"), Word(f.words, "awayLine", "soft", "LEFT"), Word(f.words, "flightHuge", "ink", "RIGHT", "extralight")
		f.away = Word(f.words, "awayNote", "soft", "RIGHT")
		Put(f.place, f, 120, 806, "LEFT")
		f.place:SetWidth(w - 600)
		Put(f.zone, f, 126, 892, "LEFT")
		Put(f.clock, f, w - 120, 806, "RIGHT")
		Put(f.away, f, w - 122, 1021, "RIGHT")
		f.news = News(f.words, 126, 1021)
		f.w = w
	end,
	Start = function(f)
		f.turns = true
		MoveViewRightStart(0.025) -- (the camera goes round, slowly)
	end,
	Stop = function(f)
		if f.turns then MoveViewRightStop() end
		f.turns = nil
	end,
	Words = function(f, own)
		f.place:SetText(own.place)
		f.zone:SetText(own.zone ~= own.place and own.zone or own.weekday)
		f.clock:SetText(own.clock)
		f.away:SetText(own.away)
		f.news.Tell(own, true)
	end,
	Draw = function(f, own)
		local high = math.max(1, 118 * own.v)
		f.top:SetSize(f.w, high)
		f.bottom:SetSize(f.w, high)
	end,
}

-- ---- what the day has brought ---------------------------------------------------------------------------------------------------------------
local ROWS = 6
V.day = {
	Build = function(f, w)
		Flat(f, "BACKGROUND", "night"):SetAllPoints(f)
		local studio = Picture(f, "BACKGROUND", "away_studio", 1)
		studio:SetSize(w * 1.6, H)
		Put(studio, f, w * 0.78, H / 2)
		f.person = Person(f, w * 0.77, 1330, 1230, 1150, 0.1) -- (down to the knees)
		f.person:SetFrameLevel(f:GetFrameLevel() + 1)
		Lit(f.person)
		local front = Layer(f, 2)
		Shade(front, w, 300, 0.95)
		f.clock, f.title, f.away = Word(front, "awayMiddle", "ink", "LEFT", "extralight"), Word(front, "awayLine", "ink", "LEFT"), Word(front, "awayNote", "soft", "LEFT")
		Put(f.clock, f, 118, 160, "LEFT")
		Put(f.title, f, 480, 142, "LEFT")
		Put(f.away, f, 480, 186, "LEFT")
		f.way = Flat(front, "BORDER", "ink", 0.18)
		f.rows, f.sums = {}, {}
		for i = 1, ROWS do
			local y = 322 + (i - 1) * 92
			local row = { y = y, time = Word(front, "awayNote", "muted", "LEFT"), light = Glow(front, "ARTWORK", 40, 40, 1, 1, 1), dot = Picture(front, "OVERLAY", "dot"),
				text = Word(front, "awayLine", "ink", "LEFT"), note = Word(front, "awaySmall", "muted", "LEFT") }
			Put(row.time, f, 120, y, "LEFT")
			Put(row.light, f, 240, y)
			Put(row.dot, f, 240, y)
			Put(row.note, f, 278, y + 32, "LEFT")
			Put(row.text, f, 278, y, "LEFT")
			row.text:SetWidth(w * 0.77 - 278 - 330)
			f.rows[i] = row
		end
		f.way:SetPoint("TOP", f, "TOPLEFT", 240, -322)
		for i = 1, 4 do
			local sum = { number = Word(front, "flightBig", i == 1 and "neutral" or "ink", "LEFT", "extralight"), word = Word(front, "awaySmall", "soft", "LEFT") }
			Put(sum.number, f, 120 + (i - 1) * 220, 938, "LEFT")
			Put(sum.word, f, 122 + (i - 1) * 220, 994, "LEFT")
			f.sums[i] = sum
		end
	end,
	Start = function(f) f.person.Take() end,
	Words = function(f, own)
		local day = Q.Day()
		f.clock:SetText(own.clock)
		f.title:SetText(own.evening and L["Your evening so far"] or L["Your day so far"])
		f.away:SetText(own.away)
		local list = Q.DayRows()
		list[#list + 1] = { at = time() - own.minutes * 60, kind = "now", text = L["Resting at %s"]:format(own.place) }
		for i, row in ipairs(f.rows) do
			local it = list[i]
			for _, key in ipairs({ "time", "light", "dot", "text", "note" }) do row[key]:SetShown(it ~= nil) end
			if it then
				local r, g, b = Style.Color(it.kind == "rep" and "rep" or it.kind == "boss" and "neutral" or it.kind == "level" and "xp" or "ink")
				local quality = tonumber(it.kind:match("^item(%d)"))
				if quality then r, g, b = C_Item.GetItemQualityColor(quality) end
				row.time:SetText(date("%H:%M", it.at))
				row.text:SetText(it.kind == "login" and L["Logged in at %s"]:format(it.text) or it.text)
				row.note:SetText(it.note or "")
				if quality then row.text:SetTextColor(r, g, b) else row.text:SetTextColor(Style.Color("ink")) end
				row.dot:SetVertexColor(r, g, b, 1)
				row.dot:SetSize(it.kind == "now" and 13 or 9, it.kind == "now" and 13 or 9)
				row.light:SetVertexColor(r, g, b, 0.6)
			end
		end
		f.way:SetSize(1, math.max(1, (#list - 1) * 92))
		local gold = GetMoney() - day.gold
		local whole = math.floor(math.abs(gold) / 10000)
		local _, battle = BNGetNumFriends()
		local friends = (C_FriendList.IsLegacyFriendSystemEnabled() and C_FriendList.GetNumOnlineFriends() or 0) + (battle or 0)
		for i, sum in ipairs({ { (gold < 0 and "-" or "+") .. whole, gold < 0 and L["Gold spent"] or L["Gold earned"] }, { day.bosses, L["Bosses defeated"] },
			{ friends, L["Friends online"] }, { own.whispers, L["New whispers"] } }) do
			f.sums[i].number:SetText(sum[1])
			f.sums[i].word:SetText(sum[2])
		end
	end,
	Draw = function(f, own) f.person.Fit(own.t) end,
}

-- The camp alone, without words, for other views over the whole screen (KaelUI_Options/Welcome.lua).
function K.Campfire(parent, w)
	local f = CreateFrame("Frame", nil, parent)
	f:SetAllPoints(parent)
	V.fire.Build(f, w)
	for _, words in ipairs({ f.clock, f.away, f.where, f.news }) do words:Hide() end
	local own = {}
	function f.Begin() V.fire.Start(f) end
	function f.Step(t)
		own.t = t
		V.fire.Draw(f, own)
	end
	return f
end
