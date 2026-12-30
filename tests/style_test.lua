-- Looks: the approved colours, the profile's own, and nothing of the kind outside Style.lua.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
local H, check = G.H, G.check
local K = G.load()
local Style = K.Style
G.start(nil)

local function near(a, b) return math.abs(a - b) < 0.001 end
local r, g, b, a = Style.Color("ink")
check(near(r, 0xF2 / 255) and near(g, 0xF0 / 255) and near(b, 0xEA / 255) and a == 1, "text colour")
for key, hex in pairs({ muted = "#9AA3AD", panel = "#0E1116", mana = "#4C8DFF", warn = "#FFB454", bad = "#FF5C5C" }) do
	check(Style.DEFAULTS.colors[key] == hex, "approved colour: " .. key)
end
check(select(4, Style.Color("panel")) == 0.92, "the panel is 92 % opaque")
G.class = "DRUID"
check(near(select(2, Style.Color("accent")), 0.49), "the accent follows the class")

K:GetDB("Style").colors.ink = "#000000"
check(Style.Color("ink") == 0, "the profile's colour wins")
K:GetDB("Style").colors.ink = "nonsense"
check(near(Style.Color("ink"), 0xF2 / 255), "a broken colour falls back")
K:GetDB("Style").colors.ink = nil

local curve = Style.HealthCurve()
check(curve.type == Enum.LuaCurveType.Step and #curve.points == 3, "the health curve has steps")
check(curve.points[1][1] == 0 and curve.points[2][1] == 0.20 and curve.points[3][1] == 0.35, "at 0, 20 and 35 %")
check(near(curve.points[1][2].g, 0x5C / 255) and near(curve.points[3][2].r, 0xF2 / 255), "danger lowest, text colour highest")

check(near(Style.Scale(1), 768 / 1080), "one unit is 1/1080 of the screen's height")
local bar = Style.Bar(UIParent, "bar")
check(bar.height == 7 and #bar.marks == 3, "a bar with its marks")
local text = Style.Font(UIParent:CreateFontString(), "number")
check(text.font[2] == 48, "a font from the profile")
K:GetDB("Style").sizes.number = 40
K:GetDB("Style").sizes.bar = 10
K:RefreshStyle()
check(text.font[2] == 40 and bar.height == 10, "existing pieces follow a change")
-- Names in other alphabets
local name = UIParent:CreateFontString()
name:SetTextColor(0.1, 0.2, 0.3)
name:SetJustifyH("RIGHT")
Style.ApplyFont(name, "body")
local others = name.fontObject.members
check(others.roman.file:find("Barlow") and others.russian.file == "Fonts\\ARIALN.TTF" and others.korean.file:find("2002") and others.simplifiedchinese.file:find("ARKai"), "other alphabets come in letters that have them")
check(name.textColor[1] == 0.1 and name.justifyH == "RIGHT", "colour and place stay")
local made = G.W.families
Style.ApplyFont(name, "body")
Style.ApplyFont(UIParent:CreateFontString(), "body")
check(G.W.families == made, "a family is made once")
name:SetFont("GAME", 20, "")
Style.ApplyFont(name, "body")
check(name.font[1]:find("Barlow"), "ours again after the game's")
local frame = { MakeFontObjectCustom = function() end, GetIndentedWordWrap = function() return true end, GetSpacing = function() return 2 end, GetJustifyH = function() return "LEFT" end,
	SetFontObject = function(f, font) f.fontObject = font end, SetFont = function() error("not here") end, SetShadowOffset = function() error("not here") end }
Style.ApplyFont(frame, "body")
local cyr = frame.fontObject.members.russian
check(cyr.JustifyH[1] == "LEFT" and cyr.IndentedWordWrap[1] == true and cyr.Spacing[1] == 2 and cyr.ShadowColor[4] == 0.9, "a chat window's lines keep their look in every alphabet")

for _, file in ipairs({ "BarlowCondensed-Regular.ttf", "BarlowCondensed-Medium.ttf", "OFL.txt" }) do
	local f = io.open(H.root .. "/media/fonts/" .. file, "rb")
	check(f ~= nil, "shipped: " .. file)
	if f then f:close() end
end

for _, file in ipairs(H.allFiles()) do
	if file ~= "Style.lua" then
		local code = H.read(H.root .. "/" .. file)
		check(not code:find("SetTextColor%(%s*%d") and not code:find("[:%.]SetFont%(") and not code:find("#%x%x%x%x%x%x")
			and not code:find("SetStatusBarColor%(%s*%d"), "no colours or fonts of its own: " .. file)
	end
end
G.finish()
