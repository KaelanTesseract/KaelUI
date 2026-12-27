-- Designs with a frame, beside the simple look: "Steel and seal", "Star chart", "Ink", "Stained glass",
-- "Golden Twenties", "Comic", "Neon", "Pixel" and "Blueprint". What the pieces of a window are made of stands in
-- DESIGNS; their pictures are only made once such a design is chosen, and then change their shape with it.
local K = KaelUI
local UI, Style = K.UI, K.Style

-- card, window: the grounds. edge, rim: the frame around them, how far it reaches out. plate, seal, gem: the top of a window (gem takes
-- the class's colour). seam: how high the line below the title is, and its colour. tint: the frame has a second picture, its name with
-- "_tint", in the class's colour. decor: what else a window gets, see below. deep: bright classes are toned down behind words.
-- own: a strong button keeps its colour. text, litText: that of the words on buttons, on strong ones, if they are bright.
-- ground: whose colours its cards have instead of the chosen ones, by those' names.
local DESIGNS = {
	steel = { card = "card_steel", window = "card_plate", patch = "button_steel", edge = "steel_edge", rim = "steel_rim", out = 0,
		plate = "steel_head", seal = "steel_seal", gem = "steel_gem", sealSize = 52, sign = 20, coloured = 28, seam = 2, seamColor = "accent", seamAlpha = 1,
		button = "steel_button", lit = "steel_lit", well = "steel_well", slot = "steel_slot", glow = "steel_glow", mark = { 2 } },
	stars = { card = "card_stars", window = "card_sky", patch = "button", edge = "stars_edge", rim = "stars_rim", out = 6,
		decor = "Sky", seal = "stars_ring", gem = "stars_moon", sealSize = 54, sign = 18, coloured = 31, seam = 1, seamColor = "soft", seamAlpha = 0.6,
		button = "stars_button", lit = "stars_lit", well = "stars_well", slot = "stars_slot", ring = "stars_line", mark = { 12, "stars_spark" }, new = "stars_new" },
	ink = { card = "card_inked", window = "card_ink", patch = "button_ink", edge = "ink_edge", rim = "ink_rim", out = 14, outEdge = 10,
		decor = "Ink", seal = "ink_seal", sealSize = 60, sign = 19, coloured = 32,
		button = "ink_button", lit = "ink_lit", own = true, well = "ink_well", slot = "ink_slot", ring = "ink_line", slotOut = 1, mark = { 9, "ink_tab", true }, new = "ink_new" },
	glass = { card = "card_glassed", window = "card_glass", patch = "button_glass", edge = "glass_edge", rim = "glass_rim", out = 0, tint = true,
		decor = "Glass", seal = "glass_rose", gem = "glass_petals", sealSize = 54, sign = 17, coloured = 27, deep = true,
		button = "glass_button", lit = "glass_lit", well = "glass_well", slot = "glass_slot", ring = "glass_line", mark = { 16, "glass_gem" }, new = "glass_new" },
	deco = { card = "card_decos", window = "card_deco", patch = "button_deco", edge = "deco_edge", rim = "deco_rim", out = 0,
		decor = "Deco", seal = "deco_seal", gem = "deco_enamel", sealSize = 58, sign = 18, coloured = 30,
		button = "deco_button", lit = "deco_lit", own = true, litText = "menu", well = "deco_well", slot = "deco_slot", ring = "deco_line", mark = { 7, "deco_tab", true }, new = "deco_new" },
	comic = { card = "card_comic", window = "card_comic", patch = "button", edge = "comic_edge", rim = "comic_rim", out = 14, outEdge = 9, tint = true,
		decor = "Comic", seal = "comic_seal", sealSize = 64, sign = 18, coloured = 30,
		button = "comic_button", lit = "comic_lit", own = true, text = "menu", well = "comic_well", slot = "comic_slot", ring = "comic_line", slotOut = 2, mark = { 6, "comic_tab", true }, new = "comic_new" },
	neon = { card = "card_neons", window = "card_neon", patch = "button", edge = "neon_edge", rim = "neon_rim", out = 14, outEdge = 10, tint = true,
		decor = "Neon", seal = "neon_seal", gem = "neon_ring", sealSize = 60, sign = 18, coloured = 30,
		button = "neon_button", lit = "neon_lit", litOut = 8, own = true, well = "neon_well", slot = "neon_slot", ring = "neon_line", slotOut = 6, mark = { 14, "neon_tab", true }, new = "neon_new" },
	pixel = { card = "card_pixels", window = "card_pixel", patch = "button_pixel", edge = "pixel_edge", rim = "pixel_rim", out = 0,
		decor = "Pixel", seal = "pixel_seal", sealSize = 60, sign = 18, coloured = 29,
		button = "pixel_button", lit = "pixel_lit", own = true, litText = "menu", well = "pixel_well", slot = "pixel_slot", ring = "pixel_line", mark = { 3, "pixel_tab", true }, new = "pixel_new" },
	plan = { card = "card_plan", window = "card_plan", patch = "button_plan", edge = "plan_edge", rim = "plan_rim", out = 14, outEdge = 9, ground = { menu = "plan", card = "planCard" },
		decor = "Plan", seal = "plan_seal", gem = "plan_disc", sealSize = 74, sign = 18, coloured = 28,
		button = "plan_button", lit = "plan_lit", own = true, litText = "menu", well = "plan_well", slot = "plan_slot", ring = "plan_line", slotOut = 4, mark = { 2, "plan_tab", true }, new = "plan_new" },
}
local RIM, PLATE = 5, 34 -- (the plate's height)
local SHIFT = 34 -- (how far a title moves for the seal, and for a sign without one)
local LIGHT = 9
local PICTURES = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local DUST = 512 -- (the picture of the dust, repeated)

-- The chosen design, or nothing for the simple one.
function UI.Design() return DESIGNS[K:GetDB("Style").design] end
function UI.DesignOf(key) return DESIGNS[key] end
-- All of them in the order they are offered in.
UI.DESIGNS = { { key = "simple", name = "Simple" }, { key = "steel", name = "Steel and seal" }, { key = "stars", name = "Star chart" }, { key = "ink", name = "Ink" },
	{ key = "glass", name = "Stained glass" }, { key = "deco", name = "Golden Twenties" }, { key = "comic", name = "Comic" }, { key = "neon", name = "Neon" },
	{ key = "pixel", name = "Pixel" }, { key = "plan", name = "Blueprint" } }
function UI.Framed() return UI.Design() ~= nil end

-- A colour behind white words: as it is, or darker if it is a bright one.
function UI.Deep(r, g, b)
	local light = 0.3 * r + 0.59 * g + 0.11 * b
	local less = light > 0.46 and 0.46 / light or 1
	return r * less, g * less, b * less
end

-- Another method of ours after one of its own. (Only for pictures we made ourselves.)
local function After(piece, names, fn)
	for _, name in ipairs(names) do
		local own = piece[name]
		piece[name] = function(self, ...)
			own(self, ...)
			fn(...)
		end
	end
end
local SHOWING = { "Show", "Hide", "SetShown" }

-- ---- rims around cards ----------------------------------------------------------------------------------------------------------
local rims = setmetatable({}, { __mode = "k" }) -- card -> its rim
local big = setmetatable({}, { __mode = "k" }) -- the cards of windows: a broader one

-- A rim is one picture or two, handled as one.
local function NewRim(parent)
	local rim = { frame = parent:CreateTexture(nil, "BORDER") }
	function rim.Put(around, broad)
		local design = UI.Design()
		local shape, out = broad and design.rim or design.edge, not broad and design.outEdge or design.out
		if design.tint and not rim.tint then
			rim.tint = parent:CreateTexture(nil, "BORDER")
			rim.tint:SetDrawLayer("BORDER", 1)
			rim.tint:SetAlpha(rim.alpha or 1)
		end
		for name, picture in pairs({ frame = rim.frame, tint = design.tint and rim.tint }) do
			if picture then
				UI.Reshape(picture, name == "tint" and shape .. "_tint" or shape)
				picture:ClearAllPoints()
				picture:SetPoint("TOPLEFT", around, "TOPLEFT", -out, out)
				picture:SetPoint("BOTTOMRIGHT", around, "BOTTOMRIGHT", out, -out)
			end
		end
		if design.tint then rim.tint:SetVertexColor(Style.Color("accent")) end
	end
	function rim.Show(on)
		rim.frame:SetShown(on)
		if rim.tint then rim.tint:SetShown(on and UI.Design().tint == true) end
	end
	function rim.Fade(alpha)
		rim.alpha = alpha
		rim.frame:SetAlpha(alpha)
		if rim.tint then rim.tint:SetAlpha(alpha) end
	end
	return rim
end

-- Called by UI.Shape's pictures whenever their shape is put on.
function UI.Rim(card)
	local rim = rims[card]
	if UI.Framed() then
		if not rim then
			rim = NewRim(card:GetParent())
			rims[card] = rim
			After(card, SHOWING, function() rim.Show(UI.Framed() and card:IsShown()) end)
		end
		rim.Put(card, big[card])
	end
	if rim then rim.Show(UI.Framed() and card:IsShown()) end
end
function UI.RimAlpha(card, alpha)
	if rims[card] then rims[card].Fade(alpha) end
end
function UI.IsBig(card) return big[card] == true end

-- The broad rim alone, over something that isn't on one of our cards (the map).
function UI.Frame(parent)
	local rim
	UI.OnStyle(function()
		if UI.Framed() then
			rim = rim or NewRim(parent)
			rim.Put(parent, true)
		end
		if rim then rim.Show(UI.Framed()) end
	end)
end

-- ---- class signs ----------------------------------------------------------------------------------------------------------------------
-- Ours, or those of the addon "Jiberish Fabled Icons" where it is there: its pictures stay with it, it tells us where they are.
local function Jiberish() return type(JiberishIcons) == "table" and type(JiberishIcons[1]) == "table" and JiberishIcons[1] or nil end

-- { key, name } of each of its styles.
function UI.ClassSigns()
	local list, own = {}, Jiberish()
	local packs = own and type(own.mergedStylePacks) == "table" and (own.mergedStylePacks.class or own.defaultStylePacks and own.defaultStylePacks.class)
	for key, style in pairs(packs and packs.styles or {}) do list[#list + 1] = { key = key, name = type(style.name) == "string" and style.name or key } end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

-- Puts a class's sign on a picture; true if it is one in colours of its own.
function UI.ClassSign(texture, class)
	local style, own = K:GetDB("Style").classSigns, Jiberish()
	if style ~= "own" and own and own.GetIdentityIcon then
		local fine, icon, path = pcall(own.GetIdentityIcon, own, class, nil, style)
		if fine and type(icon) == "table" and type(icon.texCoords) == "table" and path then
			texture:SetTexture(path)
			texture:SetTexCoord(unpack(icon.texCoords))
			texture:SetVertexColor(1, 1, 1, 1)
			return true
		end
	end
	texture:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\class_" .. class:lower())
	texture:SetTexCoord(0, 1, 0, 1)
	UI.Paint(texture, "ink")
	return false
end

-- ---- what a design adds to a window --------------------------------------------------------------------------------------------------------------------
-- Dust that repeats, a shimmer in the class's colour, and the player's class as a constellation where there is room.
local DECOR = {}
function DECOR.Sky(window)
	local dust, shine, signs = window:CreateTexture(nil, "BACKGROUND"), UI.Shape(window, "BACKGROUND", "stars_shine"), window:CreateTexture(nil, "BACKGROUND")
	dust:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\stars_dust", "REPEAT", "REPEAT")
	shine:SetDrawLayer("BACKGROUND", 1)
	dust:SetDrawLayer("BACKGROUND", 2)
	signs:SetDrawLayer("BACKGROUND", 3)
	dust:SetPoint("TOPLEFT", window, "TOPLEFT", 9, -9)
	dust:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -9, 9)
	shine:SetPoint("TOPRIGHT", window, "TOPRIGHT", -2, -2)
	signs:SetPoint("TOPRIGHT", window, "TOPRIGHT", -18, -58)
	local sky = {}
	local function Fit()
		local width, height = window:GetWidth(), window:GetHeight()
		if (width or 0) < 20 or (height or 0) < 20 then return end
		dust:SetTexCoord(0, (width - 18) / DUST, 0, (height - 18) / DUST)
		shine:SetSize(width * 0.75, height * 0.75)
		local size = math.min(250, height - 100, width - 40)
		signs:SetShown(sky.on and sky.known and size >= 120)
		signs:SetSize(math.max(1, size), math.max(1, size))
	end
	window:HookScript("OnSizeChanged", Fit)
	function sky.Set(on)
		sky.on = on
		dust:SetShown(on)
		shine:SetShown(on)
		signs:SetShown(on)
		if not on then return end
		local r, g, b = Style.Color("accent")
		shine:SetVertexColor(r, g, b, 0.2)
		dust:SetVertexColor(0.87, 0.91, 0.95, 0.9)
		local class = select(2, UnitClass("player"))
		sky.known = class ~= nil
		if class then signs:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\sky_" .. class:lower()) end
		signs:SetVertexColor(0.5 + r / 2, 0.5 + g / 2, 0.5 + b / 2, 0.2) -- (pale: words stand on it)
		Fit()
	end
	return sky
end

local function Piece(window, layer, level, shape)
	local piece = window:CreateTexture(nil, layer)
	piece:SetDrawLayer(layer, level)
	piece:SetTexture(PICTURES .. shape)
	return piece
end

-- A brush stroke in the class's colour behind the title, and our stamp at the corner, as on a painting.
function DECOR.Ink(window, own)
	local stroke, stamp = Piece(window, "BORDER", 2, "ink_head"), Piece(window, "ARTWORK", 3, "ink_stamp")
	stroke:SetHeight(44)
	stamp:SetSize(28, 28)
	stamp:SetPoint("CENTER", window, "BOTTOMRIGHT", 2, 0)
	local ink = {}
	local function Fit() stroke:SetWidth(math.max(1, math.min(430, (window:GetWidth() or 0) - 44))) end
	window:HookScript("OnSizeChanged", Fit)
	function ink.Set(on)
		local edge = own.side and own.side()
		stroke:SetShown(on)
		stamp:SetShown(on and not edge) -- (at the screen's edge it would be cut off)
		if not on then return end
		stroke:SetPoint("LEFT", window, "TOPLEFT", edge and 30 or 26, -5 - (own.height or PLATE) / 2)
		local r, g, b = UI.Deep(Style.Color("accent"))
		stroke:SetVertexColor(r, g, b, 0.72)
		Fit()
	end
	return ink
end

-- A mosaic along the top, darker behind the title, and the light that falls through it.
local MOSAIC = 64 -- (the picture's height; it is as long as DUST and repeats)
function DECOR.Glass(window, own)
	local high, all = (own.height or PLATE) + 4, {}
	for i, shape in ipairs({ "glass_head", "glass_head_tint", "glass_dim" }) do
		local piece = Piece(window, "BORDER", 1 + i, shape)
		if i < 3 then piece:SetTexture(PICTURES .. shape, "REPEAT", "REPEAT") end
		piece:SetPoint("TOPLEFT", window, "TOPLEFT", 2, -2)
		piece:SetPoint("TOPRIGHT", window, "TOPRIGHT", -2, -2)
		piece:SetHeight(high)
		all[i] = piece
	end
	for i, shape in ipairs({ "glass_cast", "glass_cast_gold" }) do
		local piece = Piece(window, "BACKGROUND", 2 + i, shape)
		piece:SetBlendMode("ADD")
		piece:SetPoint("TOPLEFT", window, "TOPLEFT", 11, -high - 2)
		piece:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -11, 11)
		all[3 + i] = piece
	end
	local line = window:CreateTexture(nil, "BORDER")
	line:SetDrawLayer("BORDER", 5)
	line:SetPoint("TOPLEFT", window, "TOPLEFT", 2, -high - 2)
	line:SetPoint("TOPRIGHT", window, "TOPRIGHT", -2, -high - 2)
	line:SetHeight(1)
	line:SetColorTexture(1, 1, 1, 1)
	all[6] = line
	local glass = {}
	local function Fit()
		local width = window:GetWidth() or 0
		for i = 1, 2 do all[i]:SetTexCoord(0, math.max(1, width - 4) / DUST, 0, high / MOSAIC) end
	end
	window:HookScript("OnSizeChanged", Fit)
	function glass.Set(on)
		for _, piece in ipairs(all) do piece:SetShown(on) end
		if not on then return end
		local r, g, b = Style.Color("accent")
		all[2]:SetVertexColor(r, g, b, 1)
		all[4]:SetVertexColor(r, g, b, 0.16)
		local x, y, z = Style.Color("neutral")
		all[5]:SetVertexColor(x, y, z, 0.07)
		UI.Paint(line, "muted", 0.7)
		Fit()
	end
	return glass
end

-- Fine golden rules below the title, rays from the seal and a fan in the corner.
local RAYS = 1024 -- (how far their picture reaches)
function DECOR.Deco(window, own)
	local rays, fan, rule = Piece(window, "BACKGROUND", 3, "deco_rays"), Piece(window, "BORDER", 2, "deco_fan"), Piece(window, "BORDER", 2, "deco_rule")
	rays:SetPoint("TOPLEFT", window, "TOPLEFT", 14, -14)
	rays:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 14)
	fan:SetSize(42, 42)
	fan:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -8, 8)
	rule:SetHeight(8)
	rule:SetPoint("TOPLEFT", window, "TOPLEFT", 48, -(own.height or PLATE) - 1)
	rule:SetPoint("TOPRIGHT", window, "TOPRIGHT", -12, -(own.height or PLATE) - 1)
	local deco = {}
	local function Fit()
		local width, height = window:GetWidth() or 0, window:GetHeight() or 0
		rays:SetTexCoord(14 / RAYS, math.min(1, math.max(15, width - 14) / RAYS), 14 / RAYS, math.min(1, math.max(15, height - 14) / RAYS))
	end
	window:HookScript("OnSizeChanged", Fit)
	function deco.Set(on)
		for _, piece in ipairs({ rays, fan, rule }) do piece:SetShown(on) end
		if not on then return end
		rays:SetVertexColor(1, 1, 1, 0.04)
		fan:SetVertexColor(1, 1, 1, 0.55)
		Fit()
	end
	return deco
end

-- A banner in the class's colour behind the title, and printed dots in the corner.
function DECOR.Comic(window, own)
	local dots, banner, tint = Piece(window, "BACKGROUND", 3, "comic_dots"), Piece(window, "BORDER", 2, "comic_banner"), Piece(window, "BORDER", 3, "comic_banner_tint")
	dots:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -3, 3)
	banner:SetHeight(46)
	tint:SetAllPoints(banner)
	local comic = {}
	local function Fit()
		local width, height = window:GetWidth() or 0, window:GetHeight() or 0
		banner:SetWidth(math.max(1, math.min(400, width - 60)))
		local size = math.max(1, math.min(256, width * 0.7, height * 0.7))
		dots:SetSize(size, size)
	end
	window:HookScript("OnSizeChanged", Fit)
	function comic.Set(on)
		for _, piece in ipairs({ dots, banner, tint }) do piece:SetShown(on) end
		if not on then return end
		banner:SetPoint("LEFT", window, "TOPLEFT", own.side and own.side() and 24 or 20, -4 - (own.height or PLATE) / 2)
		local r, g, b = UI.Deep(Style.Color("accent"))
		tint:SetVertexColor(r * 0.8, g * 0.8, b * 0.8, 1) -- (words in grey stand on it too)
		UI.Paint(dots, "muted", 0.16)
		Fit()
	end
	return comic
