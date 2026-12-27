-- What the addon draws for one look: luajit tools/way/parts.lua <look> <colour> <look of the way> <turn> <seconds>; see show.py.
local G = dofile("tests/lib/world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
local H, W = G.H, G.W
local K = G.load()
local Q, look, color, trail, turn, seconds = {}, arg[1], arg[2], arg[3], tonumber(arg[4]), tonumber(arg[5] or 3)
function UnitPosition() return 0, 0, 0, 0 end
function GetPlayerFacing() return -turn end
C_CVar = C_CVar or {}
C_CVar.GetCVarBool = function() return false end
function GetMinimapShape() return "SQUARE" end
Minimap = CreateFrame("Frame", nil, UIParent)
Minimap:SetSize(200, 200)
WorldMapFrame = CreateFrame("Frame", nil, UIParent)
WorldMapFrame.ScrollContainer = CreateFrame("Frame", nil, WorldMapFrame)
local child = CreateFrame("Frame", nil, WorldMapFrame.ScrollContainer)
WorldMapFrame.ScrollContainer.Child = child
child:SetSize(420, 280)
function WorldMapFrame:GetMapID() return 5 end
H.loadModule("KaelUI_QoL", Q)
G.now = 100
G.questsOn[5] = { { questID = 11, x = 0.62, y = 0.19 } }
G.steps[11] = { 5, 0.58, 0.42 }
G.chosen = 11
C_QuestLog.GetTitleForQuestID = function() return "The Defias Brotherhood" end
G.start({ version = 1 })
local db = K:GetDB("Way")
db.look, db.color, db.mini, db.map = look, color, trail, trail
K:RedrawWay()
G.now = 100 + seconds
W.update(0.1)
assert(#G.errors == 0, G.errors[1])
local function print(...)
	local list = { ... }
	for i, v in ipairs(list) do list[i] = tostring(v) end
	io.stdout:write(table.concat(list, "\t"), "\n")
end
local LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
local function Dump(place, top)
	local list = {}
	for i, f in ipairs(W.frames) do
		local up = f.parent
		while up and up ~= top do up = up.parent end
		if up and f:IsVisible() and (f.kind == "Texture" or f.kind == "Line" or f.kind == "FontString") then list[#list + 1] = { f, LAYERS[f.layer or "OVERLAY"] or 3, i } end
	end
	table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[3] < b[3] end)
	for _, one in ipairs(list) do
		local f = one[1]
		local c = f.textColor or f.vertexColor or f.color or { 1, 1, 1, 1 }
		local a = (c[4] or 1) * (f.alpha or 1)
		if f.kind == "Line" then print(place, "line", f.from[3], f.from[4], f.to[3], f.to[4], f.thickness, 0, 0, 0, 0, c[1], c[2], c[3], a, "")
		elseif f.kind == "Texture" then
			local p, t = f.points[#f.points], f.texCoord or { 0, 1, 0, 1 }
			print(place, tostring(f.texture):match("([%w_]+)$") or "white", p[4] or 0, p[5] or 0, f:GetWidth(), f:GetHeight(), f.rotation or 0, t[1], t[2], t[3], t[4], c[1], c[2], c[3], a, f.blend or "")
		elseif f.text and f.text ~= "" then
			local p = f.points[#f.points]
			print(place, "text", p[1], p[4] or 0, p[5] or 0, f.font[2], p[2] == Q.way.texts.far and 1 or 0, 0, 0, 0, 0, c[1], c[2], c[3], a, f.text)
		end
	end
end
Dump("arrow", Q.way.holder)
Dump("mini", Q.way.trails.mini)
Dump("world", Q.way.trails.world)
