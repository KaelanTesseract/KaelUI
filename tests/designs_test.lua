-- The design "Steel and seal": made only once it is chosen, gone again with the simple one; class signs of ours or of another addon.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "addons.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
G.start({ version = 1 })
local UI, Style = K.UI, K.Style
local db = K:GetDB("Style")
db.design = "simple"
K:RefreshStyle()

local class = "SHAMAN"
local window = CreateFrame("Frame", nil, UIParent)
window:SetSize(400, 300)
local card = UI.Shape(window, "BACKGROUND", "card")
card:SetAllPoints(window)
UI.OnStyle(function() UI.Paint(card, "menu", 0.96) end)
local moved
UI.Dress(window, card, { class = function() return class end, place = function(shift) moved = shift end })
local small = UI.Shape(window, "BACKGROUND", "card")
local button = UI.Button(window, "Go", function() end, true)
local field = UI.Field(window, "Search")
local tile = CreateFrame("Button", nil, window)
local line, rested = tile:CreateTexture(nil, "OVERLAY"), 0
UI.Slot(tile, tile, UI.Shape(tile, "BACKGROUND", "button"), line, function() rested = rested + 1 end)

local function Shown(name) -- pictures of the design to be seen
	local n = 0
	for _, f in ipairs(W.frames) do if f.kind == "Texture" and type(f.texture) == "string" and f.texture:find(name) and f:IsShown() then n = n + 1 end end
	return n
end
local function All()
	local n = 0
	for _, f in ipairs(W.frames) do if f.kind == "Texture" and type(f.texture) == "string" and f.texture:find("steel_") then n = n + 1 end end
	return n
end
check(All() == 0 and card.texture:find("card$") and moved == 0, "simple: nothing of it is made")

db.design = "steel"
K:RefreshStyle()
check(Shown("steel_rim") == 1 and Shown("steel_head") == 1 and Shown("steel_seal") == 1 and card.texture:find("card_plate$") and moved > 0, "a window: broad rim, plate, seal, the title moved")
check(small.texture:find("card_steel$") and Shown("steel_edge") == 1, "a small card: the fine rim")
check(Shown("steel_lit") == 1 and Shown("steel_well") == 1 and Shown("steel_slot") == 1, "button, field, thing")
check(Shown("class_shaman") == 1, "our sign of the class")
check(Style.File("title") == STANDARD_TEXT_FONT and Style.File("body"):find("Barlow"), "headings in the game's letters")
button.SetUsable(false)
check(Shown("steel_lit") == 0 and Shown("steel_button") == 1, "a button without use is dark")
card:Hide()
check(Shown("steel_rim") == 0 and Shown("steel_seal") == 0 and moved == 0, "no card, no frame")
card:Show()
line:SetColorTexture(0.6, 0.4, 0.9, 1)
check(Shown("steel_glow") == 1, "light over the line")
line:Hide()
check(Shown("steel_glow") == 0, "none without it")
local late = CreateFrame("Frame", nil, UIParent)
local ground = UI.Shape(late, "BACKGROUND", "card")
UI.Dress(late, ground, { sign = "menu_bag", place = function() end })
check(Shown("steel_rim") == 2 and Shown("steel_edge") == 1, "a window made while it is chosen: the broad rim at once")
ground:Hide()
local made = All()
K:RefreshStyle()
check(All() == made, "nothing is made twice")

-- The other design with a frame: the same pictures take its shapes.
db.design = "stars"
K:RefreshStyle()
check(Shown("stars_rim") == 1 and Shown("stars_edge") == 1 and Shown("steel_") == 0 and card.texture:find("card_sky$") and small.texture:find("card_stars$"), "star chart: its frames and grounds")
check(Shown("stars_ring") == 1 and Shown("stars_moon") == 1 and Shown("stars_dust") == 1 and Shown("stars_shine") == 1 and Shown("sky_") == 1, "orbit, dust, shimmer, constellation")
check(Shown("stars_button") == 1 and Shown("stars_well") == 1 and Shown("stars_slot") == 1 and Shown("stars_line") == 0 and line.alpha == 0, "button, field, thing without a quality")
line:Show()
line:SetColorTexture(0.1, 0.2, 0.3, 1)
check(Shown("stars_line") == 1, "the edge takes its colour")
line:Hide()
check(Style.File("title"):find("Light"), "headings in fine letters")
window:SetSize(400, 150)
window:GetScript("OnSizeChanged")(window, 400, 150)
check(Shown("sky_") == 0 and Shown("stars_dust") == 1, "no constellation where there is no room")
window:SetSize(400, 300)
db.design = "ink"
K:RefreshStyle()
check(Shown("ink_rim") == 1 and Shown("ink_edge") == 1 and Shown("stars_") == 0 and Shown("sky_") == 0 and card.texture:find("card_ink$") and small.texture:find("card_inked$"), "ink: its frames and grounds")
check(Shown("ink_seal") == 1 and Shown("ink_head") == 1 and Shown("ink_stamp") == 1 and Shown("ink_button") == 1 and Shown("ink_well") == 1 and Shown("ink_slot") == 1, "stroke, seal, stamp, button, field, thing")
db.design = "glass"
K:RefreshStyle()
check(Shown("glass_rim") == 2 and Shown("glass_edge") == 2 and Shown("ink_") == 0, "glass: frames of two pictures each")
check(Shown("glass_head") == 2 and Shown("glass_dim") == 1 and Shown("glass_cast") == 2 and Shown("glass_rose") == 1 and Shown("glass_petals") == 1, "mosaic, light, rose window")
card:Hide()
check(Shown("glass_rim") == 0 and Shown("glass_head") == 0, "all of it goes with the card")
card:Show()
do
	local r, g, b = K.UI.Deep(1, 1, 1)
	local x, y, z = K.UI.Deep(0.1, 0.4, 0.8)
	check(r < 0.5 and r == g and x == 0.1 and y == 0.4 and z == 0.8, "bright colours are toned down behind words, others stay")