end

-- A line of light below the title and a floor that runs into the depth.
function DECOR.Neon(window, own)
	local floor, rule = Piece(window, "BACKGROUND", 3, "neon_floor"), Piece(window, "BORDER", 2, "neon_rule")
	floor:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 4, 4)
	floor:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -4, 4)
	rule:SetHeight(16)
	rule:SetPoint("TOPLEFT", window, "TOPLEFT", 48, -(own.height or PLATE) + 2)
	local neon = {}
	local function Fit()
		rule:SetWidth(math.max(1, math.min(300, (window:GetWidth() or 0) * 0.5)))
		floor:SetHeight(math.max(1, (window:GetHeight() or 0) * 0.36))
	end
	window:HookScript("OnSizeChanged", Fit)
	function neon.Set(on)
		floor:SetShown(on)
		rule:SetShown(on)
		if on then Fit() end
	end
	return neon
end

-- The bar behind the title, and dots on the ground.
function DECOR.Pixel(window, own)
	local dots, bar, tint = window:CreateTexture(nil, "BACKGROUND"), window:CreateTexture(nil, "BORDER"), window:CreateTexture(nil, "BORDER")
	dots:SetDrawLayer("BACKGROUND", 3)
	bar:SetDrawLayer("BORDER", 2)
	tint:SetDrawLayer("BORDER", 3)
	UI.Reshape(dots, "pixel_dither")
	UI.Reshape(bar, "pixel_head")
	UI.Reshape(tint, "pixel_head_tint")
	dots:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 9, 9)
	dots:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -9, 9)
	bar:SetPoint("TOPLEFT", window, "TOPLEFT", 12, -9)
	bar:SetPoint("TOPRIGHT", window, "TOPRIGHT", -12, -9)
	bar:SetHeight((own.height or PLATE) - 4)
	tint:SetAllPoints(bar)
	local pixel = {}
	local function Fit() dots:SetHeight(math.max(1, math.min(96, (window:GetHeight() or 0) * 0.35))) end
	window:HookScript("OnSizeChanged", Fit)
	function pixel.Set(on)
		for _, piece in ipairs({ dots, bar, tint }) do piece:SetShown(on) end
		if not on then return end
		tint:SetVertexColor(UI.Deep(Style.Color("accent")))
		Fit()
	end
	return pixel
