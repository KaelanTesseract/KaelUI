-- What the addon draws at a time, as lines for show.py: look, seconds, r, g, b.
local key, t, r, g, b = arg[1], tonumber(arg[2]), tonumber(arg[3]), tonumber(arg[4]), tonumber(arg[5])
local P = {}
local function Tex() return setmetatable({ c = { 0, 1, 0, 1 }, a = 1, spun = 0 }, { __index = {
	SetTexture = function(o, n) o.name = n:match("[^\\]+$") end, SetBlendMode = function() end, SetSize = function(o, w, h) o.w, o.h = w, h end, SetPoint = function(o, _, _, _, x, y) o.x, o.y = x, y end,
	SetTexCoord = function(o, ...) o.c = { ... } end, SetAlpha = function(o, a) assert(a >= 0 and a <= 1) o.a = a end, SetRotation = function(o, a) o.spun = a end } }) end
assert(loadfile("KaelUI_Procs/Looks.lua"))("KaelUI_Procs", P)
local look = P.LOOKS[key]
local parts = look.Make({ CreateTexture = Tex })
look.Draw(parts, t)
for _, p in ipairs(parts) do
	local k = p.hot and 0.65 or 1
	print(p.name, p.w, p.h, p.x, p.y, p.c[1], p.c[2], p.c[3], p.c[4], p.a, p.spun, r ^ k, g ^ k, b ^ k)
end