end
db.design = "deco"
K:RefreshStyle()
check(Shown("glass_") == 0 and Shown("deco_rim") == 1 and Shown("deco_edge") == 1 and card.texture:find("card_deco$") and small.texture:find("card_decos$"), "deco: its frames and grounds")
check(Shown("deco_seal") == 1 and Shown("deco_enamel") == 1 and Shown("deco_rays") == 1 and Shown("deco_fan") == 1 and Shown("deco_rule") == 1, "seal, rays, fan, rules")
db.design = "comic"
K:RefreshStyle()
check(Shown("deco_") == 0 and Shown("comic_rim") == 2 and Shown("comic_edge") == 2, "comic: frames with a shadow in the class's colour")
check(Shown("comic_seal") == 1 and Shown("comic_banner") == 2 and Shown("comic_dots") == 1 and Shown("comic_button") == 1 and Shown("comic_well") == 1, "star, banner, dots, button, field")
db.design = "neon"
K:RefreshStyle()
check(Shown("comic_") == 0 and Shown("neon_rim") == 2 and Shown("neon_edge") == 2 and Shown("neon_seal") == 1 and Shown("neon_ring") == 1 and Shown("neon_floor") == 1 and Shown("neon_rule") == 1, "neon")
db.design = "pixel"
K:RefreshStyle()
check(Shown("neon_") == 0 and Shown("pixel_rim") == 1 and Shown("pixel_edge") == 1 and Shown("pixel_seal") == 1 and Shown("pixel_head") == 2 and Shown("pixel_dither") == 1, "pixel")
db.design = "plan"
K:RefreshStyle()
check(Shown("pixel_") == 0 and Shown("plan_rim") == 1 and Shown("plan_edge") == 1 and Shown("plan_seal") == 1 and Shown("plan_grid") == 1 and Shown("plan_circles") == 1 and Shown("plan_arrow") == 2, "blueprint")
do
	local r, g, b = Style.Color("plan")
	check(card.vertexColor[1] == r and card.vertexColor[3] == b, "its paper is blue")
end
db.design = "steel"
K:RefreshStyle()
check(card.vertexColor[1] == Style.Color("menu") and Shown("plan_") == 0 and Shown("comic_") == 0 and Shown("glass_") == 0 and Shown("stars_") == 0 and Shown("sky_") == 0 and Shown("steel_rim") == 1 and line.alpha == 1 and card.texture:find("card_plate$"), "and back to steel")

-- Another addon's class signs.
check(db.classSigns == "fabledclass" and #UI.ClassSigns() == 0, "not there: nothing to choose")
local broken = false
JiberishIcons = { { mergedStylePacks = { class = { styles = { fabled = { name = "Fabled" }, core = { name = "Core" } } } } } }
JiberishIcons[1].GetIdentityIcon = function(own, token, race, style)
	assert(own == JiberishIcons[1] and race == nil and not broken)
	return token == "SHAMAN" and { texCoords = { 0, 0, 0, 1, 1, 0, 1, 1 } } or nil, "Jib\\" .. style, 1024
end
local signs = UI.ClassSigns()
check(#signs == 2 and signs[1].name == "Core" and signs[2].key == "fabled", "its styles, by name")
db.classSigns = "fabled"
K:RefreshStyle()
check(Shown("^Jib") == 1 and Shown("class_shaman") == 0, "its picture on the seal")
db.design = "simple"
K:RefreshStyle()
check(Shown("^Jib") == 1 and Shown("steel_") == 0 and moved > 0 and rested == 1 and card.texture:find("card$"), "simple again: its sign stays by the title, nothing else")
class = "PRIEST"
K:RefreshStyle()
check(Shown("^Jib") == 0 and moved == 0, "a class it doesn't know: ours, and those only on a seal")
class, broken = "SHAMAN", true
db.design = "steel"
K:RefreshStyle()
check(Shown("class_shaman") == 1, "an error of its: ours")
JiberishIcons = nil
K:RefreshStyle()
check(Shown("class_shaman") == 1 and #G.errors == 0, "switched off: ours")
for _, own in ipairs({ "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid" }) do
	for _, kind in ipairs({ "class_", "sky_" }) do
		local f = io.open(H.root .. "/media/ui/" .. kind .. own .. ".tga", "rb")
		check(f ~= nil, "shipped: " .. kind .. own)
		if f then f:close() end
	end
end
G.finish()