end

-- Squared paper with a drawing on it, a rule below the title, and the window's width measured below it.
local SQUARES = 128 -- (their picture, repeated)
function DECOR.Plan(window, own)
	local squares, circles = Piece(window, "BACKGROUND", 2, "plan_grid"), Piece(window, "BACKGROUND", 3, "plan_circles")
	squares:SetTexture(PICTURES .. "plan_grid", "REPEAT", "REPEAT")
	squares:SetAllPoints(window)
	circles:SetPoint("RIGHT", window, "RIGHT", -12, -10)
	circles:SetVertexColor(1, 1, 1, 0.11)
	local rule, measure = window:CreateTexture(nil, "BORDER"), {}
	rule:SetColorTexture(1, 1, 1, 1)
	rule:SetHeight(1)
	rule:SetPoint("TOPLEFT", window, "TOPLEFT", 50, -(own.height or PLATE) - 5)
	rule:SetPoint("TOPRIGHT", window, "TOPRIGHT", -5, -(own.height or PLATE) - 5)
	local number = UI.Text(window, "note", "soft")
	number:SetPoint("CENTER", window, "BOTTOM", 0, -11)
	for i, side in ipairs({ "LEFT", "RIGHT" }) do
		local arrow, line = Piece(window, "BORDER", 2, "plan_arrow"), window:CreateTexture(nil, "BORDER")
		arrow:SetSize(16, 8)
		arrow:SetPoint(side, window, "BOTTOM" .. side, i == 1 and 1 or -1, -11)
		if i == 2 then arrow:SetTexCoord(1, 0, 0, 1) end
		line:SetColorTexture(1, 1, 1, 1)
		line:SetHeight(1)
		line:SetPoint(side, window, "BOTTOM" .. side, i == 1 and 8 or -8, -11)
		line:SetPoint(i == 1 and "RIGHT" or "LEFT", number, side, i == 1 and -7 or 7, 0)
		measure[#measure + 1] = arrow
		measure[#measure + 1] = line
	end
	measure[#measure + 1] = number
	local plan = {}
	local function Fit()
		local width, height = window:GetWidth() or 0, window:GetHeight() or 0
		squares:SetTexCoord(0, math.max(1, width) / SQUARES, 0, math.max(1, height) / SQUARES)
		local size = math.min(256, height - 80, width * 0.6)
		circles:SetShown(plan.on and size >= 120)
		circles:SetSize(math.max(1, size), math.max(1, size))
		number:SetText(("%d"):format(width + 0.5))
	end
	window:HookScript("OnSizeChanged", Fit)
	function plan.Set(on)
		plan.on = on
		for _, piece in ipairs({ squares, circles, rule }) do piece:SetShown(on) end
		for _, piece in ipairs(measure) do piece:SetShown(on and not (own.side and own.side())) end
		if not on then return end
		UI.Paint(rule, "soft", 0.8)
		for i = 2, 4, 2 do UI.Paint(measure[i], "soft", 0.8) end
		Fit()
	end
	return plan
end

-- ---- a window's top ----------------------------------------------------------------------------------------------------------------------
-- card: its ground. own: sign (a shape of ours) or class() (whose sign), place(shift): puts the title, side(): at the screen's
-- edge. height: of the plate, if not the usual one.
function UI.Dress(window, card, own)
	if not own.sign and not own.class then return own.place(0) end -- (a window without a top)
	big[card] = true
	UI.PutShape(card) -- (it had the fine rim until now)
	local plate, seam, seal, gem, sign
	local decor = {} -- by its name
	local function Create()
		plate = window:CreateTexture(nil, "BACKGROUND")
		plate:SetDrawLayer("BACKGROUND", 2)
		plate:SetPoint("TOPLEFT", window, "TOPLEFT", RIM, -RIM)
		plate:SetPoint("TOPRIGHT", window, "TOPRIGHT", -RIM, -RIM)
		plate:SetHeight(own.height or PLATE)
		seam = window:CreateTexture(nil, "BORDER")
		seam:SetColorTexture(1, 1, 1, 1)
		seam:SetPoint("BOTTOMLEFT", plate, "BOTTOMLEFT", 26, 0)
		seam:SetPoint("BOTTOMRIGHT", plate, "BOTTOMRIGHT", -12, 0)
		seal, gem = window:CreateTexture(nil, "ARTWORK"), window:CreateTexture(nil, "ARTWORK")
		gem:SetDrawLayer("ARTWORK", 1)
		gem:SetAllPoints(seal)
	end
	local function Draw()
		local design = card:IsShown() and UI.Design() or nil
		if design and not plate then Create() end
		local class = own.class and own.class()
		if type(class) ~= "string" or issecretvalue(class) then class = nil end
		if not sign and (design or class) then
			sign = window:CreateTexture(nil, "ARTWORK")
			sign:SetDrawLayer("ARTWORK", 2)
		end
		local coloured = false
		if sign and class then
			coloured = UI.ClassSign(sign, class)
		elseif sign and own.sign then
			sign:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\" .. own.sign)
			UI.Paint(sign, "ink")
		end
		if plate then
			seal:SetShown(design ~= nil)
			seam:SetShown(design ~= nil and design.seam ~= nil)
			gem:SetShown(design ~= nil and design.gem ~= nil)
			plate:SetShown(design ~= nil and design.plate ~= nil)
		end
		if design and design.decor and not decor[design.decor] then decor[design.decor] = DECOR[design.decor](window, own) end
		for name, one in pairs(decor) do one.Set(design ~= nil and design.decor == name) end
		local shown = design ~= nil or coloured -- (the simple design has no seal: there only signs in colours)
		if sign then
			local size = coloured and (design and design.coloured or 28) or design and design.sign or 20
			sign:SetShown(shown)
			sign:SetSize(size, size)
			sign:ClearAllPoints()
			if design then sign:SetPoint("CENTER", seal, "CENTER", 0, 0) else sign:SetPoint("CENTER", window, "TOPLEFT", 28, -21) end
		end
		if design then
			if design.plate then UI.Reshape(plate, design.plate) end
			UI.Reshape(seal, design.seal)
			if design.gem then UI.Reshape(gem, design.gem) end
			local edge = own.side and own.side()
			seal:SetSize(design.sealSize, design.sealSize)
			seal:ClearAllPoints()
			seal:SetPoint("CENTER", window, "TOPLEFT", edge and 26 or 22, edge and -23 - ((own.height or PLATE) - PLATE) / 2 or -18)
			gem:SetVertexColor(Style.Color("accent"))
			if design.seam then
				local r, g, b = Style.Color(design.seamColor)
				seam:SetHeight(design.seam)
				seam:SetGradient("HORIZONTAL", CreateColor(r, g, b, design.seamAlpha), CreateColor(r, g, b, 0))
			end
		end
		own.place(shown and SHIFT or 0)
	end
	UI.OnStyle(Draw)
	After(card, SHOWING, Draw)
	window:HookScript("OnShow", Draw)
	return Draw
end

-- ---- things -----------------------------------------------------------------------------------------------------------------------------------
-- An edge around a thing's picture. back: the patch behind it. line: that of its quality; rest() puts it where it belongs in the
-- simple design. A design has a light above the line (glow) or colours the whole edge instead of it (ring).
function UI.Slot(parent, area, back, line, rest)
	local edge, light
	local function Follow() light:SetShown(UI.Framed() and line:IsShown()) end
	local color = { 1, 1, 1, 0 } -- (until the line gets its next one)
	local function Dye()
		local design = UI.Design()
		if design then light:SetVertexColor(color[1], color[2], color[3], color[4] * (design.glow and 0.55 or 1)) end
	end
	UI.OnStyle(function()
		local design = UI.Design()
		if design and not edge then
			edge = parent:CreateTexture(nil, "OVERLAY")
			edge:SetDrawLayer("OVERLAY", -2)
			if line then
				light = parent:CreateTexture(nil, "OVERLAY")
				light:SetDrawLayer("OVERLAY", -1)
				After(line, SHOWING, Follow)
				After(line, { "SetColorTexture" }, function(r, g, b, a)
					color = { r, g, b, a or 1 }
					Dye()
				end)
			end
		end
		if edge then edge:SetShown(design ~= nil) end
		local out = design and design.slotOut or 0
		local function Around(piece)
			piece:ClearAllPoints()
			piece:SetPoint("TOPLEFT", area, "TOPLEFT", -out, out)
			piece:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", out, -out)
		end
		if design then
			UI.Reshape(edge, design.slot)
			Around(edge)
		end
		if back then UI.Paint(back, design and "night" or "ink", design and 0.45 or 0.07) end
		if light then Follow() end
		if not line then return end
		if design then
			UI.Reshape(light, design.glow or design.ring)
			light:ClearAllPoints()
			if design.glow then
				light:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT", 2, 3)
				light:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", -2, 3)
				light:SetHeight(LIGHT)
			else
				Around(light)
			end
			Dye()
			line:SetAlpha(design.ring and 0 or 1)
			line:ClearAllPoints()
			line:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT", 2, 1)
			line:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", -2, 1)
			line:SetHeight(2)
		elseif edge then
			line:SetAlpha(1)
			line:ClearAllPoints()
			rest()
		end
	end)
end
