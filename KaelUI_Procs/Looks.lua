-- The looks of the light around the character. Most are films: every picture was computed beforehand (tools/auras) and lies with the
-- others on one large picture; two neighbours at a time are blended, so it flows. Each makes its parts once: Draw(parts, t).
-- The middle stays empty everywhere, so that the character can be seen. Measured for a character about 300 high.
local _, P = ...

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\fx_"
local SHEET = 2048
local BODY, HEART = 1, 0.6 -- (how strong: the light in its colour; the same once more, hotter, for what glows most)

local function Part(frame, name, hot, width, height, x, y)
	local part = frame:CreateTexture(nil, "ARTWORK")
	part:SetTexture(MEDIA .. name)
	part:SetBlendMode("ADD")
	part:SetSize(width, height)
	part:SetPoint("CENTER", frame, "CENTER", x, y)
	part.hot, part.most = hot, hot and HEART or BODY
	return part
end

-- It flares up when it comes.
local function Flare(part, t) return math.min(1, part.most * (1 + (part.hot and 1.1 or 0.25) * math.exp(-t * 5))) end

-- film: pictures (how many), speed (of them a second), cell (width and height on the sheet), size (on the screen), y; half: it is the right
-- half, the left one is the same mirrored, but elsewhere in the film.
local function Film(name, film)
	local across = math.floor(SHEET / film.cell[1])
	return {
		Make = function(frame)
			local own = {}
			for side = film.half and -1 or 1, 1, 2 do
				for layer = 1, 2 do
					for turn = 0, 1 do -- (this picture and the next)
						local part = Part(frame, name, layer == 2, film.size[1], film.size[2], film.half and side * film.size[1] / 2 or 0, film.y)
						part.side, part.turn = side, turn
						own[#own + 1] = part
					end
				end
			end
			return own
		end,
		Draw = function(own, t)
			for _, part in ipairs(own) do
				local at = t * film.speed + (part.side < 0 and film.pictures * 0.41 or 0)
				local whole = math.floor(at)
				local i = (whole + part.turn) % film.pictures
				if part.at ~= i then
					part.at = i
					local left, top = (i % across) * film.cell[1] / SHEET, math.floor(i / across) * film.cell[2] / SHEET
					local right, bottom = left + film.cell[1] / SHEET, top + film.cell[2] / SHEET
					if part.side < 0 then left, right = right, left end
					part:SetTexCoord(left, right, top, bottom)
				end
				local share = at - whole
				part:SetAlpha(Flare(part, t) * (part.turn == 1 and share or 1 - share))
			end
		end,
	}
end
local function Beside(name, speed) return Film(name, { pictures = 32, speed = speed, cell = { 256, 512 }, size = { 214, 428 }, y = 47, half = true }) end
local function Ground(name, speed) return Film(name, { pictures = 32, speed = speed, cell = { 512, 256 }, size = { 406, 203 }, y = -89 }) end

local TURNS = { -0.14, 0.22, -1.1 } -- (the rings of the dial, and the shine on them: how far in a second)

P.LOOKS = {
	arcs = Beside("arcs", 14),
	halo = Beside("halo", 10),
	flames = Beside("flames", 18),
	sparks = Beside("sparks", 11),
	floor = Ground("floor", 8),
	waves = Ground("waves", 15),
	orbit = Film("orbit", { pictures = 36, speed = 34, cell = { 341, 341 }, size = { 406, 406 }, y = 14 }),
	runes = {
		Make = function(frame)
			local own = {}
			for layer = 1, 2 do
				for ring = 1, 3 do
					local part = Part(frame, "dial" .. ring, layer == 2, 410, 410, 0, 14)
					part.ring = ring
					own[#own + 1] = part
				end
			end
			return own
		end,
		Draw = function(own, t)
			for _, part in ipairs(own) do
				part:SetRotation(TURNS[part.ring] * t)
				part:SetAlpha(Flare(part, t) * (part.ring == 3 and 1 or 0.86 + 0.14 * math.sin(t * 2.2 + part.ring * 2)))
			end
		end,
	},
}
